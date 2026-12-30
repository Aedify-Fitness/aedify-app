import 'dart:convert';

import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/http_ai_provider.dart';

/// Anthropic Messages API.
///
/// Structured answers use the prompt's schema plus local checks. The API's own
/// schema mode allows 24 optional and 16 nullable fields per request on the
/// supported models, and Aedify's workout schemas exceed that.
class AnthropicProvider extends HttpAiProvider {
  const AnthropicProvider(super.dio);

  static final _endpoint = Uri.https('api.anthropic.com', '/v1/messages');
  static const _version = '2023-06-01';

  @override
  Uri endpoint(AiProviderRequest request, {required bool isStream}) =>
      _endpoint;

  @override
  Map<String, String> headers(String apiKey) => {
    'x-api-key': apiKey,
    'anthropic-version': _version,
  };

  @override
  Map<String, Object?> body(
    AiProviderRequest request, {
    required bool isStream,
  }) {
    final prompt = request.prompt;
    return {
      'model': request.target.model,
      'max_tokens': request.target.outputLimit(prompt.maxOutputTokens),
      'system': prompt.system,
      'messages': [
        for (final (index, message) in prompt.messages.indexed)
          {
            'role': message.role.name,
            'content':
                prompt.images.isEmpty || index != prompt.messages.length - 1
                ? message.text
                : [
                    for (final image in prompt.images)
                      {
                        'type': 'image',
                        'source': {
                          'type': 'base64',
                          'media_type': image.mimeType,
                          'data': base64Encode(image.bytes),
                        },
                      },
                    {'type': 'text', 'text': message.text},
                  ],
          },
      ],
      if (isStream) 'stream': true,
    };
  }

  @override
  AiProviderResponse parse(Map<String, Object?> json) {
    final finish = _finish(json['stop_reason']) ?? AiFinishReason.complete;
    final usage = json['usage'] as Map<String, Object?>?;
    return AiProviderResponse(
      finishReason: finish,
      text: [
        for (final block in json['content']! as List<Object?>)
          if (block case {'type': 'text', 'text': final String text}) text,
      ].join(),
      usage: AiUsage(
        inputTokens: usage?['input_tokens'] as int?,
        outputTokens: usage?['output_tokens'] as int?,
      ),
    );
  }

  @override
  AiStreamDelta parseEvent(Map<String, Object?> event) =>
      switch (event['type']) {
        'message_start' => AiStreamDelta(
          inputTokens: switch (event['message']) {
            {'usage': {'input_tokens': final int tokens}} => tokens,
            _ => null,
          },
        ),
        'content_block_delta' => AiStreamDelta(
          text: switch (event['delta']) {
            {'type': 'text_delta', 'text': final String text} => text,
            _ => '',
          },
        ),
        'message_delta' => AiStreamDelta(
          finishReason: _finish(
            (event['delta'] as Map<String, Object?>?)?['stop_reason'],
          ),
          outputTokens: switch (event['usage']) {
            {'output_tokens': final int tokens} => tokens,
            _ => null,
          },
        ),
        _ => const AiStreamDelta(),
      };

  AiFinishReason? _finish(Object? reason) => switch (reason) {
    null => null,
    'refusal' => throw const AiFailure(AiErrorCode.providerRefusal),
    'max_tokens' || 'model_context_window_exceeded' => AiFinishReason.truncated,
    _ => AiFinishReason.complete,
  };
}
