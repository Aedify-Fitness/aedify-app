import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/privacy/ai_privacy_guard.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_builder.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_access.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/repair/structured_output_repair_service.dart';
import 'package:aedify/ai/runner/ai_cost_estimator.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_run_recorder.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/validation/ai_response_validator.dart';
import 'package:aedify/ai/validation/ai_validation_result.dart';
import 'package:aedify/core/logging/app_logger.dart';

enum AiRunStage { sending, streaming, validating, repairing }

/// Runs one AI operation: gate, consent, prompt, privacy guard, call, local
/// checks and at most one automatic repair. It returns drafts and never saves
/// them. Callers drive the steps so the user can approve each one.
class AiOperationRunner {
  AiOperationRunner({
    required AiProviderAccess access,
    required PromptBuilder prompts,
    required AiRunRecorder recorder,
    required AiConsentStore consents,
    AiResponseValidator validator = const AiResponseValidator(),
    AiPrivacyGuard guard = const AiPrivacyGuard(),
    AiCostEstimator costs = const AiCostEstimator(),
    AppLogger? logger,
  }) : _access = access,
       _prompts = prompts,
       _recorder = recorder,
       _consents = consents,
       _validator = validator,
       _guard = guard,
       _costs = costs,
       _repairs = StructuredOutputRepairService(prompts),
       _logger = logger ?? AppLogger(name: 'AiOperationRunner');

  final AiProviderAccess _access;
  final PromptBuilder _prompts;
  final AiRunRecorder _recorder;
  final AiConsentStore _consents;
  final AiResponseValidator _validator;
  final AiPrivacyGuard _guard;
  final AiCostEstimator _costs;
  final StructuredOutputRepairService _repairs;
  final AppLogger _logger;

  /// Step 1. Checks setup, key, network and model before anything is read.
  Future<AiProviderTarget> open(AiOperationRequest request) {
    if (!AiOperationRegistry.isUserStartable(request.id)) {
      throw const AiFailure(AiErrorCode.unknown, detail: 'internal_operation');
    }
    return _access.open(AiOperationRegistry.of(request.id));
  }

  /// Step 2. Consents the user still has to give for this run.
  Future<Set<AiConsentType>> missingConsents(
    AiOperationRequest request,
    AiProviderTarget target,
  ) async => AiOperationRegistry.of(
    request.id,
  ).consents.difference(await _consents.standing(target));

  Future<void> recordConsents(
    AiOperationRequest request,
    AiProviderTarget target,
    Set<AiConsentType> types,
  ) => _consents.record(
    types: types,
    operation: request.id,
    target: target,
    sourceEntityId: request.sourceEntityId,
    mediaSessionIds: request.mediaSessionIds,
  );

  /// Step 3. Reads local data and builds the prompt. Returns the gap instead
  /// when required data is missing. [granted] are consents for this run.
  Future<(AiPreparedOperation?, AiNeedsInputOutcome?)> prepare(
    AiOperationRequest request,
    AiProviderTarget target, {
    required Set<AiConsentType> granted,
  }) async {
    final spec = AiOperationRegistry.of(request.id);
    final consents = {...await _consents.standing(target), ...granted};
    if (!consents.containsAll(spec.consents)) {
      throw const AiFailure(AiErrorCode.consentRequired);
    }
    final inputs = await request.load();
    if (inputs.missingFields.isNotEmpty) {
      return (null, AiNeedsInputOutcome(missingFields: inputs.missingFields));
    }
    final maxImages = target.capabilities.maxImages;
    if (maxImages != null && inputs.prompt.images.length > maxImages) {
      throw const AiFailure(AiErrorCode.payloadTooLarge);
    }
    final prompt = await _prompts.build(
      spec,
      inputs.prompt,
      maxContextTokens: target.capabilities.maxContextTokens,
    );
    _guard.check(prompt, origin: spec, consents: consents);
    final cost = _costs.estimate(prompt, target);
    return (
      AiPreparedOperation(
        request: request,
        spec: spec,
        target: target,
        inputs: inputs,
        prompt: prompt,
        estimatedCostUsd: cost,
        needsCostConfirmation: _costs.needsConfirmation(cost),
      ),
      null,
    );
  }

