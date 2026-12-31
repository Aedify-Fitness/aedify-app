import 'dart:convert';

import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/data/onboarding_repository.dart';
import 'package:aedify/features/onboarding/presentation/onboarding_screen.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/features/settings/data/byok_repository.dart';
import 'package:aedify/features/settings/domain/byok_config_view_data.dart';
import 'package:aedify/features/settings/domain/byok_edit_draft.dart';
import 'package:aedify/features/settings/domain/byok_model_option.dart';
import 'package:aedify/features/settings/domain/byok_provider_option.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeOnboardingRepository implements OnboardingRepository {
  bool _completed = false;
  OnboardingDraft? _saved;

  @override
  Future<bool> isOnboardingCompleted() async => _completed;

  @override
  Future<OnboardingDraft?> loadOnboardingDraft() async => _saved;

  @override
  Future<void> saveOnboardingDraft(OnboardingDraft draft) async {
    _saved = draft;
  }

  @override
  Future<void> completeOnboarding(OnboardingDraft draft) async {
    _saved = draft;
    _completed = true;
  }

  @override
  Future<void> clearOnboardingDraft() async {
    _saved = null;
  }
}

class _FakeByokRepository implements ByokRepository {
  _FakeByokRepository({this.validationResult = true});

  bool validationResult;
  final events = <String>[];
  String? validatedKey;
  ByokEditDraft? savedDraft;

  @override
  Future<void> clearActiveConfig() async {}

  @override
  Future<void> deleteConfig(String configId) async {}

  @override
  Future<ByokConfigViewData?> getActiveConfig() async => null;

  @override
  Future<List<ByokConfigViewData>> getConfigs() async => const [];

  @override
  Future<List<ByokProviderOption>> getProviderOptions() async => const [
    ByokProviderOption(
      id: 'openai',
      providerName: AiProviderName.openai,
      displayName: AppStrings.byokProviderNameOpenAi,
      description: AppStrings.byokProviderOpenAiDescription,
      models: [
        ByokModelOption(
          id: 'gpt-6.2-sol',
          displayName: AppStrings.byokModelGpt62Sol,
          inputCostPer1kTokens: 0.0025,
          outputCostPer1kTokens: 0.01,
        ),
        ByokModelOption(
          id: 'gpt-6-luna',
          displayName: AppStrings.byokModelGpt6Luna,
          inputCostPer1kTokens: 0.00015,
          outputCostPer1kTokens: 0.0006,
        ),
      ],
    ),
  ];

  @override
  Future<bool> hasKey(String configId) async => savedDraft != null;

  @override
  Future<void> rotateKey({
    required String configId,
    required AiProviderName providerName,
    required String newApiKey,
  }) async {}

  @override
  Future<String> saveConfig(ByokEditDraft draft) async {
    events.add('save');
    savedDraft = draft;
    return 'onboarding-test-config';
  }

  @override
  Future<void> setActiveConfig(String configId) async {}

  @override
  Future<bool> validateKey({
    required AiProviderName providerName,
    required String apiKey,
  }) async {
    events.add('validate');
    validatedKey = apiKey;
    return validationResult;
  }
}

ExerciseDetailViewData exerciseDetail(int id, String name) {
  return ExerciseDetailViewData(
    id: id,
    name: name,
    difficulty: null,
    primaryMuscles: const [],
    muscleGroups: const <BodymapBucket>{},
    category: null,
    modality: ExerciseModality.strength,
    equipment: null,
    force: null,
    mechanic: null,
    grips: const [],
    steps: const [],
    videos: const [],
    isFavorite: false,
    isSubstitutedOut: false,
  );
}

class _ExerciseSelectorRepository implements ExerciseRepository {
  const _ExerciseSelectorRepository(this.exerciseNames);

