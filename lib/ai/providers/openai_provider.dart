import 'dart:convert';

import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/http_ai_provider.dart';

/// OpenAI Chat Completions.
class OpenAiProvider extends HttpAiProvider {
  const OpenAiProvider(super.dio);

  static final _endpoint = Uri.https('api.openai.com', '/v1/chat/completions');

  /// This model rejects system messages.
  static const _noSystemRole = 'o1-mini';

  @override
  Uri endpoint(AiProviderRequest request, {required bool isStream}) =>
      _endpoint;

  @override
  Map<String, String> headers(String apiKey) => {
    'Authorization': 'Bearer $apiKey',
  };

  @override
  Map<String, Object?> body(
    AiProviderRequest request, {
    required bool isStream,
  }) {
    final prompt = request.prompt;
    final target = request.target;
    final foldsSystem = target.model.startsWith(_noSystemRole);
    return {
      'model': target.model,
      'max_completion_tokens': target.outputLimit(prompt.maxOutputTokens),
      'messages': [
        {'role': foldsSystem ? 'user' : 'system', 'content': prompt.system},
        for (final (index, message) in prompt.messages.indexed)
          {
            'role': message.role.name,
            'content':
                prompt.images.isEmpty || index != prompt.messages.length - 1
                ? message.text
                : [
                    for (final image in prompt.images)
                      {
                        'type': 'image_url',
                        'image_url': {'url': _dataUrl(image)},
                      },
                    {'type': 'text', 'text': message.text},
                  ],
          },
      ],
      // Guarantees JSON syntax. The app still checks the schema itself.
      if (prompt.isStructured && target.capabilities.jsonMode)
        'response_format': {'type': 'json_object'},
      if (isStream) ...{
        'stream': true,
        'stream_options': {'include_usage': true},
      },
    };
  }

  static String _dataUrl(AiPromptImage image) =>
      'data:${image.mimeType};base64,${base64Encode(image.bytes)}';

  @override
  AiProviderResponse parse(Map<String, Object?> json) {
    final choice =
        (json['choices']! as List<Object?>).first! as Map<String, Object?>;
    final message = choice['message']! as Map<String, Object?>;
    if (message['refusal'] != null) {
      throw const AiFailure(AiErrorCode.providerRefusal);
    }
    final usage = json['usage'] as Map<String, Object?>?;
    return AiProviderResponse(
      finishReason: _finish(choice['finish_reason']) ?? AiFinishReason.complete,
      text: message['content'] as String? ?? '',
      usage: AiUsage(
        inputTokens: usage?['prompt_tokens'] as int?,
        outputTokens: usage?['completion_tokens'] as int?,
      ),
    );
  }

  @override
  AiStreamDelta parseEvent(Map<String, Object?> event) {
    final usage = event['usage'] as Map<String, Object?>?;
    final choices = event['choices'] as List<Object?>? ?? const [];
    final choice = choices.isEmpty
        ? null
        : choices.first! as Map<String, Object?>;
    final delta = choice?['delta'] as Map<String, Object?>?;
    if (delta?['refusal'] != null) {
      throw const AiFailure(AiErrorCode.providerRefusal);
    }
    return AiStreamDelta(
      text: delta?['content'] as String? ?? '',
      finishReason: _finish(choice?['finish_reason']),
      inputTokens: usage?['prompt_tokens'] as int?,
      outputTokens: usage?['completion_tokens'] as int?,
    );
  }

  AiFinishReason? _finish(Object? reason) => switch (reason) {
    null => null,
    'length' => AiFinishReason.truncated,
    'content_filter' => throw const AiFailure(AiErrorCode.providerRefusal),
    _ => AiFinishReason.complete,
  };
}
