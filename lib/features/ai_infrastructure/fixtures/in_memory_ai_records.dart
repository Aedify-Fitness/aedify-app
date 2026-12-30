import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_access.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_run_recorder.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';

/// Provider access without setup, keys or network.
class FixtureAiProviderAccess implements AiProviderAccess {
  FixtureAiProviderAccess(this.provider, {this.blockedBy, this.target = free});

  static const free = AiProviderTarget(
    provider: AiProviderName.openai,
    model: 'fixture-model',
    configId: 'fixture-config',
    capabilities: AiCapabilities(
      text: true,
      images: true,
      jsonMode: true,
      streaming: true,
    ),
    inputCostPer1k: 0,
    outputCostPer1k: 0,
  );

  final AiProvider provider;
  final AiErrorCode? blockedBy;
  final AiProviderTarget target;

  @override
  Future<AiProviderTarget> open(AiOperationSpec spec) async {
    final code = blockedBy;
    if (code != null) throw AiFailure(code);
    return target;
  }

  @override
  AiProvider providerFor(AiProviderTarget target) => provider;

  @override
  Future<String?> readKey(AiProviderTarget target) async => null;
}

class InMemoryAiRunRecorder implements AiRunRecorder {
  int started = 0;
  final summaries = <AiRunSummary>[];
  final validations = <(bool isPassed, List<String> codes, bool repairs)>[];

  @override
  Future<String> start(
    AiPreparedOperation operation,
    Map<String, Object> candidateDiagnostics,
  ) async => 'snapshot-${++started}';

  @override
  Future<void> finish(String snapshotId, AiRunSummary summary) async =>
      summaries.add(summary);

  @override
  Future<void> validation({
    required String snapshotId,
    required Set<AiResponseType> expectedTypes,
    required bool isPassed,
    required List<String> codes,
    required bool triggersRepair,
  }) async => validations.add((isPassed, codes, triggersRepair));
}

class InMemoryAiConsentStore implements AiConsentStore {
  InMemoryAiConsentStore({Set<AiConsentType> given = const {}})
    : given = {...given};

  final Set<AiConsentType> given;

  @override
  Future<Set<AiConsentType>> standing(AiProviderTarget target) async => {
    for (final type in given)
      if (!type.isPerOperation) type,
  };

  @override
  Future<void> record({
    required Set<AiConsentType> types,
    required AiOperationId operation,
    required AiProviderTarget target,
    String? sourceEntityId,
    List<String> mediaSessionIds = const [],
  }) async => given.addAll(types);
}
