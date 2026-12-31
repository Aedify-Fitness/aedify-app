import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';

/// Highest likely price of one call, in US dollars.
class AiCostEstimator {
  const AiCostEstimator();

  static const confirmationThreshold = 0.10;

  /// Assumes the full output allowance; null when the price is unknown.
  double? estimate(AiPrompt prompt, AiProviderTarget target) => cost(
    target,
    inputTokens: prompt.estimatedInputTokens,
    outputTokens: target.outputLimit(prompt.maxOutputTokens),
  );

  double? cost(
    AiProviderTarget target, {
    required int inputTokens,
    required int outputTokens,
  }) {
    final input = target.inputCostPer1k;
    final output = target.outputCostPer1k;
    if (input == null || output == null) return null;
    return inputTokens / 1000 * input + outputTokens / 1000 * output;
  }

  /// An unknown price is treated as a high one.
  bool needsConfirmation(double? estimate) =>
      estimate == null || estimate > confirmationThreshold;
}
