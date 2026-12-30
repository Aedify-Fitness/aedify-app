import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';

enum AiSnapshotStatus {
  started('started'),
  succeeded('succeeded'),
  failed('failed'),
  blocked('blocked'),
  needsInput('needs_input'),
  repaired('repaired');

  const AiSnapshotStatus(this.code);

  final String code;
}

enum AiSnapshotValidation {
  notRequired('not_required'),
  valid('valid'),
  invalid('invalid'),
  repaired('repaired'),
  failed('failed');

  const AiSnapshotValidation(this.code);

  final String code;
}

/// Payload-free facts at the end of a run.
class AiRunSummary {
  const AiRunSummary({
    required this.status,
    this.validation,
    this.issueCodes = const [],
    this.errorCode,
    this.repairAttempts = 0,
    this.inputTokens,
    this.outputTokens,
    this.costUsd,
    this.latency,
  });

  final AiSnapshotStatus status;
  final AiSnapshotValidation? validation;
  final List<String> issueCodes;
  final String? errorCode;
  final int repairAttempts;
  final int? inputTokens;
  final int? outputTokens;
  final double? costUsd;
  final Duration? latency;
}

/// Stores traceability records. No prompt, answer, candidate list or invalid
/// JSON may pass through this interface.
abstract interface class AiRunRecorder {
  Future<String> start(
    AiPreparedOperation operation,
    Map<String, Object> candidateDiagnostics,
  );

  Future<void> finish(String snapshotId, AiRunSummary summary);

  Future<void> validation({
    required String snapshotId,
    required Set<AiResponseType> expectedTypes,
    required bool isPassed,
    required List<String> codes,
    required bool triggersRepair,
  });
}

/// Remembers which consents the user gave.
abstract interface class AiConsentStore {
  /// Standing consents for [target]. Per-operation consents are never here.
  Future<Set<AiConsentType>> standing(AiProviderTarget target);

  Future<void> record({
    required Set<AiConsentType> types,
    required AiOperationId operation,
    required AiProviderTarget target,
    String? sourceEntityId,
    List<String> mediaSessionIds,
  });
}
