import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_operation_runner.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Drives one AI run at a time and pauses wherever the user must decide.
class AiOperationController extends Notifier<AiOperationState> {
  AiOperationRequest? _request;
  AiPreparedOperation? _prepared;
  AiCancellation _cancellation = AiCancellation();

  /// Continues the paused step once consent is given.
  Future<void> Function(Set<AiConsentType> granted)? _afterConsent;

  AiOperationRunner get _runner =>
      ref.read(AppProviders.aiOperationRunnerProvider);

  @override
  AiOperationState build() {
    ref.onDispose(() => _cancellation.cancel());
    return const AiOperationState();
  }

  /// Starts [request]. Ignored while another run is open.
  Future<void> start(AiOperationRequest request) async {
    if (state.phase.isOpen) return;
    _request = request;
    _prepared = null;
    final run = _cancellation = AiCancellation();
    state = const AiOperationState(phase: AiOperationPhase.checkingProvider);
    await _guard(run, () async {
      final target = await _runner.open(request);
      final missing = await _runner.missingConsents(request, target);
      if (run.isCancelled) return;
      if (missing.isEmpty) return _prepare(run, request, target, const {});
      _afterConsent = (granted) => _prepare(run, request, target, granted);
      state = AiOperationState(
        phase: AiOperationPhase.awaitingConsent,
        target: target,
        missingConsents: missing,
      );
    });
  }

  /// Runs the last request again after a failure or a cancel.
  Future<void> retry() async {
    final request = _request;
    if (request != null) await start(request);
  }

  /// Records the consents on screen and continues.
  Future<void> giveConsent() async {
    final next = _afterConsent;
    final request = _request;
    final target = state.target;
    if (state.phase != AiOperationPhase.awaitingConsent ||
        next == null ||
        request == null ||
        target == null) {
      return;
    }
    _afterConsent = null;
    final run = _cancellation;
    final granted = state.missingConsents;
    state = AiOperationState(
      phase: AiOperationPhase.buildingPrompt,
      target: target,
    );
    await _guard(run, () async {
      await _runner.recordConsents(request, target, granted);
      if (!run.isCancelled) await next(granted);
    });
  }

  Future<void> confirmCost() async {
    final prepared = _prepared;
    if (state.phase != AiOperationPhase.awaitingCostConfirmation ||
        prepared == null) {
      return;
    }
    await _guard(_cancellation, () => _execute(_cancellation, prepared));
  }

  /// Asks to pay for one more repair. The user sees the cost note first.
  void requestRepairAgain() {
    final outcome = state.outcome;
    final prepared = _prepared;
    if (!state.canRepairAgain ||
        outcome is! AiInvalidOutcome ||
        prepared == null) {
      return;
    }
    final run = _cancellation = AiCancellation();
    _afterConsent = (_) async {
      final result = await _runner.repairAgain(
        prepared,
        outcome,
        cancellation: run,
        onStage: (stage) => _onStage(run, prepared.target, stage),
      );
      _finish(run, prepared.target, result);
    };
    state = AiOperationState(
      phase: AiOperationPhase.awaitingConsent,
      target: prepared.target,
      missingConsents: const {AiConsentType.repairRetryCost},
    );
  }

  /// Stops at once. A late answer is dropped and nothing is saved.
  void cancel() {
    if (!state.phase.isOpen) return;
    _cancellation.cancel();
    _afterConsent = null;
    state = const AiOperationState(
      phase: AiOperationPhase.cancelled,
      error: AiErrorCode.cancelled,
    );
  }

  /// Called by the owning feature after it stored a reviewed draft.
  void markSaved() {
    if (state.phase != AiOperationPhase.reviewReady) return;
    _clear();
    state = const AiOperationState(phase: AiOperationPhase.saved);
  }

  /// Drops every draft, prompt and answer from memory.
  void reset() {
    _cancellation.cancel();
    _clear();
    _request = null;
    state = const AiOperationState();
  }

  void _clear() {
    _prepared = null;
    _afterConsent = null;
  }

  Future<void> _prepare(
    AiCancellation run,
    AiOperationRequest request,
    AiProviderTarget target,
    Set<AiConsentType> granted,
  ) async {
    state = AiOperationState(
      phase: AiOperationPhase.buildingPrompt,
      target: target,
    );
    final (prepared, gap) = await _runner.prepare(
      request,
      target,
      granted: granted,
    );
    if (run.isCancelled) return;
    if (prepared == null) {
      state = AiOperationState(
        phase: AiOperationPhase.needsInput,
        target: target,
        outcome: gap,
      );
      return;
    }
    _prepared = prepared;
    if (prepared.needsCostConfirmation) {
      state = AiOperationState(
        phase: AiOperationPhase.awaitingCostConfirmation,
        target: target,
        estimatedCostUsd: prepared.estimatedCostUsd,
      );
      return;
    }
    await _execute(run, prepared);
  }

  Future<void> _execute(
    AiCancellation run,
    AiPreparedOperation prepared,
  ) async {
    state = AiOperationState(
      phase: AiOperationPhase.sending,
      target: prepared.target,
    );
    final outcome = await _runner.execute(
      prepared,
      cancellation: run,
      onStage: (stage) => _onStage(run, prepared.target, stage),
      onText: (text) {
        if (run.isCancelled) return;
        state = AiOperationState(
          phase: AiOperationPhase.streaming,
          target: prepared.target,
          streamedText: state.streamedText + text,
        );
      },
    );
    _finish(run, prepared.target, outcome);
  }

  void _onStage(AiCancellation run, AiProviderTarget target, AiRunStage stage) {
    if (run.isCancelled) return;
    state = AiOperationState(
      phase: switch (stage) {
        AiRunStage.sending => AiOperationPhase.sending,
        AiRunStage.streaming => AiOperationPhase.streaming,
        AiRunStage.validating => AiOperationPhase.validating,
        AiRunStage.repairing => AiOperationPhase.repairing,
      },
      target: target,
    );
  }

  void _finish(
    AiCancellation run,
    AiProviderTarget target,
    AiOperationOutcome outcome,
  ) {
    if (run.isCancelled) return;
    state = AiOperationState(
      phase: switch (outcome) {
        AiTextOutcome() || AiReviewOutcome() => AiOperationPhase.reviewReady,
        AiNeedsInputOutcome() => AiOperationPhase.needsInput,
        AiBlockedOutcome() => AiOperationPhase.failedNonRetryable,
        AiInvalidOutcome() => AiOperationPhase.failedRetryable,
      },
      target: target,
      outcome: outcome,
      error: switch (outcome) {
        AiBlockedOutcome() => AiErrorCode.providerRefusal,
        AiInvalidOutcome() => AiErrorCode.schemaValidationFailed,
        _ => null,
      },
    );
  }

  Future<void> _guard(
    AiCancellation run,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on Object catch (error) {
      if (run.isCancelled) return;
      final code = error is AiFailure ? error.code : AiErrorCode.unknown;
      state = AiOperationState(
        phase: switch (code) {
          AiErrorCode.providerNotConfigured || AiErrorCode.apiKeyMissing =>
            AiOperationPhase.blockedProviderNotConfigured,
          AiErrorCode.capabilityBlocked => AiOperationPhase.blockedCapability,
          _ when code.isRetryable => AiOperationPhase.failedRetryable,
          _ => AiOperationPhase.failedNonRetryable,
        },
        target: state.target,
        error: code,
      );
    }
  }
}
