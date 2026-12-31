import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_access.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/core/db/daos/ai_provider_config_dao.dart';
import 'package:aedify/core/network/network_status.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/features/settings/data/byok_repository.dart';
import 'package:aedify/features/settings/data/provider_capability_repository.dart';
import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/provider_validation_status.dart';

/// Opens the active BYOK provider. Checks run from cheapest to slowest and
/// stop at the first gap. JSON mode is optional, so its absence never blocks.
class ByokAiProviderAccess implements AiProviderAccess {
  const ByokAiProviderAccess({
    required ByokRepository byok,
    required ProviderCapabilityRepository capabilities,
    required NetworkStatus network,
    required AiProviderConfigDao configs,
    required SecureStorageService secureStorage,
    required Map<AiProviderName, AiProvider> providers,
  }) : _byok = byok,
       _capabilities = capabilities,
       _network = network,
       _configs = configs,
       _secureStorage = secureStorage,
       _providers = providers;

  final ByokRepository _byok;
  final ProviderCapabilityRepository _capabilities;
  final NetworkStatus _network;
  final AiProviderConfigDao _configs;
  final SecureStorageService _secureStorage;
  final Map<AiProviderName, AiProvider> _providers;

  @override
  Future<AiProviderTarget> open(AiOperationSpec spec) async {
    final config = await _byok.getActiveConfig();
    if (config == null) {
      throw const AiFailure(AiErrorCode.providerNotConfigured);
    }
    if (!config.hasKey) throw const AiFailure(AiErrorCode.apiKeyMissing);
    if (config.lastValidationStatus == ProviderValidationStatus.invalid) {
      throw const AiFailure(AiErrorCode.apiKeyInvalid);
    }
    final model = config.selectedModel;
    if (model == null || !_providers.containsKey(config.providerName)) {
      throw const AiFailure(AiErrorCode.capabilityBlocked);
    }
    final price = await _price(config.providerName, model);
    // A saved model the app no longer offers has been retired by its provider.
    if (price == null) throw const AiFailure(AiErrorCode.capabilityBlocked);
    if (!await _network.check()) throw const AiFailure(AiErrorCode.offline);
    final capability = await _capabilities.getCapability(
      providerName: config.providerName,
      modelName: model,
    );
    if (capability == null ||
        !capability.supportsTextInput ||
        (spec.requiresImages && !capability.supportsImageInput)) {
      throw const AiFailure(AiErrorCode.capabilityBlocked);
    }
    return AiProviderTarget(
      provider: config.providerName,
      model: model,
      configId: config.id,
      capabilities: AiCapabilities(
        text: capability.supportsTextInput,
        images: capability.supportsImageInput,
        jsonMode: capability.supportsJsonSchemaMode,
        streaming: capability.supportsStreaming,
        maxContextTokens: capability.maxContextTokens,
        maxOutputTokens: capability.maxOutputTokens,
        maxImages: capability.maxImagesPerRequest,
      ),
      inputCostPer1k: price.inputCostPer1kTokens,
      outputCostPer1k: price.outputCostPer1kTokens,
    );
  }

  Future<ByokModelOption?> _price(AiProviderName provider, String model) async {
    for (final option in await _byok.getProviderOptions()) {
      if (option.providerName != provider) continue;
      for (final item in option.models) {
        if (item.id == model) return item;
      }
    }
    return null;
  }

  @override
  AiProvider providerFor(AiProviderTarget target) =>
      _providers[target.provider] ??
      (throw const AiFailure(AiErrorCode.capabilityBlocked));

  @override
  Future<String?> readKey(AiProviderTarget target) async {
    final config = await _configs.getById(target.configId);
    // The key belongs to one provider; never send it to another.
    if (config == null || config.providerName != target.provider.dbValue) {
      return null;
    }
    return _secureStorage.readProviderApiKey(config.secureKeyAlias);
  }
}
