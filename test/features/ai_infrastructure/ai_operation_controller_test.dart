import 'package:shared_preferences/shared_preferences.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_operation_runner.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_controller.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_input_service.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/in_memory_ai_records.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ai/support/ai_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final good = FakeAiReply(
    AiFixtureAnswers.encode(AiFixtureAnswers.dailyWorkout()),
  );
  final invented = FakeAiReply(AiFixtureAnswers.inventedExercise());
  late FakeAiProvider provider;
  late InMemoryAiConsentStore consents;
  late ProviderContainer container;
  late List<AiOperationPhase> phases;

  AiOperationController setUpController(
    List<FakeAiReply> replies, {
    Set<AiConsentType> given = const {AiConsentType.byokTerms},
    AiErrorCode? blockedBy,
    AiProviderTarget target = FixtureAiProviderAccess.free,
  }) {
    provider = FakeAiProvider(replies);
    consents = InMemoryAiConsentStore(given: given);
    container = ProviderContainer(
      overrides: [
        AppProviders.aiOperationRunnerProvider.overrideWithValue(
          AiOperationRunner(
            access: FixtureAiProviderAccess(
              provider,
              blockedBy: blockedBy,
              target: target,
            ),
            prompts: AiTestSupport.promptBuilder(),
            recorder: InMemoryAiRunRecorder(),
            consents: consents,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    phases = [];
    container.listen(
      AppProviders.aiOperationControllerProvider,
      (_, next) => phases.add(next.phase),
    );
    return container.read(AppProviders.aiOperationControllerProvider.notifier);
  }

  AiOperationState state() =>
      container.read(AppProviders.aiOperationControllerProvider);

  AiOperationRequest request([
    AiOperationId id = AiOperationId.dailyWorkout,
    List<String> missing = const [],
  ]) => AiOperationRequest(
    id: id,
    load: () async => AiOperationInputs(
      prompt: AiTestSupport.inputsFor(id),
      validation: AiTestSupport.context(id),
      missingFields: missing,
    ),
  );

  test('runs from setup check to review, then saved', () async {
    final controller = setUpController([good]);
    await controller.start(request());
    expect(phases, [
      AiOperationPhase.checkingProvider,
      AiOperationPhase.buildingPrompt,
      AiOperationPhase.sending,
      AiOperationPhase.sending,
      AiOperationPhase.validating,
      AiOperationPhase.reviewReady,
    ]);
    controller.markSaved();
    expect(state().phase, AiOperationPhase.saved);
    expect(state().outcome, isNull);
  });

  test('asks for consent first, then continues', () async {
    final controller = setUpController([good], given: const {});
    await controller.start(request());
    expect(state().phase, AiOperationPhase.awaitingConsent);
    expect(state().missingConsents, {AiConsentType.byokTerms});
    expect(provider.requests, isEmpty);
    await controller.giveConsent();
    expect(state().phase, AiOperationPhase.reviewReady);
    expect(consents.given, {AiConsentType.byokTerms});
  });

  test('declining consent sends nothing', () async {
    final controller = setUpController([good], given: const {});
    await controller.start(request());
    controller.cancel();
    await controller.giveConsent();
    expect(state().phase, AiOperationPhase.cancelled);
    expect(provider.requests, isEmpty);
    expect(consents.given, isEmpty);
  });

  test('waits for a cost confirmation', () async {
    final controller = setUpController(
      [good],
      target: AiProviderTarget(
        provider: AiProviderName.openai,
        model: 'm',
        configId: 'c',
        capabilities: FixtureAiProviderAccess.free.capabilities,
        inputCostPer1k: 1,
        outputCostPer1k: 1,
      ),
    );
    await controller.start(request());
    expect(state().phase, AiOperationPhase.awaitingCostConfirmation);
    expect(state().estimatedCostUsd, greaterThan(0.10));
    expect(provider.requests, isEmpty);
    await controller.confirmCost();
    expect(state().phase, AiOperationPhase.reviewReady);
  });

  test('ignores a second start while one is running', () async {
    final controller = setUpController([good, good]);
    final first = controller.start(request());
    await controller.start(request());
    await first;
    expect(provider.requests, hasLength(1));
  });

  test('cancel wins over a late answer', () async {
    final controller = setUpController([
      FakeAiReply(good.text, delay: const Duration(milliseconds: 50)),
      good,
    ]);
    final run = controller.start(request());
    while (state().phase != AiOperationPhase.sending) {
      await Future<void>.delayed(Duration.zero);
    }
    controller.cancel();
    expect(state().phase, AiOperationPhase.cancelled);
    await run;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(state().phase, AiOperationPhase.cancelled);
    await controller.retry();
    expect(state().phase, AiOperationPhase.reviewReady);
  });

  test('a second repair needs its own cost agreement', () async {
    final controller = setUpController([invented, invented, good]);
    await controller.start(request());
    expect(state().phase, AiOperationPhase.failedRetryable);
    expect(state().canRepairAgain, isTrue);
    controller.requestRepairAgain();
    expect(state().missingConsents, {AiConsentType.repairRetryCost});
    expect(provider.requests, hasLength(2));
    await controller.giveConsent();
    expect(provider.requests, hasLength(3));
    expect(state().phase, AiOperationPhase.reviewReady);
  });

  test('streams chat text into state', () async {
    final controller = setUpController([
      const FakeAiReply('Rest for two full minutes.'),
    ]);
    final texts = <String>[];
    container.listen(
      AppProviders.aiOperationControllerProvider,
      (_, next) => texts.add(next.streamedText),
    );
    await controller.start(request(AiOperationId.chat));
    expect(texts, contains('Rest for two full minutes.'));
    expect(phases, contains(AiOperationPhase.streaming));
  });

  test('local gaps become needs-input without a call', () async {
    final controller = setUpController([good]);
    await controller.start(
      request(AiOperationId.dailyWorkout, ['candidate_exercises']),
    );
    expect(state().phase, AiOperationPhase.needsInput);
    expect(provider.requests, isEmpty);
  });

  for (final (code, phase) in [
    (
      AiErrorCode.providerNotConfigured,
      AiOperationPhase.blockedProviderNotConfigured,
    ),
    (AiErrorCode.apiKeyMissing, AiOperationPhase.blockedProviderNotConfigured),
    (AiErrorCode.capabilityBlocked, AiOperationPhase.blockedCapability),
    (AiErrorCode.offline, AiOperationPhase.failedRetryable),
    (AiErrorCode.apiKeyInvalid, AiOperationPhase.failedNonRetryable),
  ]) {
    test('${code.code} ends in ${phase.name}', () async {
      final controller = setUpController([good], blockedBy: code);
      await controller.start(request());
      expect(state().phase, phase);
      expect(state().error, code);
      expect(provider.requests, isEmpty);
    });
  }

  test('the app wiring builds and fails closed without a provider', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final app = ProviderContainer(
      overrides: [AppProviders.appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(app.dispose);
    final service = app.read(AppProviders.aiOperationInputServiceProvider);
    await app
        .read(AppProviders.aiOperationControllerProvider.notifier)
        .start(
          AiOperationRequest(
            id: AiOperationId.dailyWorkout,
            load: () => service.load(
              AiOperationId.dailyWorkout,
              const AiOperationDraft(),
            ),
          ),
        );
    expect(
      app.read(AppProviders.aiOperationControllerProvider).phase,
      AiOperationPhase.blockedProviderNotConfigured,
    );
    final gaps = await service.load(
      AiOperationId.dailyWorkout,
      const AiOperationDraft(),
    );
    expect(gaps.missingFields, ['profile']);
  });

  test('reset clears the draft', () async {
    final controller = setUpController([good]);
    await controller.start(request());
    controller.reset();
    expect(state().phase, AiOperationPhase.idle);
    expect(state().outcome, isNull);
  });
}
