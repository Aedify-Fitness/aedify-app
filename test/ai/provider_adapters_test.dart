import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/providers/anthropic_provider.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/providers/gemini_provider.dart';
import 'package:aedify/ai/providers/openai_provider.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/network/dio_client.dart';
import 'package:aedify/core/network/error_mapper.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/privacy/privacy_output_matchers.dart';
import '../support/privacy/privacy_sentinel_values.dart';
import 'support/ai_test_support.dart';

class _Adapter implements HttpClientAdapter {
  int status = 200;
  String body = '{}';
  DioExceptionType? failure;
  bool hangs = false;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final type = failure;
    if (type != null) {
      throw DioException(
        requestOptions: options,
        type: type,
        message: PrivacySentinelValues.fakeSourceExcerpt,
      );
    }
    if (hangs) await Completer<void>().future;
    final bytes = utf8.encode(body);
    // Split mid-character to prove the decoders handle chunk edges.
    return ResponseBody(
      Stream.fromIterable([
        for (var i = 0; i < bytes.length; i += 7)
          Uint8List.fromList(
            bytes.sublist(i, i + 7 > bytes.length ? bytes.length : i + 7),
          ),
      ]),
      status,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const key = PrivacySentinelValues.fakeApiKey;
  const promptText = PrivacySentinelValues.fakeInjuryNote;
  final logs = <String>[];
  late _Adapter http;
  late Map<AiProviderName, AiProvider> providers;

  setUp(() {
    logs.clear();
    http = _Adapter();
    final client = DioClient(
      logger: AppLogger(
        sink: (message, {required name, required level, error, stackTrace}) =>
            logs.add('$message $error $stackTrace'),
      ),
      errorMapper: const ErrorMapper(),
    );
    client.dio.httpClientAdapter = http;
    providers = {
      AiProviderName.openai: OpenAiProvider(client.dio),
      AiProviderName.anthropic: AnthropicProvider(client.dio),
      AiProviderName.google: GeminiProvider(client.dio),
    };
  });

  AiProviderRequest request(
    AiProviderName provider, {
    String model = 'model-x',
    bool structured = true,
    bool jsonMode = true,
    bool withImage = false,
    String? apiKey = key,
    Duration timeout = const Duration(seconds: 5),
  }) => AiProviderRequest(
    target: AiProviderTarget(
      provider: provider,
      model: model,
      configId: 'c',
      capabilities: AiCapabilities(
        text: true,
        images: true,
        jsonMode: jsonMode,
        streaming: true,
      ),
    ),
    prompt: AiPrompt(
      operation: AiOperationId.dailyWorkout,
      contextPolicy: AiContextPolicy.athlete,
      system: 'SYSTEM $promptText',
      messages: const [
        AiPromptMessage.user('first'),
        AiPromptMessage(AiMessageRole.assistant, 'reply'),
        AiPromptMessage.user('last'),
      ],
      images: withImage ? [AiTestSupport.image] : const [],
      responseTypes: structured ? {AiResponseType.dailyWorkout} : const {},
      sections: const [InstructionSection.tone],
      references: const [],
      candidateIds: const {},
      estimatedInputTokens: 10,
      maxOutputTokens: 1000,
      timeout: timeout,
    ),
    readKey: () async => apiKey,
  );

  String answer(AiProviderName provider, String text, {bool cut = false}) =>
      jsonEncode(switch (provider) {
        AiProviderName.anthropic => {
          'content': [
            {'type': 'thinking', 'thinking': 'hidden'},
            {'type': 'text', 'text': text},
          ],
          'stop_reason': cut ? 'max_tokens' : 'end_turn',
          'usage': {'input_tokens': 11, 'output_tokens': 7},
        },
        AiProviderName.google => {
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'hidden', 'thought': true},
                  {'text': text},
                ],
              },
              'finishReason': cut ? 'MAX_TOKENS' : 'STOP',
            },
          ],
          'usageMetadata': {
            'promptTokenCount': 11,
            'candidatesTokenCount': 4,
            'thoughtsTokenCount': 3,
          },
        },
        _ => {
          'choices': [
            {
              'message': {'content': text},
              'finish_reason': cut ? 'length' : 'stop',
            },
          ],
          'usage': {'prompt_tokens': 11, 'completion_tokens': 7},
        },
      });

  Future<AiErrorCode> failure(Future<Object?> Function() call) async {
    try {
      await call();
    } on AiFailure catch (error) {
      PrivacyOutputMatchers.expectNoLeakInString('$error ${error.detail}', [
        key,
        promptText,
        PrivacySentinelValues.fakeSourceExcerpt,
      ]);
      return error.code;
    }
    fail('expected an AiFailure');
  }

  Map<String, Object?> sent() =>
      http.requests.single.data as Map<String, Object?>;

  for (final provider in [
    AiProviderName.openai,
    AiProviderName.anthropic,
    AiProviderName.google,
  ]) {
    group(provider.name, () {
      test('parses text, finish reason and usage', () async {
        http.body = answer(provider, 'Grüße 💪');
        final result = await providers[provider]!.send(
          request(provider),
          AiCancellation(),
        );
        expect(result.text, 'Grüße 💪');
        expect(result.finishReason, AiFinishReason.complete);
        expect(result.usage.inputTokens, 11);
        expect(result.usage.outputTokens, 7);
        http.body = answer(provider, 'part', cut: true);
        final cut = await providers[provider]!.send(
          request(provider),
          AiCancellation(),
        );
        expect(cut.finishReason, AiFinishReason.truncated);
      });

      test('sends the key in a header only and never logs it', () async {
        http.body = answer(provider, 'ok');
        await providers[provider]!.send(request(provider), AiCancellation());
        final options = http.requests.single;
        expect(options.headers.values.join(' '), contains(key));
        expect(options.uri.toString(), isNot(contains(key)));
        expect(options.uri.scheme, 'https');
        expect(options.followRedirects, isFalse);
        expect(jsonEncode(options.data), isNot(contains(key)));
        http.failure = DioExceptionType.connectionError;
        await failure(
          () => providers[provider]!.send(request(provider), AiCancellation()),
        );
        PrivacyOutputMatchers.expectNoLeakInString(logs.join('\n'), [
          key,
          promptText,
          PrivacySentinelValues.fakeSourceExcerpt,
        ]);
        expect(logs, isNotEmpty);
      });

      test('makes one attempt and never calls without a key', () async {
        http.status = 503;
        expect(
          await failure(
            () =>
                providers[provider]!.send(request(provider), AiCancellation()),
          ),
          AiErrorCode.providerUnavailable,
        );
        expect(http.requests, hasLength(1));
        expect(
          await failure(
            () => providers[provider]!.send(
              request(provider, apiKey: null),
              AiCancellation(),
            ),
          ),
          AiErrorCode.apiKeyMissing,
        );
        expect(http.requests, hasLength(1));
      });

      for (final (status, code) in [
        (401, AiErrorCode.apiKeyInvalid),
        (403, AiErrorCode.apiKeyInvalid),
        (402, AiErrorCode.quotaExceeded),
        (404, AiErrorCode.capabilityBlocked),
        (413, AiErrorCode.payloadTooLarge),
        (429, AiErrorCode.rateLimited),
        (504, AiErrorCode.timeout),
        (529, AiErrorCode.providerUnavailable),
        (400, AiErrorCode.unknown),
        (302, AiErrorCode.unknown),
      ]) {
        test('maps HTTP $status to ${code.code}', () async {
          http
            ..status = status
            ..body = jsonEncode({
              'error': {'message': PrivacySentinelValues.fakeSourceExcerpt},
            });
          expect(
            await failure(
              () => providers[provider]!.send(
                request(provider),
                AiCancellation(),
              ),
            ),
            code,
          );
        });
      }

      test('maps transport failures and malformed answers', () async {
        for (final (type, code) in [
          (DioExceptionType.connectionError, AiErrorCode.offline),
          (DioExceptionType.receiveTimeout, AiErrorCode.timeout),
        ]) {
          http.failure = type;
          expect(
            await failure(
              () => providers[provider]!.send(
                request(provider),
                AiCancellation(),
              ),
            ),
            code,
          );
        }
        http.failure = null;
        for (final body in ['<html>', '{}', '[]', answer(provider, ' ')]) {
          http.body = body;
          expect(
            await failure(
              () => providers[provider]!.send(
                request(provider),
                AiCancellation(),
              ),
            ),
            AiErrorCode.invalidResponse,
            reason: body,
          );
        }
      });

      test('cancels at once and enforces one overall deadline', () async {
        http.hangs = true;
        final cancellation = AiCancellation();
        final pending = failure(
          () => providers[provider]!.send(request(provider), cancellation),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
        cancellation.cancel();
        expect(await pending, AiErrorCode.cancelled);
        expect(
          await failure(
            () => providers[provider]!.send(
              request(provider, timeout: const Duration(milliseconds: 20)),
              AiCancellation(),
            ),
          ),
          AiErrorCode.timeout,
        );
        final before = http.requests.length;
        expect(
          await failure(
            () => providers[provider]!.send(request(provider), cancellation),
          ),
          AiErrorCode.cancelled,
        );
        expect(http.requests, hasLength(before));
      });
    });
  }

  group('request bodies', () {
    Future<Map<String, Object?>> send(AiProviderRequest value) async {
      http.requests.clear();
      http.body = answer(value.target.provider, 'ok');
      await providers[value.target.provider]!.send(value, AiCancellation());
      return sent();
    }

    test('OpenAI: JSON mode, reasoning room, o1-mini and images', () async {
      final body = await send(request(AiProviderName.openai));
      expect(body['response_format'], {'type': 'json_object'});
      expect(body['max_completion_tokens'], 1000);
      expect((body['messages']! as List).first, containsPair('role', 'system'));
      expect(
        await send(request(AiProviderName.openai, jsonMode: false)),
        isNot(contains('response_format')),
      );
      final mini = await send(
        request(AiProviderName.openai, model: 'o1-mini', jsonMode: false),
      );
      expect((mini['messages']! as List).first, containsPair('role', 'user'));
      expect(mini['max_completion_tokens'], 17000);
      expect(
        jsonEncode(await send(request(AiProviderName.openai, withImage: true))),
        contains('data:image/jpeg;base64,AQID'),
      );
    });

    test('Anthropic: version header, system field and images', () async {
      final body = await send(
        request(AiProviderName.anthropic, withImage: true),
      );
      expect(http.requests.single.headers['anthropic-version'], '2023-06-01');
      expect(body['system'], contains('SYSTEM'));
      expect(body['max_tokens'], 1000);
      expect(body, isNot(contains('temperature')));
      final last = (body['messages']! as List).last as Map<String, Object?>;
      expect(jsonEncode(last), contains('"data":"AQID"'));
      expect(last['role'], 'user');
    });

    test('Gemini: roles, JSON type and thinking room', () async {
      final body = await send(request(AiProviderName.google, withImage: true));
      expect(body['generationConfig'], {
        'maxOutputTokens': 9192,
        'responseMimeType': 'application/json',
      });
      expect(
        [for (final item in body['contents']! as List) (item as Map)['role']],
        ['user', 'model', 'user'],
      );
      expect(jsonEncode(body), contains('"mimeType":"image/jpeg"'));
    });
  });

  group('provider-specific failures', () {
    for (final (provider, status, body, code) in [
      (
        AiProviderName.openai,
        429,
        '{"error":{"code":"insufficient_quota"}}',
        AiErrorCode.quotaExceeded,
      ),
      (
        AiProviderName.openai,
        400,
        '{"error":{"code":"context_length_exceeded"}}',
        AiErrorCode.payloadTooLarge,
      ),
      (
        AiProviderName.google,
        400,
        '{"error":{"status":"INVALID_ARGUMENT","details":'
            '[{"reason":"API_KEY_INVALID"}]}}',
        AiErrorCode.apiKeyInvalid,
      ),
      (
        AiProviderName.anthropic,
        400,
        '{"error":{"type":"billing_error"}}',
        AiErrorCode.quotaExceeded,
      ),
      (
        AiProviderName.openai,
        200,
        '{"choices":[{"message":{"refusal":"no"},"finish_reason":"stop"}]}',
        AiErrorCode.providerRefusal,
      ),
      (
        AiProviderName.anthropic,
        200,
        '{"content":[],"stop_reason":"refusal"}',
        AiErrorCode.providerRefusal,
      ),
      (
        AiProviderName.google,
        200,
        '{"promptFeedback":{"blockReason":"SAFETY"}}',
        AiErrorCode.providerRefusal,
      ),
      (
        AiProviderName.google,
        200,
        '{"candidates":[{"finishReason":"SAFETY"}]}',
        AiErrorCode.providerRefusal,
      ),
    ]) {
      test('${provider.name}: ${code.code} from $status', () async {
        http
          ..status = status
          ..body = body;
        expect(
          await failure(
            () =>
                providers[provider]!.send(request(provider), AiCancellation()),
          ),
          code,
        );
      });
    }
  });

  group('streaming', () {
    const streams = {
      AiProviderName.openai:
          'data: {"choices":[{"delta":{"content":"Hé"}}]}\n\n'
          'data: {"choices":[{"delta":{"content":"llo"},'
          '"finish_reason":"stop"}]}\n\n'
          'data: {"choices":[],"usage":{"prompt_tokens":5,'
          '"completion_tokens":2}}\n\ndata: [DONE]\n\n',
      AiProviderName.anthropic:
          'event: message_start\n'
          'data: {"type":"message_start","message":{"usage":'
          '{"input_tokens":5}}}\n\n'
          'event: ping\ndata: {"type":"ping"}\n\n'
          'data: {"type":"content_block_delta","delta":'
          '{"type":"text_delta","text":"Hé"}}\n\n'
          'data: {"type":"content_block_delta","delta":'
          '{"type":"text_delta","text":"llo"}}\n\n'
          'data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},'
          '"usage":{"output_tokens":2}}\n\n'
          'data: {"type":"message_stop"}\n\n',
      AiProviderName.google:
          'data: {"candidates":[{"content":{"parts":[{"text":"Hé"}]}}]}\r\n\r\n'
          'data: {"candidates":[{"content":{"parts":[{"text":"llo"}]},'
          '"finishReason":"STOP"}],"usageMetadata":{"promptTokenCount":5,'
          '"candidatesTokenCount":2}}\r\n\r\n',
    };

    for (final entry in streams.entries) {
      test('${entry.key.name} reports text as it arrives', () async {
        http.body = entry.value;
        final parts = <String>[];
        final result = await providers[entry.key]!.stream(
          request(entry.key, structured: false),
          AiCancellation(),
          onText: parts.add,
        );
        expect(parts, ['Hé', 'llo']);
        expect(result.text, 'Héllo');
        expect(result.usage.inputTokens, 5);
        expect(result.usage.outputTokens, 2);
      });

      test('${entry.key.name} fails when the stream ends early', () async {
        http.body = '${entry.value.split('\n').take(1).join()}\n\n';
        expect(
          await failure(
            () => providers[entry.key]!.stream(
              request(entry.key),
              AiCancellation(),
              onText: (_) {},
            ),
          ),
          AiErrorCode.providerUnavailable,
        );
      });
    }

    test('an error event ends the stream', () async {
      http.body =
          'data: {"type":"error","error":{"type":"overloaded_error"}}\n\n';
      expect(
        await failure(
          () => providers[AiProviderName.anthropic]!.stream(
            request(AiProviderName.anthropic),
            AiCancellation(),
            onText: (_) {},
          ),
        ),
        AiErrorCode.providerUnavailable,
      );
    });
  });

  test('fake provider scripts answers, errors, delays and cancel', () async {
    final slow = request(
      AiProviderName.openai,
      timeout: const Duration(milliseconds: 10),
    );
    final fake = FakeAiProvider(const [
      FakeAiReply('hello'),
      FakeAiReply.error(AiErrorCode.quotaExceeded),
      FakeAiReply('late', delay: Duration(seconds: 1)),
      FakeAiReply('x'),
    ]);
    expect((await fake.send(slow, AiCancellation())).text, 'hello');
    expect(
      await failure(() => fake.send(slow, AiCancellation())),
      AiErrorCode.quotaExceeded,
    );
    expect(
      await failure(() => fake.send(slow, AiCancellation())),
      AiErrorCode.timeout,
    );
    expect(
      await failure(() => fake.send(slow, AiCancellation()..cancel())),
      AiErrorCode.cancelled,
    );
  });

  test('ai/ and core/ keep their dependency direction', () {
    for (final (folder, banned) in [
      (
        'lib/ai',
        ['package:aedify/features/', 'package:aedify/app/', 'material.dart'],
      ),
      ('lib/core', ['package:aedify/features/', 'package:aedify/ai/']),
    ]) {
      for (final file in Directory(folder).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final imports = file.readAsLinesSync().where(
          (line) => line.startsWith('import '),
        );
        for (final value in banned) {
          expect(
            imports.where((line) => line.contains(value)),
            isEmpty,
            reason: file.path,
          );
        }
      }
    }
  });
}
