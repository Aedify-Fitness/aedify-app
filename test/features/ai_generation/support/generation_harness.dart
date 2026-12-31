import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/ai_generation/application/generated_draft_controller.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/in_memory_ai_records.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/features/profile/domain/profile_edit_draft.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, Object?>;

/// The real app graph with an in-memory database. Only the provider access is
/// replaced, so nothing here can reach a network or a key.
class GenerationHarness {
  GenerationHarness._(this.db, this.provider, this.container);

  static const everyday = {
    EquipmentTag.barbell,
    EquipmentTag.dumbbell,
    EquipmentTag.bodyweight,
  };

  static const library = [
    (101, 'Barbell Bench Press', 'intermediate', 'Chest', 'barbell', 'push'),
    (102, 'Tripod Dumbbell Row', 'beginner', 'Back', 'dumbbell', 'pull'),
    (103, 'Paused Push Up', 'beginner', 'Chest', 'bodyweight', 'push'),
    (104, 'Barbell Squat', 'beginner', 'Quads', 'barbell', 'push'),
    (105, 'Dumbbell Curl', 'beginner', 'Biceps', 'dumbbell', 'pull'),
    (106, 'Dumbbell Kickback', 'beginner', 'Triceps', 'dumbbell', 'push'),
    (107, 'Bodyweight Squat', 'beginner', 'Quads', 'bodyweight', 'push'),
    (108, 'Glute Bridge', 'beginner', 'Glutes', 'bodyweight', 'push'),
    (109, 'Dumbbell Floor Press', 'beginner', 'Chest', 'dumbbell', 'push'),
  ];

  final AppDatabase db;
  final FakeAiProvider provider;
  final ProviderContainer container;

  static Future<GenerationHarness> create({
    List<String> replies = const [],
    List<FakeAiReply>? scripted,
    ExperienceLevel experience = ExperienceLevel.intermediate,
    Set<GoalTag> goals = const {GoalTag.buildMuscle},
    Set<EquipmentTag> equipment = everyday,
    double? bodyweightKg = 80,
    List<String> injuries = const [],
    List<int> substituted = const [],
    String? notes,
    bool hasProfile = true,
    QueryExecutor? executor,
  }) async {
    SharedPreferences.setMockInitialValues({});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = AppDatabase(executor ?? NativeDatabase.memory());
    final provider = FakeAiProvider(
      scripted ?? [for (final reply in replies) FakeAiReply(reply)],
    );
    final container = ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWithValue(db),
        AppProviders.aiProviderAccessProvider.overrideWithValue(
          FixtureAiProviderAccess(provider),
        ),
      ],
    );
    final now = DateTime(2026, 12, 30);
    for (final (id, name, level, muscle, tool, force) in library) {
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: Value(id),
              source: 'musclewiki',
              name: name,
              nameNormalized: name.toLowerCase(),
              difficulty: Value(level),
              primaryMusclesJson: '["$muscle"]',
              muscleGroupsJson: '["$muscle"]',
              modality: 'strength',
              equipment: Value(tool),
              mechanic: const Value('compound'),
              force: Value(force),
              gripsJson: '[]',
              stepsJson: '[]',
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    if (hasProfile) {
      await container
          .read(AppProviders.profileRepositoryProvider)
          .saveProfile(
            ProfileEditDraft(
              displayName: 'Test',
              experienceLevel: experience,
              goals: goals,
              equipmentAccess: equipment,
              trainingDaysPerWeek: 2,
              trainingDays: const [TrainingDay.monday, TrainingDay.thursday],
              targetSessionLengthMinutes: 60,
              bodyweightKg: bodyweightKg,
              injuriesLimitations: injuries,
              substitutedExerciseIds: substituted,
              otherNotes: notes,
            ),
          );
    }
    return GenerationHarness._(db, provider, container);
  }

  static GenerationRequest today({
    Set<GoalTag> goals = const {GoalTag.buildMuscle},
    Set<EquipmentTag> equipment = everyday,
    String note = '',
  }) => GenerationRequest(goals: goals, equipment: equipment, note: note);

  static GenerationRequest programme({
    Set<GoalTag> goals = const {GoalTag.buildMuscle},
    Set<EquipmentTag> equipment = everyday,
    BeginnerPath? path,
    int weeks = 8,
  }) => GenerationRequest(
    scope: GenerationScope.programme,
    goals: goals,
    equipment: equipment,
    weeks: weeks,
    trainingDays: const {TrainingDay.monday, TrainingDay.thursday},
    beginnerPath: path,
  );

  GeneratedDraftController get drafts =>
      container.read(GenerationProviders.draft.notifier);
  GeneratedDraftState get draftState =>
      container.read(GenerationProviders.draft);
  AiOperationState get operation =>
      container.read(AppProviders.aiOperationControllerProvider);
  GeneratedWorkoutDraft get workoutDraft =>
      draftState.draft! as GeneratedWorkoutDraft;
  GeneratedProgrammeDraft get programmeDraft =>
      draftState.draft! as GeneratedProgrammeDraft;

  /// Runs a request the way the sheet does, agreeing to the consent.
  Future<AiOperationOutcome?> run(GenerationRequest request) async {
    final operations = container.read(
      AppProviders.aiOperationControllerProvider.notifier,
    );
    operations.reset();
    await operations.start(drafts.operationFor(request));
    if (operation.phase == AiOperationPhase.awaitingConsent) {
      await operations.giveConsent();
    }
    final outcome = operation.outcome;
    if (outcome is AiReviewOutcome) {
      await drafts.accept(outcome, request, operation.target);
    }
    return outcome;
  }

  /// Number of stored workouts, programs and their children.
  Future<int> storedRows() async {
    var total = 0;
    for (final table in <TableInfo<Table, Object?>>[
      db.savedWorkouts,
      db.savedWorkoutExercises,
      db.programs,
      db.programWeeks,
      db.programWorkouts,
      db.programExercises,
      db.programExerciseSets,
      db.programTemplateExercises,
      db.savedWorkoutExerciseSets,
    ]) {
      total += (await db.select(table).get()).length;
    }
    return total;
  }

  Future<void> dispose() async {
    container.dispose();
    await db.close();
  }
}

