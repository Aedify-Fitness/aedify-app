import 'dart:convert';

import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/http_ai_provider.dart';

/// Google Gemini `generateContent`.
class GeminiProvider extends HttpAiProvider {
  const GeminiProvider(super.dio);

  static const _host = 'generativelanguage.googleapis.com';

  @override
  Uri endpoint(AiProviderRequest request, {required bool isStream}) =>
      Uri.https(
        _host,
        '/v1beta/models/${request.target.model}:'
        '${isStream ? 'streamGenerateContent' : 'generateContent'}',
        isStream ? {'alt': 'sse'} : null,
      );

  /// In a header, never in the URL, so it cannot reach a log.
  @override
  Map<String, String> headers(String apiKey) => {'x-goog-api-key': apiKey};

  @override
  Map<String, Object?> body(
    AiProviderRequest request, {
    required bool isStream,
  }) {
    final prompt = request.prompt;
    final target = request.target;
    return {
      'systemInstruction': {
        'parts': [
          {'text': prompt.system},
        ],
      },
      'contents': [
        for (final (index, message) in prompt.messages.indexed)
          {
            'role': message.role == AiMessageRole.assistant ? 'model' : 'user',
            'parts': [
              if (index == prompt.messages.length - 1)
                for (final image in prompt.images)
                  {
                    'inlineData': {
                      'mimeType': image.mimeType,
                      'data': base64Encode(image.bytes),
                    },
                  },
              {'text': message.text},
            ],
          },
      ],
      'generationConfig': {
        'maxOutputTokens': target.outputLimit(prompt.maxOutputTokens),
        if (prompt.isStructured && target.capabilities.jsonMode)
          'responseMimeType': 'application/json',
      },
    };
  }

  @override
  AiProviderResponse parse(Map<String, Object?> json) {
    final delta = parseEvent(json);
    return AiProviderResponse(
      text: delta.text,
      finishReason: delta.finishReason ?? AiFinishReason.complete,
      usage: AiUsage(
        inputTokens: delta.inputTokens,
        outputTokens: delta.outputTokens,
      ),
    );
  }

  @override
  AiStreamDelta parseEvent(Map<String, Object?> event) {
    if (event['promptFeedback'] case {'blockReason': final Object _}) {
      throw const AiFailure(AiErrorCode.providerRefusal);
    }
    final candidates = event['candidates'] as List<Object?>? ?? const [];
    final candidate = candidates.isEmpty
        ? null
        : candidates.first! as Map<String, Object?>;
    final content = candidate?['content'] as Map<String, Object?>?;
    final usage = event['usageMetadata'] as Map<String, Object?>?;
    final answer = usage?['candidatesTokenCount'] as int?;
    final thoughts = usage?['thoughtsTokenCount'] as int?;
    return AiStreamDelta(
      finishReason: _finish(candidate?['finishReason']),
      text: [
        for (final part in content?['parts'] as List<Object?>? ?? const [])
          // Thought summaries are reasoning, not the answer.
          if (part case final Map<String, Object?> item
              when item['thought'] != true)
            item['text'] as String? ?? '',
      ].join(),
      inputTokens: usage?['promptTokenCount'] as int?,
      outputTokens: answer == null && thoughts == null
          ? null
          : (answer ?? 0) + (thoughts ?? 0),
    );
  }

  AiFinishReason? _finish(Object? reason) => switch (reason) {
    null => null,
    'MAX_TOKENS' => AiFinishReason.truncated,
    'SAFETY' ||
    'RECITATION' ||
    'BLOCKLIST' ||
    'PROHIBITED_CONTENT' ||
    'SPII' ||
    'IMAGE_SAFETY' => throw const AiFailure(AiErrorCode.providerRefusal),
    _ => AiFinishReason.complete,
  };
}