  /// Step 4. Sends the prepared prompt once and checks the answer.
  Future<AiOperationOutcome> execute(
    AiPreparedOperation operation, {
    required AiCancellation cancellation,
    void Function(AiRunStage stage)? onStage,
    void Function(String text)? onText,
  }) async {
    final run = await _begin(operation);
    return _track(run, () async {
      final streams =
          !operation.spec.isStructured &&
          onText != null &&
          operation.target.capabilities.streaming;
      onStage?.call(streams ? AiRunStage.streaming : AiRunStage.sending);
      final response = await _call(
        run,
        operation.prompt,
        cancellation,
        onText: streams ? onText : null,
      );
      final isTruncated = response.finishReason == AiFinishReason.truncated;
      if (!operation.spec.isStructured) {
        await _finish(
          run,
          AiSnapshotStatus.succeeded,
          validation: AiSnapshotValidation.notRequired,
        );
        return AiTextOutcome(
          text: response.text.trim(),
          isTruncated: isTruncated,
          snapshotId: run.snapshotId,
        );
      }
      onStage?.call(AiRunStage.validating);
      final result = _validator.validate(
        response.text,
        operation.inputs.validation,
        isTruncated: isTruncated,
      );
      final repairs = _repairs.canRepair(
        operation.spec,
        result,
        attempts: run.repairAttempts,
        isUserRequested: false,
      );
      await _recordValidation(run, result, triggersRepair: repairs);
      if (!repairs) return _conclude(run, result, response.text);
      return _repair(
        run,
        AiRepairTicket(
          invalidJson: response.text,
          errorsJson: result.errorsJson,
          attempts: run.repairAttempts,
        ),
        cancellation,
        onStage,
      );
    });
  }

  /// One more repair, only after the user agreed to pay for another call.
  Future<AiOperationOutcome> repairAgain(
    AiPreparedOperation operation,
    AiInvalidOutcome previous, {
    required AiCancellation cancellation,
    void Function(AiRunStage stage)? onStage,
  }) async {
    final ticket = previous.retry;
    if (ticket == null ||
        ticket.attempts >= StructuredOutputRepairService.maxAttempts) {
      throw const AiFailure(AiErrorCode.repairFailed);
    }
    final run = _Run(operation, previous.snapshotId)
      ..repairAttempts = ticket.attempts;
    return _track(run, () => _repair(run, ticket, cancellation, onStage));
  }

  Future<AiOperationOutcome> _repair(
    _Run run,
    AiRepairTicket ticket,
    AiCancellation cancellation,
    void Function(AiRunStage stage)? onStage,
  ) async {
    onStage?.call(AiRunStage.repairing);
    run.repairAttempts++;
    final AiProviderResponse response;
    try {
      final prompt = await _repairs.buildPrompt(run.operation, ticket);
      // The first call already had every consent this origin needs.
      _guard.check(
        prompt,
        origin: run.operation.spec,
        consents: run.operation.spec.consents,
      );
      response = await _call(run, prompt, cancellation);
    } on AiFailure catch (failure) {
      if (failure.code == AiErrorCode.cancelled) rethrow;
      // Keep the first answer so the user can decide about another try.
      await _finish(
        run,
        AiSnapshotStatus.failed,
        validation: AiSnapshotValidation.failed,
        errorCode: AiErrorCode.repairFailed.code,
      );
      return AiInvalidOutcome(
        issues: const [],
        retry: _nextTicket(run, ticket.invalidJson, ticket.errorsJson),
        snapshotId: run.snapshotId,
      );
    }
    onStage?.call(AiRunStage.validating);
    final result = _validator.validate(
      response.text,
      run.operation.inputs.validation,
      isTruncated: response.finishReason == AiFinishReason.truncated,
    );
    await _recordValidation(run, result, triggersRepair: false);
    return _conclude(run, result, response.text);
  }

  Future<AiOperationOutcome> _conclude(
    _Run run,
    AiValidationResult result,
    String raw,
  ) async {
    final envelope = result.envelope;
    final wasRepaired = run.repairAttempts > 0;
    if (envelope == null) {
      await _finish(
        run,
        AiSnapshotStatus.failed,
        validation: wasRepaired
            ? AiSnapshotValidation.failed
            : AiSnapshotValidation.invalid,
        issueCodes: result.codes,
        errorCode: wasRepaired
            ? AiErrorCode.repairFailed.code
            : AiErrorCode.schemaValidationFailed.code,
      );
      return AiInvalidOutcome(
        issues: result.issues,
        retry: result.isRepairable
            ? _nextTicket(run, raw, result.errorsJson)
            : null,
        snapshotId: run.snapshotId,
      );
    }
    final validation = wasRepaired
        ? AiSnapshotValidation.repaired
        : AiSnapshotValidation.valid;
    switch (envelope.status) {
      case AiResponseStatus.needsInput:
        await _finish(
          run,
          AiSnapshotStatus.needsInput,
          validation: validation,
          issueCodes: result.codes,
        );
        return AiNeedsInputOutcome(
          missingFields: envelope.missingFields,
          message: envelope.userMessage,
          snapshotId: run.snapshotId,
        );
      case AiResponseStatus.blocked:
        await _finish(
          run,
          AiSnapshotStatus.blocked,
          validation: validation,
          issueCodes: result.codes,
        );
        return AiBlockedOutcome(
          message: envelope.userMessage,
          snapshotId: run.snapshotId,
        );
      case AiResponseStatus.success || AiResponseStatus.partialSuccess:
        await _finish(
          run,
          wasRepaired ? AiSnapshotStatus.repaired : AiSnapshotStatus.succeeded,
          validation: validation,
          issueCodes: result.codes,
        );
        return AiReviewOutcome(
          envelope: envelope,
          warnings: result.issues,
          wasRepaired: wasRepaired,
          snapshotId: run.snapshotId,
        );
    }
  }

