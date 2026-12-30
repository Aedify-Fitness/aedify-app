import 'dart:async';
import 'dart:convert';

import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/provider_error_mapper.dart';
import 'package:aedify/ai/providers/sse_decoder.dart';
import 'package:dio/dio.dart';

/// What one streamed event added.
class AiStreamDelta {
  const AiStreamDelta({
    this.text = '',
    this.finishReason,
    this.inputTokens,
    this.outputTokens,
  });

  final String text;
  final AiFinishReason? finishReason;
  final int? inputTokens;
  final int? outputTokens;
}

/// Shared transport for the hand-written adapters: one attempt, one overall
/// deadline, cancellation, and no provider payload in any thrown error.
abstract class HttpAiProvider implements AiProvider {
  const HttpAiProvider(
    this._dio, {
    ProviderErrorMapper errors = const ProviderErrorMapper(),
    SseDecoder events = const SseDecoder(),
  }) : _errors = errors,
       _events = events;

  final Dio _dio;
  final ProviderErrorMapper _errors;
  final SseDecoder _events;

  Uri endpoint(AiProviderRequest request, {required bool isStream});

  Map<String, String> headers(String apiKey);

  Map<String, Object?> body(
    AiProviderRequest request, {
    required bool isStream,
  });

  /// Reads a full answer. Throws `AiFailure` for a refusal.
  AiProviderResponse parse(Map<String, Object?> json);

  /// Reads one streamed event. Throws `AiFailure` for a refusal.
  AiStreamDelta parseEvent(Map<String, Object?> event);

  @override
  Future<AiProviderResponse> send(
    AiProviderRequest request,
    AiCancellation cancellation,
  ) => _run(request, cancellation, (token) async {
    final response = await _post(request, token, isStream: false);
    final text = await _read(response.data!);
    final decoded = _tryDecode(text);
    if (response.statusCode != 200) {
      throw _errors.fromStatus(response.statusCode, decoded);
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiFailure(AiErrorCode.invalidResponse);
    }
    return _checked(parse(decoded));
  });

  @override
  Future<AiProviderResponse> stream(
    AiProviderRequest request,
    AiCancellation cancellation, {
    required void Function(String text) onText,
  }) => _run(request, cancellation, (token) async {
    final response = await _post(request, token, isStream: true);
    if (response.statusCode != 200) {
      throw _errors.fromStatus(
        response.statusCode,
        _tryDecode(await _read(response.data!)),
      );
    }
    final text = StringBuffer();
    AiFinishReason? finish;
    int? input;
    int? output;
    await for (final event in _events.decode(response.data!.stream)) {
      if (event['error'] != null) throw _errors.fromEvent(event);
      final delta = parseEvent(event);
      if (delta.text.isNotEmpty && !cancellation.isCancelled) {
        text.write(delta.text);
        onText(delta.text);
      }
      finish = delta.finishReason ?? finish;
      input = delta.inputTokens ?? input;
      output = delta.outputTokens ?? output;
    }
    // Without a finish reason the connection closed early.
    if (finish == null) {
      throw const AiFailure(AiErrorCode.providerUnavailable);
    }
    return _checked(
      AiProviderResponse(
        text: text.toString(),
        finishReason: finish,
        usage: AiUsage(inputTokens: input, outputTokens: output),
      ),
    );
  });

  AiProviderResponse _checked(AiProviderResponse response) =>
      response.text.trim().isEmpty
      ? throw const AiFailure(AiErrorCode.invalidResponse)
      : response;

  Future<Response<ResponseBody>> _post(
    AiProviderRequest request,
    CancelToken token, {
    required bool isStream,
  }) async {
    final key = (await request.readKey())?.trim() ?? '';
    if (key.isEmpty) throw const AiFailure(AiErrorCode.apiKeyMissing);
    return _dio.postUri<ResponseBody>(
      endpoint(request, isStream: isStream),
      data: body(request, isStream: isStream),
      cancelToken: token,
      options: Options(
        headers: headers(key),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.stream,
        sendTimeout: request.prompt.timeout,
        receiveTimeout: request.prompt.timeout,
        // A redirect would forward the key to another address.
        followRedirects: false,
        validateStatus: (_) => true,
      ),
    );
  }

  Future<AiProviderResponse> _run(
    AiProviderRequest request,
    AiCancellation cancellation,
    Future<AiProviderResponse> Function(CancelToken token) call,
  ) async {
    if (cancellation.isCancelled) throw const AiFailure(AiErrorCode.cancelled);
    final token = CancelToken();
    final stopped = Completer<AiProviderResponse>();
    void stop(AiErrorCode code) {
      if (stopped.isCompleted) return;
      stopped.completeError(AiFailure(code));
      token.cancel();
    }

    final deadline = Timer(
      request.prompt.timeout,
      () => stop(AiErrorCode.timeout),
    );
    unawaited(
      cancellation.whenCancelled.then((_) => stop(AiErrorCode.cancelled)),
    );
    final work = _guard(() => call(token));
    try {
      return await Future.any([work, stopped.future]);
    } finally {
      deadline.cancel();
      // The loser of the race may still fail; its error is already handled.
      work.ignore();
      stopped.future.ignore();
    }
  }

  /// Dio and format errors hold headers and bodies, so none may escape.
  Future<AiProviderResponse> _guard(
    Future<AiProviderResponse> Function() call,
  ) async {
    try {
      return await call();
    } on AiFailure {
      rethrow;
    } on DioException catch (error) {
      throw _errors.fromTransport(error);
    } on FormatException {
      throw const AiFailure(AiErrorCode.invalidResponse);
    } on TypeError {
      throw const AiFailure(AiErrorCode.invalidResponse);
    } on Object {
      throw const AiFailure(AiErrorCode.unknown);
    }
  }

  Future<String> _read(ResponseBody body) =>
      body.stream.cast<List<int>>().transform(utf8.decoder).join();

  Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
