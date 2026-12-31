import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';

/// Opens the user's active provider after checking it can run an operation.
abstract interface class AiProviderAccess {
  /// Throws `AiFailure` when setup, key, network or capability is missing.
  Future<AiProviderTarget> open(AiOperationSpec spec);

  AiProvider providerFor(AiProviderTarget target);

  /// Reads the key for [target] from secure storage.
  Future<String?> readKey(AiProviderTarget target);
}
