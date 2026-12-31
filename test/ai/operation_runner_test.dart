import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/runner/ai_cost_estimator.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_operation_runner.dart';
import 'package:aedify/ai/runner/ai_run_recorder.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/in_memory_ai_records.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ai_test_support.dart';

class _BrokenRecorder extends InMemoryAiRunRecorder {
  @override
  Future<String> start(
    AiPreparedOperation operation,
    Map<String, Object> candidateDiagnostics,
  ) => throw StateError('disk full');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final good = FakeAiReply(
    AiFixtureAnswers.encode(AiFixtureAnswers.dailyWorkout()),
  );
  final invented = FakeAiReply(AiFixtureAnswers.inventedExercise());
  late FakeAiProvider provider;
  late InMemoryAiRunRecorder recorder;
  late InMemoryAiConsentStore consents;

  AiOperationRunner runner(
    List<FakeAiReply> replies, {
    AiProviderTarget target = FixtureAiProviderAccess.free,
    InMemoryAiRunRecorder? records,
  }) {
    provider = FakeAiProvider(replies);
    recorder = records ?? InMemoryAiRunRecorder();
    consents = InMemoryAiConsentStore(given: {AiConsentType.byokTerms});
    return AiOperationRunner(
      access: FixtureAiProviderAccess(provider, target: target),
      prompts: AiTestSupport.promptBuilder(),
      recorder: recorder,
      consents: consents,
    );
  }

  AiOperationRequest request(
    AiOperationId id, {
    List<String> missing = const [],
    void Function()? onLoad,
  }) => AiOperationRequest(
    id: id,
    load: () async {
      onLoad?.call();
      return AiOperationInputs(
        prompt: AiTestSupport.inputsFor(id),
        validation: AiTestSupport.context(id),
        missingFields: missing,
      );
    },
  );

  Future<AiPreparedOperation> prepare(
    AiOperationRunner value, [
    AiOperationId id = AiOperationId.dailyWorkout,
  ]) async {
    final start = request(id);
    final (prepared, _) = await value.prepare(
      start,
      await value.open(start),
      granted: const {},
    );
    return prepared!;
  }

  Matcher failsWith(AiErrorCode code) =>
      throwsA(isA<AiFailure>().having((f) => f.code, 'code', code));

  test('a valid answer becomes a review draft, not a saved record', () async {
    final value = runner([good]);
    final stages = <AiRunStage>[];
    final outcome = await value.execute(
      await prepare(value),
      cancellation: AiCancellation(),
      onStage: stages.add,
    );
    expect(outcome, isA<AiReviewOutcome>());
    expect((outcome as AiReviewOutcome).wasRepaired, isFalse);
    expect(stages, [AiRunStage.sending, AiRunStage.validating]);
    expect(recorder.summaries.single.status, AiSnapshotStatus.succeeded);
    expect(recorder.summaries.single.inputTokens, 100);
  });

  test('repairs once and marks the record as repaired', () async {
    final value = runner([const FakeAiReply('{"cut'), good]);
    final outcome = await value.execute(
      await prepare(value),
      cancellation: AiCancellation(),
    );
    expect((outcome as AiReviewOutcome).wasRepaired, isTrue);
    expect(
      provider.requests.last.prompt.operation,
      AiOperationId.structuredOutputRepair,
    );
    expect(recorder.validations.map((v) => v.$3), [true, false]);
    expect(recorder.summaries.single.status, AiSnapshotStatus.repaired);
    expect(recorder.summaries.single.repairAttempts, 1);
    expect(recorder.summaries.single.inputTokens, 200);
  });

  test(
    'never loops: one automatic repair, one by request, then stops',
    () async {
      final value = runner([invented, invented, invented, good]);
      final prepared = await prepare(value);
      final first =
          await value.execute(prepared, cancellation: AiCancellation())
              as AiInvalidOutcome;
      expect(provider.requests, hasLength(2));
      expect(first.retry, isNotNull);
      final second =
          await value.repairAgain(
                prepared,
                first,
                cancellation: AiCancellation(),
              )
              as AiInvalidOutcome;
      expect(provider.requests, hasLength(3));
      expect(second.retry, isNull);
      await expectLater(
        value.repairAgain(prepared, second, cancellation: AiCancellation()),
        failsWith(AiErrorCode.repairFailed),
      );
      expect(provider.requests, hasLength(3));
      expect(recorder.summaries.last.validation, AiSnapshotValidation.failed);
    },
  );

  test(
    'a failed repair call keeps the first answer for one more try',
    () async {
      final value = runner([
        invented,
        const FakeAiReply.error(AiErrorCode.timeout),
        good,
      ]);
      final prepared = await prepare(value);
      final first =
          await value.execute(prepared, cancellation: AiCancellation())
              as AiInvalidOutcome;
      final second = await value.repairAgain(
        prepared,
        first,
        cancellation: AiCancellation(),
      );
      expect(second, isA<AiReviewOutcome>());
    },
  );