  AiRepairTicket? _nextTicket(_Run run, String raw, String errors) =>
      run.operation.spec.repairOperation != null &&
          run.repairAttempts < StructuredOutputRepairService.maxAttempts
      ? AiRepairTicket(
          invalidJson: raw,
          errorsJson: errors,
          attempts: run.repairAttempts,
        )
      : null;

  Future<AiProviderResponse> _call(
    _Run run,
    AiPrompt prompt,
    AiCancellation cancellation, {
    void Function(String text)? onText,
  }) async {
    final target = run.operation.target;
    final provider = _access.providerFor(target);
    final request = AiProviderRequest(
      target: target,
      prompt: prompt,
      readKey: () => _access.readKey(target),
    );
    final response = onText == null
        ? await provider.send(request, cancellation)
        : await provider.stream(request, cancellation, onText: onText);
    // An answer that lands after the user cancelled is dropped.
    if (cancellation.isCancelled) throw const AiFailure(AiErrorCode.cancelled);
    run.inputTokens += response.usage.inputTokens ?? 0;
    run.outputTokens += response.usage.outputTokens ?? 0;
    return response;
  }

  Future<_Run> _begin(AiPreparedOperation operation) async {
    String? snapshotId;
    await _quietly(() async {
      snapshotId = await _recorder.start(
        operation,
        operation.inputs.candidateDiagnostics,
      );
    });
    return _Run(operation, snapshotId);
  }

  Future<AiOperationOutcome> _track(
    _Run run,
    Future<AiOperationOutcome> Function() body,
  ) async {
    try {
      return await body();
    } on Object catch (error) {
      final failure = error is AiFailure
          ? error
          : const AiFailure(AiErrorCode.unknown);
      _logger.warn(
        'run failed',
        metadata: {
          'operation_name': run.operation.request.id.key,
          'error_code': failure.code.code,
        },
      );
      await _finish(run, AiSnapshotStatus.failed, errorCode: failure.code.code);
      throw failure;
    }
  }

  Future<void> _finish(
    _Run run,
    AiSnapshotStatus status, {
    AiSnapshotValidation? validation,
    List<String> issueCodes = const [],
    String? errorCode,
  }) async {
    final id = run.snapshotId;
    if (id == null) return;
    await _quietly(
      () => _recorder.finish(
        id,
        AiRunSummary(
          status: status,
          validation: validation,
          issueCodes: issueCodes,
          errorCode: errorCode,
          repairAttempts: run.repairAttempts,
          inputTokens: run.inputTokens,
          outputTokens: run.outputTokens,
          costUsd: _costs.cost(
            run.operation.target,
            inputTokens: run.inputTokens,
            outputTokens: run.outputTokens,
          ),
          latency: run.clock.elapsed,
        ),
      ),
    );
  }

  Future<void> _recordValidation(
    _Run run,
    AiValidationResult result, {
    required bool triggersRepair,
  }) async {
    final id = run.snapshotId;
    if (id == null) return;
    await _quietly(
      () => _recorder.validation(
        snapshotId: id,
        expectedTypes: run.operation.inputs.validation.expectedTypes,
        isPassed: result.isUsable,
        codes: result.codes,
        triggersRepair: triggersRepair,
      ),
    );
  }

  /// The user paid for the answer; a failed local record must not lose it.
  Future<void> _quietly(Future<void> Function() write) async {
    try {
      await write();
    } on Object catch (error) {
      _logger.error('record failed', error: error);
    }
  }
}

class _Run {
  _Run(this.operation, this.snapshotId);

  final AiPreparedOperation operation;
  final String? snapshotId;
  final clock = Stopwatch()..start();
  int repairAttempts = 0;
  int inputTokens = 0;
  int outputTokens = 0;
}