  final Map<int, String> exerciseNames;

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    final query = filters.searchQuery.toLowerCase();
    return exerciseNames.entries
        .where((entry) => entry.value.toLowerCase().contains(query))
        .map(
          (entry) => ExerciseListItem(
            id: entry.key,
            name: entry.value,
            difficulty: null,
            muscleGroups: const <BodymapBucket>{},
            modality: ExerciseModality.strength,
            equipment: null,
            isFavorite: false,
            isSubstitutedOut: false,
          ),
        )
        .toList(growable: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createTestApp(
  OnboardingRepository repository, {
  Map<int, String> exerciseNames = const {},
  ByokRepository? byokRepository,
  ExerciseDao? exerciseDao,
}) {
  final route = AppRoutes.home();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: route.path,
        name: route.name,
        builder: (context, state) => const OnboardingScreen(),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      AppProviders.onboardingRepositoryProvider.overrideWithValue(repository),
      if (byokRepository != null)
        AppProviders.byokRepositoryProvider.overrideWithValue(byokRepository),
      if (exerciseDao != null)
        AppProviders.exerciseDaoProvider.overrideWithValue(exerciseDao),
      if (exerciseNames.isNotEmpty)
        AppProviders.exerciseRepositoryProvider.overrideWithValue(
          _ExerciseSelectorRepository(exerciseNames),
        ),
      AppProviders.exerciseDetailControllerProvider.overrideWith((ref, id) {
        final name = exerciseNames[id];
        return Future.value(name == null ? null : exerciseDetail(id, name));
      }),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void useFixedMobileSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpUntilLoaded(
  WidgetTester tester, {
  Map<int, String> exerciseNames = const {},
  ByokRepository? byokRepository,
  ExerciseDao? exerciseDao,
}) async {
  useFixedMobileSurface(tester);
  await tester.pumpWidget(
    createTestApp(
      _FakeOnboardingRepository(),
      exerciseNames: exerciseNames,
      byokRepository: byokRepository,
      exerciseDao: exerciseDao,
    ),
  );
  await tester.pump();
  await tester.pump();
}

class _ExerciseSelectorTestData {
  _ExerciseSelectorTestData._();

  static Future<ExerciseDao> createSeededDao(
    Map<int, String> exerciseNames, {
    Map<int, List<String>> muscleGroups = const {},
  }) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final exerciseDao = ExerciseDao(database);
    final now = DateTime.utc(2026);

    await exerciseDao.insertExercisesBulk(
      exerciseNames.entries
          .map(
            (entry) => ExercisesCompanion.insert(
              id: Value(entry.key),
              source: 'test',
              name: entry.value,
              nameNormalized: entry.value.toLowerCase(),
              primaryMusclesJson: jsonEncode(
                muscleGroups[entry.key] ?? const <String>[],
              ),
              muscleGroupsJson: jsonEncode(
                muscleGroups[entry.key] ?? const <String>[],
              ),
              modality: 'strength',
              gripsJson: '[]',
              stepsJson: '[]',
              createdAt: now,
              updatedAt: now,
            ),
          )
          .toList(growable: false),
    );

    return exerciseDao;
  }

  static Finder inOpenSheet(String name) {
    return find.descendant(
      of: find.byType(AddExerciseBottomSheet),
      matching: find.text(name),
    );
  }
}

Finder byKeyName(String name) => find.byKey(ValueKey<String>(name));

OnboardingState readOnboardingState(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OnboardingScreen)),
  );
  return container.read(AppProviders.onboardingControllerProvider).requireValue;
}

String? textOf(WidgetTester tester, String name) =>
    tester.widget<Text>(byKeyName(name)).data;

Finder headingText(String title) =>
    find.textContaining(title, findRichText: true);

