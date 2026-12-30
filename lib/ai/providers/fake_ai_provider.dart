import 'dart:async';

import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';

/// One scripted answer or failure.
class FakeAiReply {
  const FakeAiReply(
    this.text, {
    this.finishReason = AiFinishReason.complete,
    this.delay = Duration.zero,
  }) : error = null;

  const FakeAiReply.error(AiErrorCode this.error, {this.delay = Duration.zero})
    : text = '',
      finishReason = AiFinishReason.complete;

  final String text;
  final AiFinishReason finishReason;
  final AiErrorCode? error;
  final Duration delay;
}

/// Deterministic provider for tests and the developer fixture screen. It
/// makes no network calls and never reads the API key.
class FakeAiProvider implements AiProvider {
  FakeAiProvider(List<FakeAiReply> replies) : _replies = [...replies];

  static const _usage = AiUsage(inputTokens: 100, outputTokens: 50);
  static const _chunkLength = 12;

  final List<FakeAiReply> _replies;

  /// Requests seen so far, in memory only.
  final requests = <AiProviderRequest>[];

  @override
  Future<AiProviderResponse> send(
    AiProviderRequest request,
    AiCancellation cancellation,
  ) async {
    requests.add(request);
    if (_replies.isEmpty) throw const AiFailure(AiErrorCode.unknown);
    final reply = _replies.removeAt(0);
    if (cancellation.isCancelled) throw const AiFailure(AiErrorCode.cancelled);
    if (reply.delay > Duration.zero) {
      final timeout = request.prompt.timeout;
      final isSlow = reply.delay > timeout;
      await Future.any<void>([
        Future<void>.delayed(isSlow ? timeout : reply.delay),
        cancellation.whenCancelled,
      ]);
      if (cancellation.isCancelled) {
        throw const AiFailure(AiErrorCode.cancelled);
      }
      if (isSlow) throw const AiFailure(AiErrorCode.timeout);
    }
    final error = reply.error;
    if (error != null) throw AiFailure(error);
    return AiProviderResponse(
      text: reply.text,
      finishReason: reply.finishReason,
      usage: _usage,
    );
  }

  @override
  Future<AiProviderResponse> stream(
    AiProviderRequest request,
    AiCancellation cancellation, {
    required void Function(String text) onText,
  }) async {
    final response = await send(request, cancellation);
    for (var i = 0; i < response.text.length; i += _chunkLength) {
      final end = i + _chunkLength;
      onText(
        response.text.substring(
          i,
          end > response.text.length ? response.text.length : end,
        ),
      );
    }
    return response;
  }
}
