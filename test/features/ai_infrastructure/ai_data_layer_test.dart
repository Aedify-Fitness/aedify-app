import 'package:aedify/ai/reference/reference_file.dart';
import 'dart:convert';

import 'package:aedify/ai/candidate_selection/candidate_exercise_selector.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/providers/ai_cancellation.dart';
import 'package:aedify/ai/providers/ai_provider.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/runner/ai_operation_runner.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/ai_provider_config_dao.dart';
import 'package:aedify/core/db/daos/ai_run_dao.dart';
import 'package:aedify/core/network/network_status.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_input_service.dart';
import 'package:aedify/features/ai_infrastructure/data/byok_ai_provider_access.dart';
import 'package:aedify/features/ai_infrastructure/data/drift_ai_athlete_context_reader.dart';
import 'package:aedify/features/ai_infrastructure/data/drift_ai_consent_store.dart';
import 'package:aedify/features/ai_infrastructure/data/drift_ai_run_recorder.dart';
import 'package:aedify/features/ai_infrastructure/data/library_ai_candidate_source.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/in_memory_ai_records.dart';
import 'package:aedify/features/exercise_library/data/drift_candidate_exercise_query_service.dart';
import 'package:aedify/features/profile/data/profile_repository.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/features/profile/domain/profile_save_impact.dart';
import 'package:aedify/features/profile/domain/profile_view_data.dart';
import 'package:aedify/features/settings/data/byok_repository.dart';
import 'package:aedify/features/settings/data/drift_byok_repository.dart';
import 'package:aedify/features/settings/data/drift_provider_capability_repository.dart';
import 'package:aedify/core/db/daos/ai_model_capability_dao.dart';
import 'package:aedify/features/settings/domain/provider_capability_view_data.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/provider_validation_status.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ai/support/ai_test_support.dart';
import '../../support/privacy/privacy_output_matchers.dart';
import '../../support/privacy/privacy_sentinel_values.dart';
import '../settings/data/fake_dependencies.dart' show FakeSecureStorage;

class _Network extends NetworkStatus {
  bool online = true;

  @override
  Future<bool> check() async => online;
}

class _Profiles implements ProfileRepository {
  ProfileViewData? profile;

  @override
  Future<ProfileViewData?> getProfile() async => profile;

  @override
  Future<void> saveProfile(ProfileEditDraft draft) =>
      throw UnimplementedError();

