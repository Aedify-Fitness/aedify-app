import 'package:aedify/shared/domain/ai_provider_name.dart';

/// What the chosen model can do, as last reported to the app.
class AiCapabilities {
  const AiCapabilities({
    required this.text,
    required this.images,
    required this.jsonMode,
    required this.streaming,
    this.maxContextTokens,
    this.maxOutputTokens,
    this.maxImages,
  });

  final bool text;
  final bool images;

  /// Optional. Without it, prompts plus local checks and repair still work.
  final bool jsonMode;
  final bool streaming;
  final int? maxContextTokens;
  final int? maxOutputTokens;
  final int? maxImages;
}

/// The provider and model one run uses. Never holds the API key.
class AiProviderTarget {
  const AiProviderTarget({
    required this.provider,
    required this.model,
    required this.configId,
    required this.capabilities,
    this.inputCostPer1k,
    this.outputCostPer1k,
  });

  final AiProviderName provider;
  final String model;
  final String configId;
  final AiCapabilities capabilities;

  /// US dollars; null when the app does not know the price.
  final double? inputCostPer1k;
  final double? outputCostPer1k;

  /// Extra output room for models that think before they answer. Thinking
  /// counts against the output limit and is billed as output.
  int get reasoningAllowance => switch (provider) {
    AiProviderName.google => 8192,
    AiProviderName.openai when model.startsWith('o1') => 16000,
    _ => 0,
  };

  int outputLimit(int requested) {
    final wanted = requested + reasoningAllowance;
    final limit = capabilities.maxOutputTokens;
    return limit != null && limit < wanted ? limit : wanted;
  }
}
