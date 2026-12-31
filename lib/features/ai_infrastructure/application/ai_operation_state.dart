import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';

enum AiOperationPhase {
  idle,
  checkingProvider,
  blockedProviderNotConfigured,
  blockedCapability,
  awaitingConsent,
  buildingPrompt,
  awaitingCostConfirmation,
  sending,
  streaming,
  validating,
  repairing,
  reviewReady,
  needsInput,
  failedRetryable,
  failedNonRetryable,
  cancelled,
  saved;

  /// Work is running and can be cancelled.
  bool get isWorking => switch (this) {
    checkingProvider ||
    buildingPrompt ||
    sending ||
    streaming ||
    validating ||
    repairing => true,
    _ => false,
  };

  /// A run is open, so another must not start.
  bool get isOpen =>
      isWorking || this == awaitingConsent || this == awaitingCostConfirmation;
}

/// What the screen shows. Streamed text and drafts live in memory only.
class AiOperationState {
  const AiOperationState({
    this.phase = AiOperationPhase.idle,
    this.target,
    this.missingConsents = const {},
    this.estimatedCostUsd,
    this.streamedText = '',
    this.outcome,
    this.error,
  });

  final AiOperationPhase phase;
  final AiProviderTarget? target;
  final Set<AiConsentType> missingConsents;

  /// Null while awaiting confirmation means the price is unknown.
  final double? estimatedCostUsd;
  final String streamedText;
  final AiOperationOutcome? outcome;
  final AiErrorCode? error;

  /// The user may pay for one more repair of the last answer.
  bool get canRepairAgain => switch (outcome) {
    AiInvalidOutcome(:final retry) => retry != null && !phase.isOpen,
    _ => false,
  };

  @override
  String toString() => 'AiOperationState(${phase.name})';
}