  @override
  Future<ProfileSaveImpact> evaluateSaveImpact(ProfileEditDraft draft) =>
      throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 30, 12);
  late AppDatabase db;
  late AiRunDao dao;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = AiRunDao(db);
  });
  tearDown(() => db.close());

  Matcher failsWith(AiErrorCode code) =>
      throwsA(isA<AiFailure>().having((f) => f.code, 'code', code));

  group('provider access', () {
    late AiProviderConfigDao configs;
    late FakeSecureStorage storage;
    late _Network network;
    late DriftProviderCapabilityRepository capabilities;
    late ByokAiProviderAccess access;
    final daily = AiOperationRegistry.of(AiOperationId.dailyWorkout);
    final image = AiOperationRegistry.of(AiOperationId.importImageParse);

    setUp(() {
      configs = AiProviderConfigDao(db);
      storage = FakeSecureStorage();
      network = _Network();
      capabilities = DriftProviderCapabilityRepository(
        capabilityDao: AiModelCapabilityDao(db),
      );
      final ByokRepository byok = DriftByokRepository(
        configDao: configs,
        secureStorageService: storage,
        capabilityRepository: capabilities,
      );
      access = ByokAiProviderAccess(
        byok: byok,
        capabilities: capabilities,
        network: network,
        configs: configs,
        secureStorage: storage,
        providers: <AiProviderName, AiProvider>{
          AiProviderName.openai: FakeAiProvider(const []),
        },
      );
    });

    Future<void> saveConfig({
      String provider = 'openai',
      String status = 'valid',
      String model = 'gpt-6.2-sol',
    }) => configs.upsertConfig(
      AiProviderConfigsCompanion(
        id: const Value('config'),
        providerName: Value(provider),
        secureKeyAlias: const Value('alias'),
        selectedModel: Value(model),
        isActive: const Value(true),
        createdAt: Value(now),
        updatedAt: Value(now),
        lastValidationStatus: Value(status),
      ),
    );

    Future<void> saveCapability({bool text = true, bool images = false}) =>
        capabilities.saveCapability(
          ProviderCapabilityViewData(
            providerName: AiProviderName.openai,
            modelName: 'gpt-6.2-sol',
            supportsTextInput: text,
            supportsImageInput: images,
            supportsJsonSchemaMode: false,
            supportsStreaming: true,
            maxContextTokens: null,
            maxOutputTokens: null,
            maxImagesPerRequest: null,
            checkedAt: now,
          ),
        );

    test('stops at the first gap, in order', () async {
      await expectLater(
        access.open(daily),
        failsWith(AiErrorCode.providerNotConfigured),
      );
      await saveConfig();
      await expectLater(
        access.open(daily),
        failsWith(AiErrorCode.apiKeyMissing),
      );
      await storage.saveProviderApiKey('alias', 'key');
      await saveConfig(status: ProviderValidationStatus.invalid.dbValue);
      await expectLater(
        access.open(daily),
        failsWith(AiErrorCode.apiKeyInvalid),
      );
      await saveConfig();
      network.online = false;
      await expectLater(access.open(daily), failsWith(AiErrorCode.offline));
      network.online = true;
      await expectLater(
        access.open(daily),
        failsWith(AiErrorCode.capabilityBlocked),
      );
      await saveCapability();
      final target = await access.open(daily);
      expect(target.model, 'gpt-6.2-sol');
      expect(target.capabilities.jsonMode, isFalse);
      expect(target.inputCostPer1k, 0.002);
      await expectLater(
        access.open(image),
        failsWith(AiErrorCode.capabilityBlocked),
      );
    });

    test(
      'a model the app no longer offers is blocked before any call',
      () async {
        await storage.saveProviderApiKey('alias', 'key');
        await saveConfig(model: 'gpt-4o');
        network.online = false;
        await expectLater(
          access.open(daily),
          failsWith(AiErrorCode.capabilityBlocked),
        );
      },
    );

    test('reads the key only for the provider that owns it', () async {
      await saveConfig();
      await storage.saveProviderApiKey('alias', 'key');
      await saveCapability();
      final target = await access.open(daily);
      expect(await access.readKey(target), 'key');
      await saveConfig(provider: 'google');
      expect(await access.readKey(target), isNull);
      await configs.deleteConfig('config');
      expect(await access.readKey(target), isNull);
    });
  });

  group('consent store', () {
    const target = FixtureAiProviderAccess.free;

    test('reuses the standing consent per provider only', () async {
      final store = DriftAiConsentStore(dao, now: () => now);
      await store.record(
        types: {AiConsentType.byokTerms, AiConsentType.progressMedia},
        operation: AiOperationId.physiqueAnalyze,
        target: target,
        mediaSessionIds: ['s1'],
      );
      expect(await store.standing(target), {AiConsentType.byokTerms});
      expect(
        await store.standing(
          AiProviderTarget(
            provider: AiProviderName.google,
            model: 'm',
            configId: 'c',
            capabilities: target.capabilities,
          ),
        ),
        isEmpty,
      );
      final rows = await dao.getConsents();
      expect(rows, hasLength(2));
      expect(rows.first.summaryText, isNotEmpty);
      await db.customStatement(
        'UPDATE ai_consent_records SET revoked_or_expired_at = 1',
      );
      expect(await store.standing(target), isEmpty);
    });
  });

  test('local records hold codes and counts, never private content', () async {
    const secrets = [
      PrivacySentinelValues.fakeApiKey,
      PrivacySentinelValues.fakeInjuryNote,
      PrivacySentinelValues.fakeSourceExcerpt,
      AiTestSupport.profileMarker,
      AiTestSupport.logMarker,
      'Barbell Bench Press',
    ];
    final invalid = AiFixtureAnswers.dailyWorkout()
      ..['user_message'] = PrivacySentinelValues.fakeSourceExcerpt
      ..['status'] = PrivacySentinelValues.fakeInjuryNote;
    final runner = AiOperationRunner(
      access: FixtureAiProviderAccess(
        FakeAiProvider([
          FakeAiReply(jsonEncode(invalid)),
          FakeAiReply(jsonEncode(invalid)),
        ]),
      ),
      prompts: AiTestSupport.promptBuilder(),
      recorder: DriftAiRunRecorder(dao, now: () => now),
      consents: DriftAiConsentStore(dao, now: () => now),
    );
    final request = AiOperationRequest(
      id: AiOperationId.dailyWorkout,
      load: () async => AiOperationInputs(
        prompt: AiTestSupport.inputsFor(AiOperationId.dailyWorkout),
        validation: AiTestSupport.context(AiOperationId.dailyWorkout),
        candidateDiagnostics: const {'eligible_count': 3},
      ),
    );
    final target = await runner.open(request);
    await runner.recordConsents(request, target, {AiConsentType.byokTerms});
    final (prepared, _) = await runner.prepare(
      request,
      target,
      granted: const {},
    );
    await runner.execute(prepared!, cancellation: AiCancellation());

    final snapshot = (await dao.getSnapshots()).single;
    expect(snapshot.status, 'failed');
    expect(snapshot.validationStatus, 'failed');
    expect(snapshot.repairAttemptCount, 1);
    expect(snapshot.validationErrorsJson, contains('invalid_status'));
    expect(snapshot.candidateCount, 3);
    final events = await dao.getValidationEvents(snapshot.id);
    expect(events.map((event) => event.repairTriggered), [true, false]);
    for (final table in [
      'ai_generation_snapshots',
      'structured_output_validation_events',
      'ai_consent_records',
    ]) {
      final rows = await db.customSelect('SELECT * FROM $table').get();
      expect(rows, isNotEmpty);
      PrivacyOutputMatchers.expectNoLeakInString(
        rows.map((row) => row.data).join('\n'),
        secrets,
      );
    }
    for (final table in ['programs', 'saved_workouts', 'chat_messages']) {
      expect(await db.customSelect('SELECT * FROM $table').get(), isEmpty);
    }
  });

  group('inputs', () {
    late _Profiles profiles;
    late AiOperationInputService service;

    ProfileViewData profile({
      ExperienceLevel experience = ExperienceLevel.intermediate,
      Set<GoalTag> goals = const {GoalTag.increaseStrength},
      double? bodyweight = 80,
      List<int> substituted = const [],
      PreferredUnit unit = PreferredUnit.metric,
    }) => ProfileViewData(
      displayName: 'Test',
      experienceLevel: experience,
      goals: goals,
      equipmentAccess: const {EquipmentTag.barbell},
      trainingDaysPerWeek: 3,
      targetSessionLengthMinutes: 60,
      preferredUnits: unit,
      heightCm: 180,
      bodyweightKg: bodyweight,
      favoriteExerciseIds: const [1],
      substitutedExerciseIds: substituted,
      injuriesLimitations: const ['Sore knee'],
      otherNotes: null,
      sex: null,
      dateOfBirth: null,
      bench1RmKg: null,
      squat1RmKg: null,
      deadlift1RmKg: null,
    );

    Future<void> addExercise(
      int id,
      String name, {
      String equipment = 'barbell',
      String difficulty = 'intermediate',
    }) => db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: Value(id),
            source: 'musclewiki',
            name: name,
            nameNormalized: name.toLowerCase(),
            difficulty: Value(difficulty),
            primaryMusclesJson: '["Chest"]',
            muscleGroupsJson: '["Chest"]',
            modality: 'strength',
            equipment: Value(equipment),
            userNotes: const Value(PrivacySentinelValues.fakeProfileNote),
            gripsJson: '[]',
            stepsJson: '[]',
            createdAt: now,
            updatedAt: now,
          ),
        );

    Future<void> addSession(String id, DateTime at, double weight) async {
      await db
          .into(db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: id,
              source: 'custom',
              name: 'Push day',
              startedAt: at,
              completedAt: Value(at),
              durationSeconds: const Value(3000),
              status: 'completed',
              notes: const Value(PrivacySentinelValues.fakeProfileNote),
              energyLevel: const Value(4),
              createdAt: at,
              updatedAt: at,
            ),
          );
      await db
          .into(db.workoutSessionExercises)
          .insert(
            WorkoutSessionExercisesCompanion.insert(
              id: 'e-$id',
              workoutSessionId: id,
              exerciseId: 1,
              exerciseNameSnapshot: 'Bench',
              sortOrder: 0,
            ),
          );
      for (final (index, type, load) in [
        (0, 'warmup', 200.0),
        (1, 'working', weight),
        (2, 'working', weight),
      ]) {
        await db
            .into(db.setLogs)
            .insert(
              SetLogsCompanion.insert(
                id: 's-$id-$index',
                workoutSessionExerciseId: 'e-$id',
                exerciseId: 1,
                performedAt: at,
                setIndex: index,
                setType: Value(type),
                actualReps: const Value(8),
                actualWeightKg: Value(load),
                completed: const Value(true),
                notes: const Value(PrivacySentinelValues.fakeProfileNote),
                createdAt: at,
                updatedAt: at,
              ),
            );
      }
    }

    setUp(() {
      profiles = _Profiles()..profile = profile();
      final source = LibraryAiCandidateSource(
        DriftCandidateExerciseQueryService(database: db),
      );
      service = AiOperationInputService(
        athlete: DriftAiAthleteContextReader(
          profiles: profiles,
          database: db,
          now: () => now,
        ),
        candidates: CandidateExerciseSelector(source: source),
        source: source,
        excludedReferences: () async => {ReferenceFile.glossary},
      );
    });

    test('passes on the reference files switched off in Settings', () async {
      await addExercise(1, 'Bench');
      final inputs = await service.load(
        AiOperationId.dailyWorkout,
        const AiOperationDraft(),
      );
      expect(inputs.prompt.excludedReferences, {ReferenceFile.glossary});
    });

    test('formats the recent log without free-form notes', () async {
      await addExercise(1, 'Bench');
      await addSession('new', now.subtract(const Duration(days: 2)), 62.5);
      await addSession('mid', now.subtract(const Duration(days: 9)), 60);
      await addSession('old', now.subtract(const Duration(days: 60)), 90);
      final inputs = await service.load(
        AiOperationId.dailyWorkout,
        const AiOperationDraft(),
      );
      final values = inputs.prompt.values;
      expect(
        values['lift_log.recent_slice'],
        contains('Bench | 2 × 8 | 62.5 kg | - | - | working'),
      );
      expect(values['lift_log.recent_slice'], contains('energy 4/5'));
      expect(values['lift_log.recent_slice'], isNot(contains('90 kg')));
      expect(
        values['working_weights.formatted_table'],
        allOf(contains('62.5 kg'), isNot(contains('200'))),
      );
      expect(values['profile.favorites'], 'Bench');
      final prompt = await AiTestSupport.promptBuilder().build(
        AiOperationRegistry.of(AiOperationId.dailyWorkout),
        inputs.prompt,
      );
      expect(
        AiTestSupport.allText(prompt),
        isNot(contains(PrivacySentinelValues.fakeProfileNote)),
      );
    });

    test('uses the units the athlete chose', () async {
      profiles.profile = profile(unit: PreferredUnit.imperial);
      final inputs = await service.load(
        AiOperationId.chat,
        const AiOperationDraft(userMessage: 'Hi'),
      );
      expect(inputs.prompt.values['profile.bodyweight'], '176.37 lbs');
    });

    test('candidates respect equipment, level and substitutions', () async {
      await addExercise(1, 'Bench');
      await addExercise(2, 'Cable press', equipment: 'cables');
      await addExercise(3, 'Push up', equipment: 'bodyweight');
      await addExercise(4, 'Hard press', difficulty: 'advanced');
      await addExercise(5, 'Avoided press');
      await addExercise(6, 'Barbell Squat');
      profiles.profile = profile(substituted: [5]);
      final inputs = await service.load(
        AiOperationId.dailyWorkout,
        const AiOperationDraft(),
      );
      expect({for (final item in inputs.prompt.candidates) item.id}, {1, 3});
      expect(inputs.candidateDiagnostics['injury_excluded_count'], 1);
      expect(inputs.missingFields, isEmpty);
    });

    test('reports gaps instead of guessing', () async {
      Future<List<String>> missing() async => (await service.load(
        AiOperationId.programmeGeneral,
        const AiOperationDraft(
          values: {'request.weeks_total': '8', 'request.days_per_week': '3'},
        ),
      )).missingFields;
      expect(await missing(), ['candidate_exercises']);
      await addExercise(1, 'Bench');
      expect(await missing(), isEmpty);
      profiles.profile = profile(bodyweight: null);
      expect(await missing(), ['strength_basis']);
      await addSession('new', now.subtract(const Duration(days: 2)), 60);
      expect(await missing(), isEmpty);
      profiles.profile = null;
      expect(await missing(), ['profile']);
    });

    test('novices count as beginners', () async {
      await addExercise(1, 'Bench', difficulty: 'beginner');
      profiles.profile = profile(experience: ExperienceLevel.novice);
      final inputs = await service.load(
        AiOperationId.dailyWorkout,
        const AiOperationDraft(),
      );
      expect(inputs.prompt.isBeginner, isTrue);
      expect(inputs.validation.isBeginner, isTrue);
    });

    test('imports and photo analysis never carry the profile', () async {
      for (final id in [
        AiOperationId.importParse,
        AiOperationId.physiqueAnalyze,
      ]) {
        final inputs = await service.load(
          id,
          const AiOperationDraft(values: {'import.file_type': 'csv'}),
        );
        expect(inputs.prompt.values.keys, ['import.file_type']);
        expect(inputs.prompt.goals, isEmpty);
      }
    });
  });
}
