import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';

/// Reads the API key from secure storage at the moment of the call.
typedef AiKeyReader = Future<String?> Function();

class AiProviderRequest {
  const AiProviderRequest({
    required this.target,
    required this.prompt,
    required this.readKey,
  });

  final AiProviderTarget target;
  final AiPrompt prompt;
  final AiKeyReader readKey;

  @override
  String toString() => 'AiProviderRequest(${prompt.operation.key})';
}

enum AiFinishReason { complete, truncated }

class AiUsage {
  const AiUsage({this.inputTokens, this.outputTokens});

  final int? inputTokens;
  final int? outputTokens;
}

class AiProviderResponse {
  const AiProviderResponse({
    required this.text,
    this.finishReason = AiFinishReason.complete,
    this.usage = const AiUsage(),
  });

  final String text;
  final AiFinishReason finishReason;
  final AiUsage usage;

  @override
  String toString() => 'AiProviderResponse(${finishReason.name})';
}

/// One provider's wire format behind a shared contract.
///
/// Implementations throw only `AiFailure`, never retry by themselves, and
/// never log requests, answers, headers or keys.
abstract interface class AiProvider {
  Future<AiProviderResponse> send(
    AiProviderRequest request,
    AiCancellation cancellation,
  );

  /// Like [send], reporting text as it arrives through [onText].
  Future<AiProviderResponse> stream(
    AiProviderRequest request,
    AiCancellation cancellation, {
    required void Function(String text) onText,
  });
}