Future<void> tapKey(WidgetTester tester, String name) async {
  final finder = byKeyName(name);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapContinue(WidgetTester tester) =>
    tapKey(tester, 'onboarding_continue');

Future<void> enterInto(WidgetTester tester, String name, String text) async {
  final finder = find.descendant(
    of: byKeyName(name),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pump();
}

/// Welcome → details (with the required name).
Future<void> advanceToGoals(WidgetTester tester) async {
  await tapKey(tester, 'onboarding_get_started');
  await enterInto(tester, 'onboarding_display_name', 'Sam');
  await tapContinue(tester);
}

/// Welcome → details → goals → experience.
Future<void> advanceToExperience(WidgetTester tester) async {
  await advanceToGoals(tester);
  await tapContinue(tester);
}

Future<void> advanceToSchedule(WidgetTester tester) async {
  await advanceToExperience(tester);
  await tapKey(tester, 'onboarding_experience_intermediate');
  await tapContinue(tester);
}

Future<void> advanceToEquipment(WidgetTester tester) async {
  await advanceToSchedule(tester);
  await tapKey(tester, 'onboarding_day_${TrainingDay.monday.name}');
  await tapKey(tester, 'onboarding_day_${TrainingDay.thursday.name}');
  await tapContinue(tester);
}

Future<void> advanceToLimitations(WidgetTester tester) async {
  await advanceToEquipment(tester);
  await tapContinue(tester);
}

Future<void> advanceToMaxLifts(WidgetTester tester) async {
  await advanceToLimitations(tester);
  await tapContinue(tester);
}

Future<void> advanceToAi(WidgetTester tester) async {
  await advanceToMaxLifts(tester);
  await tapContinue(tester);
}

Future<void> advanceToReview(WidgetTester tester) async {
  await advanceToAi(tester);
  await tapContinue(tester);
}

Future<void> pickExercise(
  WidgetTester tester,
  String addKey,
  String exerciseName,
) async {
  await tapKey(tester, addKey);
  await tester.tap(_ExerciseSelectorTestData.inOpenSheet(exerciseName));
  await tester.pump();
  final confirm = find.widgetWithText(
    FilledButton,
    ExerciseFilterStrings.addCount(1),
  );
  await tester.ensureVisible(confirm);
  tester.widget<FilledButton>(confirm).onPressed!();
  await tester.pumpAndSettle();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('OnboardingScreen', () {
    testWidgets('fresh install shows the welcome screen without a top bar', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);

      expect(
        find.textContaining(
          OnboardingStrings.welcomeLineTwo,
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(byKeyName('onboarding_local_first'), findsOneWidget);
      expect(byKeyName('onboarding_intelligence'), findsOneWidget);
      expect(byKeyName('onboarding_get_started'), findsOneWidget);
      expect(byKeyName('onboarding_back'), findsNothing);
      expect(byKeyName('onboarding_step_count'), findsNothing);
    });

    testWidgets('Get started opens step 1 with a nine-segment progress bar', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await tapKey(tester, 'onboarding_get_started');

      expect(readOnboardingState(tester).currentStep, OnboardingStep.details);
      expect(find.text(OnboardingStrings.detailsTitle), findsOneWidget);
      for (var i = 0; i < OnboardingStep.numberedCount; i++) {
        expect(byKeyName('onboarding_progress_segment_$i'), findsOneWidget);
      }
      expect(
        byKeyName(
          'onboarding_progress_segment_${OnboardingStep.numberedCount}',
        ),
        findsNothing,
      );
      expect(
        textOf(tester, 'onboarding_step_count'),
        OnboardingStrings.stepCount(1, OnboardingStep.numberedCount),
      );
    });

    testWidgets('back returns to the previous step and to welcome', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await advanceToExperience(tester);
      expect(
        readOnboardingState(tester).currentStep,
        OnboardingStep.experience,
      );

      await tapKey(tester, 'onboarding_back');
      expect(readOnboardingState(tester).currentStep, OnboardingStep.goals);

      await tapKey(tester, 'onboarding_back');
      await tapKey(tester, 'onboarding_back');
      expect(readOnboardingState(tester).currentStep, OnboardingStep.welcome);
      expect(byKeyName('onboarding_get_started'), findsOneWidget);
    });

    testWidgets('details needs a name and has no skip action', (tester) async {
      await pumpUntilLoaded(tester);
      await tapKey(tester, 'onboarding_get_started');
      expect(byKeyName('onboarding_skip'), findsNothing);

      await tapContinue(tester);
      expect(readOnboardingState(tester).currentStep, OnboardingStep.details);
      expect(find.text(OnboardingStrings.displayNameRequired), findsOneWidget);

      await enterInto(tester, 'onboarding_display_name', '  Sam  ');
      expect(find.text(OnboardingStrings.displayNameRequired), findsNothing);
      await tapContinue(tester);

      expect(readOnboardingState(tester).currentStep, OnboardingStep.goals);
      expect(readOnboardingState(tester).draft.displayName, 'Sam');
    });

    testWidgets('goals can be skipped without losing input', (tester) async {
      await pumpUntilLoaded(tester);
      await advanceToGoals(tester);

      await tapKey(tester, 'onboarding_goal_${GoalTag.flexibility.name}');
      await tapKey(tester, 'onboarding_skip');
      expect(
        readOnboardingState(tester).currentStep,
        OnboardingStep.experience,
      );
      expect(readOnboardingState(tester).draft.goals, {GoalTag.flexibility});
    });

    testWidgets('details captures sex and converts imperial input', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await tapKey(tester, 'onboarding_get_started');

      await tapKey(tester, 'onboarding_sex_female');
      await tapKey(tester, 'onboarding_units_imperial');
      await enterInto(tester, 'onboarding_weight', '220');
      await enterInto(tester, 'onboarding_height', '70');

      final draft = readOnboardingState(tester).draft;
      expect(draft.sex?.name, 'female');
      expect(draft.preferredUnits, PreferredUnit.imperial);
      expect(draft.bodyweightKg, closeTo(99.79, 0.01));
      expect(draft.heightCm, closeTo(177.8, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('goals toggle on and off', (tester) async {
      await pumpUntilLoaded(tester);
      await advanceToGoals(tester);

      await tapKey(tester, 'onboarding_goal_${GoalTag.buildMuscle.name}');
      await tapKey(tester, 'onboarding_goal_${GoalTag.increaseStrength.name}');
      expect(readOnboardingState(tester).draft.goals, {
        GoalTag.buildMuscle,
        GoalTag.increaseStrength,
      });

      await tapKey(tester, 'onboarding_goal_${GoalTag.buildMuscle.name}');
      expect(readOnboardingState(tester).draft.goals, {
        GoalTag.increaseStrength,
      });
    });

    testWidgets('experience is required before continuing', (tester) async {
      await pumpUntilLoaded(tester);
      await advanceToExperience(tester);

      await tapContinue(tester);
      expect(
        readOnboardingState(tester).currentStep,
        OnboardingStep.experience,
      );
      expect(byKeyName('onboarding_message'), findsOneWidget);

      await tapKey(tester, 'onboarding_experience_advanced');
      expect(
        readOnboardingState(tester).draft.experienceLevel,
        ExperienceLevel.advanced,
      );
      await tapContinue(tester);
      expect(readOnboardingState(tester).currentStep, OnboardingStep.schedule);
    });

    testWidgets('schedule needs a day and derives frequency from days', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await advanceToSchedule(tester);

      await tapContinue(tester);
      expect(readOnboardingState(tester).currentStep, OnboardingStep.schedule);
      expect(byKeyName('onboarding_message'), findsOneWidget);

      await tapKey(tester, 'onboarding_day_${TrainingDay.monday.name}');
      await tapKey(tester, 'onboarding_day_${TrainingDay.wednesday.name}');
      await tapKey(tester, 'onboarding_day_${TrainingDay.friday.name}');
      await tapKey(tester, 'onboarding_length_45');

      final draft = readOnboardingState(tester).draft;
      expect(draft.trainingDays, {
        TrainingDay.monday,
        TrainingDay.wednesday,
        TrainingDay.friday,
      });
      expect(draft.trainingDaysPerWeek, 3);
      expect(draft.targetSessionLengthMinutes, 45);
      expect(
        textOf(tester, 'onboarding_day_count'),
        OnboardingStrings.dayCount(3),
      );

      await enterInto(tester, 'onboarding_length_custom', '75');
      expect(readOnboardingState(tester).draft.targetSessionLengthMinutes, 75);

      await tapContinue(tester);
      expect(readOnboardingState(tester).currentStep, OnboardingStep.equipment);
    });

    testWidgets('equipment presets select gear and keep bodyweight', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await advanceToEquipment(tester);

      await tapKey(tester, 'onboarding_setup_minimal');
      var equipment = readOnboardingState(tester).draft.equipmentAccess;
      expect(equipment, contains(EquipmentTag.bands));
      expect(equipment, contains(EquipmentTag.kettlebell));
      expect(equipment, contains(EquipmentTag.bodyweight));
      expect(equipment, isNot(contains(EquipmentTag.barbell)));

      await tapKey(tester, 'onboarding_gear_${EquipmentTag.barbell.name}');
      equipment = readOnboardingState(tester).draft.equipmentAccess;
      expect(equipment, contains(EquipmentTag.barbell));
      expect(equipment, contains(EquipmentTag.bodyweight));

      await tapKey(tester, 'onboarding_setup_fullGym');
      expect(
        readOnboardingState(tester).draft.equipmentAccess.length,
        greaterThan(equipment.length),
      );
      expect(byKeyName('onboarding_equipment_summary'), findsOneWidget);
    });

    testWidgets('continuing with no equipment adds bodyweight', (tester) async {
      await pumpUntilLoaded(tester);
      await advanceToEquipment(tester);
      expect(readOnboardingState(tester).draft.equipmentAccess, isEmpty);

      await tapContinue(tester);
      expect(
        readOnboardingState(tester).currentStep,
        OnboardingStep.limitations,
      );
      expect(readOnboardingState(tester).draft.equipmentAccess, {
        EquipmentTag.bodyweight,
      });
    });

    testWidgets('"None" area is exclusive with the other areas', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await advanceToLimitations(tester);

      // Index 2 is Shoulder, index 0 is None.
      await tapKey(tester, 'onboarding_area_2');
      await tapKey(tester, 'onboarding_area_7');
      expect(readOnboardingState(tester).draft.limitations, [
        AppStrings.onboardingLimitationShoulder,
        AppStrings.onboardingLimitationKnee,
      ]);

      await tapKey(tester, 'onboarding_area_0');
      expect(readOnboardingState(tester).draft.limitations, [
        AppStrings.onboardingLimitationNone,
      ]);

      await tapKey(tester, 'onboarding_area_2');
      expect(readOnboardingState(tester).draft.limitations, [
        AppStrings.onboardingLimitationShoulder,
      ]);
    });

    testWidgets('favourite and avoid pickers exclude each other', (
      tester,
    ) async {
      const exerciseNames = <int, String>{
        1: 'Bench Press',
        2: 'Back Squat',
        3: 'Deadlift',
      };
      final exerciseDao = await _ExerciseSelectorTestData.createSeededDao(
        exerciseNames,
      );
      await pumpUntilLoaded(
        tester,
        exerciseNames: exerciseNames,
        exerciseDao: exerciseDao,
      );
      await advanceToLimitations(tester);

      await pickExercise(tester, 'onboarding_add_favorite', 'Bench Press');
      expect(readOnboardingState(tester).draft.favoriteExerciseIds, [1]);
      expect(
        find.descendant(
          of: byKeyName('onboarding_favorite_exercises'),
          matching: find.text('Bench Press'),
        ),
        findsOneWidget,
      );

      await tapKey(tester, 'onboarding_add_avoid');
      expect(
        _ExerciseSelectorTestData.inOpenSheet('Bench Press'),
        findsNothing,
      );
      expect(
        _ExerciseSelectorTestData.inOpenSheet('Back Squat'),
        findsOneWidget,
      );
      await tester.tap(_ExerciseSelectorTestData.inOpenSheet('Back Squat'));
      await tester.pump();
      final confirm = find.widgetWithText(
        FilledButton,
        ExerciseFilterStrings.addCount(1),
      );
      await tester.ensureVisible(confirm);
      tester.widget<FilledButton>(confirm).onPressed!();
      await tester.pumpAndSettle();

      expect(readOnboardingState(tester).draft.substitutedExerciseIds, [2]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('max lifts accept input and can be skipped', (tester) async {
      await pumpUntilLoaded(tester);
      await advanceToMaxLifts(tester);
      expect(headingText(OnboardingStrings.maxLiftsTitle), findsOneWidget);

      await enterInto(tester, 'onboarding_lift_bench', '100');
      expect(readOnboardingState(tester).draft.bench1RmKg, 100);

      await tapKey(tester, 'onboarding_skip_lifts');
      final state = readOnboardingState(tester);
      expect(state.currentStep, OnboardingStep.ai);
      expect(state.draft.bench1RmKg, isNull);
    });

    testWidgets('AI step skips by default and reveals the key form inline', (
      tester,
    ) async {
      final byokRepository = _FakeByokRepository(validationResult: false);
      await pumpUntilLoaded(tester, byokRepository: byokRepository);
      await advanceToAi(tester);

      expect(headingText(OnboardingStrings.aiTitle), findsOneWidget);
      expect(byKeyName('onboarding_ai_key_form'), findsNothing);

      await tapKey(tester, 'onboarding_add_key');
      await tester.pumpAndSettle();
      expect(byKeyName('onboarding_ai_key_form'), findsOneWidget);

      await enterInto(tester, 'onboarding_byok_api_key_field', 'sk-rejected');
      await tapKey(tester, 'onboarding_byok_secure_connection');
      expect(byokRepository.events, ['validate']);
      expect(byokRepository.savedDraft, isNull);
      expect(
        find.text(AppErrorStrings.byokKeyValidationFailed),
        findsOneWidget,
      );

      byokRepository.validationResult = true;
      await enterInto(tester, 'onboarding_byok_api_key_field', ' sk-valid ');
      await tapKey(tester, 'onboarding_byok_secure_connection');
      expect(byokRepository.events, ['validate', 'validate', 'save']);
      expect(byokRepository.savedDraft?.apiKey, 'sk-valid');
      expect(readOnboardingState(tester).draft.byokSkipped, isFalse);
      expect(byKeyName('onboarding_add_key'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('review lists sections and edit jumps to their step', (
      tester,
    ) async {
      await pumpUntilLoaded(tester);
      await advanceToReview(tester);

      expect(readOnboardingState(tester).currentStep, OnboardingStep.review);
      for (final id in ['personal', 'profile', 'plan', 'constraints', 'ai']) {
        expect(byKeyName('onboarding_review_$id'), findsOneWidget);
      }

      await tapKey(tester, 'onboarding_review_edit_plan');
      expect(readOnboardingState(tester).currentStep, OnboardingStep.schedule);
    });

    testWidgets('finishing setup completes onboarding', (tester) async {
      final repo = _FakeOnboardingRepository();
      useFixedMobileSurface(tester);
      await tester.pumpWidget(createTestApp(repo));
      await tester.pump();
      await tester.pump();

      await advanceToReview(tester);
      await tapKey(tester, 'onboarding_finish');
      await tester.pump();

      expect(await repo.isOnboardingCompleted(), isTrue);
    });

    testWidgets('resume opens at details when experience is missing', (
      tester,
    ) async {
      final repo = _FakeOnboardingRepository();
      useFixedMobileSurface(tester);
      await repo.saveOnboardingDraft(
        const OnboardingDraft(goals: {GoalTag.buildMuscle}),
      );

      await tester.pumpWidget(createTestApp(repo));
      await tester.pump();
      await tester.pump();

      expect(find.text(OnboardingStrings.detailsTitle), findsOneWidget);
    });

    testWidgets('resume opens at schedule when draft has experience', (
      tester,
    ) async {
      final repo = _FakeOnboardingRepository();
      useFixedMobileSurface(tester);
      await repo.saveOnboardingDraft(
        const OnboardingDraft(
          displayName: 'Sam',
          experienceLevel: ExperienceLevel.intermediate,
        ),
      );

      await tester.pumpWidget(createTestApp(repo));
      await tester.pump();
      await tester.pump();

      expect(find.text(OnboardingStrings.scheduleTitle), findsOneWidget);
    });

    testWidgets('large text lays out every step without overflow', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpUntilLoaded(tester);
      expect(tester.takeException(), isNull);

      await advanceToReview(tester);
      expect(readOnboardingState(tester).currentStep, OnboardingStep.review);
      expect(tester.takeException(), isNull);
    });
  });
}
