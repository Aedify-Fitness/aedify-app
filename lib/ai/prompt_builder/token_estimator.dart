import 'package:aedify/ai/prompt_builder/ai_prompt.dart';

/// Rough, provider-neutral token counts. Rounds up so budgets stay safe.
class TokenEstimator {
  const TokenEstimator();

  static const _charactersPerToken = 3.5;
  static const _tokensPerImage = 1600;

  int text(String value) => (value.length / _charactersPerToken).ceil();

  int prompt({
    required String system,
    required List<AiPromptMessage> messages,
    required int imageCount,
  }) =>
      text(system) +
      messages.fold<int>(0, (sum, message) => sum + text(message.text)) +
      imageCount * _tokensPerImage;
}
