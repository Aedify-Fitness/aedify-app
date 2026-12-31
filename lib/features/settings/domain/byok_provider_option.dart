import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';

class ByokProviderOption {
  const ByokProviderOption({
    required this.id,
    required this.providerName,
    required this.displayName,
    required this.description,
    required this.models,
  });

  final String id;
  final AiProviderName providerName;
  final String displayName;
  final String description;
  final List<ByokModelOption> models;

  /// Whether [modelId] is the low-cost default while pricier, more capable
  /// models are on offer.
  bool hasMoreCapableThan(String? modelId) =>
      models.length > 1 && modelId != null && modelId == cheapestModel?.id;

  /// The model offered first to new users: the lowest combined price.
  ByokModelOption? get cheapestModel {
    ByokModelOption? cheapest;
    for (final model in models) {
      if (cheapest == null ||
          model.totalCostPer1kTokens < cheapest.totalCostPer1kTokens) {
        cheapest = model;
      }
    }
    return cheapest;
  }
}