  test('an unsupported schema version is not repaired', () async {
    final answer = AiFixtureAnswers.dailyWorkout()..['schema_version'] = 9;
    final value = runner([FakeAiReply(AiFixtureAnswers.encode(answer)), good]);
    final outcome =
        await value.execute(
              await prepare(value),
              cancellation: AiCancellation(),
            )
            as AiInvalidOutcome;
    expect(provider.requests, hasLength(1));
    expect(outcome.retry, isNull);
  });

  test('needs_input and blocked end without a draft', () async {
    for (final (status, type) in [
      ('needs_input', AiNeedsInputOutcome),
      ('blocked', AiBlockedOutcome),
    ]) {
      final value = runner([
        FakeAiReply(
          AiFixtureAnswers.encode(
            AiFixtureAnswers.envelope(status, const {}, status: status),
          ),
        ),
      ]);
      final outcome = await value.execute(
        await prepare(value),
        cancellation: AiCancellation(),
      );
      expect(outcome.runtimeType, type);
    }
  });

  test('chat streams text without schema checks', () async {
    final value = runner([const FakeAiReply('Rest for two minutes, then go.')]);
    final parts = <String>[];
    final outcome =
        await value.execute(
              await prepare(value, AiOperationId.chat),
              cancellation: AiCancellation(),
              onText: parts.add,
            )
            as AiTextOutcome;
    expect(parts.length, greaterThan(1));
    expect(parts.join(), outcome.text);
    expect(recorder.validations, isEmpty);
    expect(
      recorder.summaries.single.validation,
      AiSnapshotValidation.notRequired,
    );
  });

  test('missing consent stops before local data is read', () async {
    final value = runner([good]);
    var loaded = false;
    final start = request(
      AiOperationId.importParse,
      onLoad: () => loaded = true,
    );
    final target = await value.open(start);
    expect(await value.missingConsents(start, target), {
      AiConsentType.externalImport,
    });
    await expectLater(
      value.prepare(start, target, granted: const {}),
      failsWith(AiErrorCode.consentRequired),
    );
    expect(loaded, isFalse);
    // A per-operation consent is recorded but never reused.
    await value.recordConsents(start, target, {AiConsentType.externalImport});
    expect(await value.missingConsents(start, target), {
      AiConsentType.externalImport,
    });
  });

  test('missing local data makes no call', () async {
    final value = runner([good]);
    final start = request(
      AiOperationId.dailyWorkout,
      missing: ['candidate_exercises'],
    );
    final (prepared, gap) = await value.prepare(
      start,
      await value.open(start),
      granted: const {},
    );
    expect(prepared, isNull);
    expect(gap!.missingFields, ['candidate_exercises']);
    expect(provider.requests, isEmpty);
    expect(recorder.started, 0);
  });

  test('repair operations cannot be started directly', () {
    expect(
      () => runner([]).open(request(AiOperationId.structuredOutputRepair)),
      failsWith(AiErrorCode.unknown),
    );
  });

  test('cancel drops the answer and records only a code', () async {
    final value = runner([
      FakeAiReply(good.text, delay: const Duration(seconds: 1)),
    ]);
    final cancellation = AiCancellation();
    final run = value.execute(await prepare(value), cancellation: cancellation);
    final check = expectLater(run, failsWith(AiErrorCode.cancelled));
    await Future<void>.delayed(const Duration(milliseconds: 5));
    cancellation.cancel();
    await check;
    expect(recorder.summaries.single.errorCode, 'cancelled');
  });

  test('a failed local record does not lose a paid answer', () async {
    final value = runner([good], records: _BrokenRecorder());
    expect(
      await value.execute(await prepare(value), cancellation: AiCancellation()),
      isA<AiReviewOutcome>(),
    );
  });

  test('asks first when a call may cost more than ten cents', () async {
    AiProviderTarget priced(double? output) => AiProviderTarget(
      provider: AiProviderName.openai,
      model: 'm',
      configId: 'c',
      capabilities: FixtureAiProviderAccess.free.capabilities,
      inputCostPer1k: output == null ? null : 0,
      outputCostPer1k: output,
    );
    for (final (output, asks) in [(0.001, false), (0.06, true), (null, true)]) {
      final prepared = await prepare(runner([good], target: priced(output)));
      expect(prepared.needsCostConfirmation, asks, reason: '$output');
    }
    expect(
      const AiCostEstimator().cost(
        priced(0.01),
        inputTokens: 1000,
        outputTokens: 2000,
      ),
      closeTo(0.02, 1e-9),
    );
  });

  test('private objects never print their contents', () async {
    final value = runner([good]);
    final prepared = await prepare(value);
    for (final object in [
      prepared.prompt,
      const AiRepairTicket(
        invalidJson: 'SECRET',
        errorsJson: 'SECRET',
        attempts: 1,
      ),
      const AiProviderResponse(text: 'SECRET'),
    ]) {
      expect('$object', isNot(contains('SECRET')));
      expect('$object', isNot(contains(AiTestSupport.profileMarker)));
    }
  });
}