/// Builds answers for the fixture list. Synthetic data only.
abstract final class GenerationAnswers {
  static Json set(
    int index, {
    String type = 'working',
    double? kilograms,
    double? percent,
    int low = 8,
    int? high,
    int? rest,
    double? rpe,
  }) => {
    'set_index': index,
    'set_type': type,
    'reps': {'reps_min': low, 'reps_max': high ?? low},
    'weight': percent != null
        ? {'type': 'percent_1rm', 'percent_1rm': percent}
        : kilograms == null
        ? {'type': 'bodyweight_only'}
        : {'type': 'absolute', 'value_kg': kilograms},
    'rest_seconds': ?rest,
    if (rpe != null) 'effort': {'rpe_max': rpe},
  };

  static Json exercise(
    int order,
    int id,
    List<Json> sets, {
    String block = 'main',
    String? role,
    String? group,
    String? loadingModel,
    int? between,
    int? after,
  }) => {
    'order_index': order,
    'block': block,
    'exercise_role': ?role,
    'loading_model': ?loadingModel,
    'execution_group': {
      'mode': group == null ? 'single' : 'superset',
      'group_key': ?group,
      'rest_between_exercises_seconds': ?between,
      'rest_after_group_seconds': ?after,
    },
    'exercise_id': id,
    'exercise_name': GenerationHarness.library
        .firstWhere(
          (item) => item.$1 == id,
          orElse: () => (0, 'X', '', '', '', ''),
        )
        .$2,
    'sets': sets,
  };

  /// Bench press with three warm-ups inside the 20-40-60-80 bands.
  static Json warmedBench({String? role, double? percent}) => exercise(1, 101, [
    set(1, type: 'warmup', kilograms: 20),
    set(2, type: 'warmup', kilograms: 32.5),
    set(3, type: 'warmup', kilograms: 45),
    set(4, kilograms: 60, low: 5, rest: 180),
    set(5, kilograms: 60, low: 5, rest: 180),
    set(6, kilograms: 60, low: 5, rest: 180),
  ], role: role);

  static List<Json> beginnerExercises() => [
    exercise(1, 104, [
      set(1, kilograms: 40, rest: 120),
      set(2, kilograms: 40, rest: 120),
      set(3, kilograms: 40, rest: 120),
    ]),
    exercise(2, 109, [
      set(1, kilograms: 12, rest: 90),
      set(2, kilograms: 12, rest: 90),
    ]),
  ];

  static String workout(
    List<Json> exercises, {
    String? style,
    Json extra = const {},
  }) => AiFixtureAnswers.encode(
    AiFixtureAnswers.envelope('daily_workout', {
      'workout': {
        'name': 'Test session',
        'source': 'ai-generated',
        'goal_tags': ['build_muscle'],
        'session_intent': 'test',
        'training_style': ?style,
        'exercises': exercises,
        ...extra,
      },
    }),
  );

  static String programme(
    List<Json> exercises, {
    String path = 'general',
    int weeks = 8,
    Set<int> deloads = const {4, 8},
    double upper = 2.5,
    double lower = 5,
    String? style,
    Json extra = const {},
  }) => AiFixtureAnswers.encode(
    AiFixtureAnswers.envelope('multi_week_program', {
      'program': {
        'name': 'Test program',
        'source': 'ai-generated',
        'generation_path': path,
        'output_mode': 'template_based',
        'goal_tags': ['build_muscle'],
        'duration_weeks': weeks,
        'days_per_week': 2,
        'training_style': ?style,
        'workout_templates': [
          {'template_key': 'A', 'name': 'Day A', 'exercises': exercises},
        ],
        'weekly_schedule': [
          for (var week = 1; week <= weeks; week++)
            {
              'week_number': week,
              'is_deload': deloads.contains(week),
              'days': [
                {'day_index': 1, 'template_key': 'A'},
                {'day_index': 2, 'template_key': 'A'},
              ],
            },
        ],
        'progression_rules': [
          {
            'rule_key': 'add_load',
            'applies_to': {
              'template_keys': ['A'],
              'set_type': 'working',
            },
            'progression_action': {
              'type': 'linear',
              'upper_body_increment_kg': upper,
              'lower_body_increment_kg': lower,
            },
          },
        ],
        'warmup_policy': {'max_percent_of_working_weight': 80},
        'deload_rules': {
          'included': deloads.isNotEmpty,
          'intensity_reduction_percent': 10,
          'volume_reduction_percent': 40,
          'rpe_cap': 6,
        },
        ...extra,
      },
    }),
  );
}
