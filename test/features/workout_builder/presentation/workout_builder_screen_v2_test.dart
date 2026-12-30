import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_aggregate.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_screen.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/features/workout_builder/presentation/make_superset_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

class _FakeSavedWorkoutRepository implements SavedWorkoutRepository {
  @override
  Future<SavedWorkoutAggregate?> getSavedWorkout(String id) async => null;

  @override
  Future<List<SavedWorkoutAggregate>> listSavedWorkouts({
    String? status,
  }) async {
    return [];
  }

  @override
  Future<String> saveSavedWorkout(dynamic draft) async => 'saved-id';

  @override
  Future<void> archiveSavedWorkout(String id) async {}

  @override
  Future<void> setSavedWorkoutFavorite(
    String id, {
    required bool isFavorite,
  }) async {}

  @override
  Future<void> restoreSavedWorkout(String id) async {}

  @override
  Future<void> deleteSavedWorkout(String id) async {}
}

class _FakeExerciseRepository implements ExerciseRepository {
  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async {
    return [
      const ExerciseListItem(
        id: 100,
        name: 'Bench Press',
        modality: ExerciseModality.strength,
        equipment: EquipmentTag.barbell,
        difficulty: ExerciseDifficulty.intermediate,
        muscleGroups: {BodymapBucket.chest},
        isFavorite: false,
        isSubstitutedOut: false,
        isCustom: false,
      ),
    ];
  }

  @override
  Future<ExerciseDetailViewData?> getExerciseDetail(int exerciseId) async =>
      null;

  @override
  Future<void> setFavorite({
    required int exerciseId,
    required bool isFavorite,
  }) async {}

  @override
  Future<void> setSubstitutedOut({
    required int exerciseId,
    required bool isSubstitutedOut,
  }) async {}

  @override
  Future<List<ExerciseListItem>> getCustomExercises() async => [];

  @override
  Future<ExerciseDetailViewData?> getCustomExerciseDetail(
    int exerciseId,
  ) async => null;

  @override
  Future<int> createCustomExercise(CustomExerciseSeed seed) async => 0;

  @override
  Future<void> updateCustomExercise({
    required int exerciseId,
    required CustomExerciseSeed seed,
  }) async {}

  @override
  Future<void> deleteCustomExercise(int exerciseId) async {}
}

class _Harness {
  static const key = (
    mode: WorkoutBuilderMode.create,
    savedWorkoutId: null as String?,
  );

  static Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/builder',
      routes: [
        GoRoute(
          path: AppRoutes.home().path,
          name: AppRoutes.home().name,
          builder: (context, state) => const Text('home'),
          routes: [
            GoRoute(
              path: 'builder',
              builder: (context, state) => const WorkoutBuilderScreen.create(),
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.makeSuperset().path,
          name: AppRoutes.makeSuperset().name,
          builder: (context, state) => MakeSupersetScreen(
            builderKey:
                state.extra!
                    as ({WorkoutBuilderMode mode, String? savedWorkoutId}),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.savedWorkoutRepositoryProvider.overrideWith(
            (ref) => _FakeSavedWorkoutRepository(),
          ),
          AppProviders.exerciseRepositoryProvider.overrideWith(
            (ref) => _FakeExerciseRepository(),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(WorkoutBuilderScreen)),
    );
  }

  static Future<List<String>> seed(
    WidgetTester tester,
    ProviderContainer container,
    List<String> names,
  ) async {
    final notifier = container.read(
      AppProviders.workoutBuilderControllerProvider(key).notifier,
    );
    for (var i = 0; i < names.length; i++) {
      await notifier.addExercise(
        ExerciseReference(
          exerciseId: i + 1,
          name: names[i],
          modality: 'strength',
          loggingType: 'repsWeight',
        ),
      );
    }
    await tester.pumpAndSettle();
    return exercises(container).map((e) => e.id).toList();
  }

  static List<WorkoutBuilderExerciseDraft> exercises(
    ProviderContainer container,
  ) => container
      .read(AppProviders.workoutBuilderControllerProvider(key))
      .requireValue
      .draft
      .exercises;
}

void main() {
  testWidgets('header, disabled Save and the newest card open', (tester) async {
    final container = await _Harness.pump(tester);
    expect(find.text(WorkoutBuilderStrings.newWorkout), findsOneWidget);
    expect(find.text(AppStrings.noExercisesInWorkout), findsOneWidget);
    final save = find.byKey(const ValueKey('workout_builder_save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    final ids = await _Harness.seed(tester, container, ['Bench', 'Row']);
    expect(find.byKey(ValueKey('builder_open_${ids[1]}')), findsOneWidget);
    expect(find.byKey(ValueKey('builder_exercise_${ids[0]}')), findsOneWidget);
    expect(find.text('1 set'), findsOneWidget);
    expect(find.text(AppStrings.weight), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('builder_exercise_${ids[0]}')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('builder_open_${ids[0]}')), findsOneWidget);
    expect(find.byKey(ValueKey('builder_open_${ids[1]}')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('workout_builder_name')),
      'Push',
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('set grid edits, + Set and Rest write to the draft', (
    tester,
  ) async {
    final container = await _Harness.pump(tester);
    final ids = await _Harness.seed(tester, container, ['Bench']);
    final setId = _Harness.exercises(container).single.sets.single.id;

    await tester.enterText(find.byKey(ValueKey('builder_reps_$setId')), '6-8');
    await tester.enterText(find.byKey(ValueKey('builder_rpe_$setId')), '8');
    await tester.enterText(find.byKey(ValueKey('builder_weight_$setId')), '60');
    await tester.tap(find.byKey(ValueKey('builder_type_$setId')));
    await tester.pumpAndSettle();
    var set = _Harness.exercises(container).single.sets.single;
    expect((set.prescribedRepsMin, set.prescribedRepsMax), (6, 8));
    expect(set.prescribedRpeMin, 8);
    expect(set.prescribedWeightKg, 60);
    expect(set.setType.name, 'warmup');

    await tester.tap(find.byKey(const ValueKey('builder_add_set')));
    await tester.pumpAndSettle();
    expect(_Harness.exercises(container).single.sets, hasLength(2));

    await tester.tap(find.byKey(const ValueKey('builder_rest')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('builder_rest_option_90')));
    await tester.pumpAndSettle();
    final sets = _Harness.exercises(container).single.sets;
    expect(sets.every((s) => s.restSeconds == 90), isTrue);
    expect(
      find.text('${WorkoutBuilderStrings.restTitle} 1:30'),
      findsOneWidget,
    );
    expect(ids, hasLength(1));
  });

  testWidgets('Make superset links exercises with rounds and rests', (
    tester,
  ) async {
    final container = await _Harness.pump(tester);
    final ids = await _Harness.seed(tester, container, ['A', 'B', 'C', 'D']);

    await tester.ensureVisible(
      find.byKey(const ValueKey('workout_builder_make_superset')),
    );
    await tester.tap(
      find.byKey(const ValueKey('workout_builder_make_superset')),
    );
    await tester.pumpAndSettle();
    expect(find.text(WorkoutBuilderStrings.supersetIntro), findsOneWidget);
    final link = find.byKey(const ValueKey('make_superset_link'));
    expect(tester.widget<FilledButton>(link).onPressed, isNull);

    await tester.tap(find.byKey(ValueKey('make_superset_row_${ids[0]}')));
    await tester.tap(find.byKey(ValueKey('make_superset_row_${ids[1]}')));
    await tester.pumpAndSettle();
    expect(find.text(WorkoutBuilderStrings.link(2, 'A')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('make_superset_rounds_plus')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('make_superset_rounds_value')),
          )
          .data,
      '2',
    );
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(MakeSupersetScreen), findsNothing);
    final exercises = _Harness.exercises(container);
    expect(exercises[0].supersetGroupId, isNotNull);
    expect(exercises[0].sets, hasLength(2));
    expect(exercises[0].sets.every((s) => s.restSeconds == 0), isTrue);
    expect(exercises[1].sets.every((s) => s.restSeconds == 90), isTrue);
    expect(
      find.text(WorkoutBuilderStrings.supersetHeader('A', 2, 90, 2)),
      findsOneWidget,
    );
    expect(find.text('A1'), findsOneWidget);

    // Linked exercises show as locked on the next visit.
    await tester.tap(
      find.byKey(const ValueKey('workout_builder_make_superset')),
    );
    await tester.pumpAndSettle();
    expect(find.text(WorkoutBuilderStrings.alreadyIn('A')), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('make_superset_cancel')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('builder_unlink_A')));
    await tester.pumpAndSettle();
    expect(_Harness.exercises(container)[0].supersetGroupId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Workout settings sheet edits focus and rest between', (
    tester,
  ) async {
    final container = await _Harness.pump(tester);
    await tester.tap(find.byKey(const ValueKey('workout_builder_settings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('builder_settings_focus')),
        matching: find.byType(TextField),
      ),
      'Upper',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('builder_settings_rest')),
        matching: find.byType(TextField),
      ),
      '120',
    );
    await tester.tap(find.byKey(const ValueKey('builder_settings_done')));
    await tester.pumpAndSettle();
    final draft = container
        .read(AppProviders.workoutBuilderControllerProvider(_Harness.key))
        .requireValue
        .draft;
    expect(draft.goalTags, ['Upper']);
    expect(draft.restBetweenExercisesSeconds, 120);
    expect(find.text('Upper · 2:00 rest'), findsOneWidget);
  });

  testWidgets('back with changes asks, and Discard leaves the builder', (
    tester,
  ) async {
    final container = await _Harness.pump(tester);
    await _Harness.seed(tester, container, ['Bench']);
    await tester.tap(find.byKey(const ValueKey('app_page_back')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.unsavedChangesMessage), findsOneWidget);
    await tester.tap(find.text(AppStrings.discardChanges));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutBuilderScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('320 px at 2x text lays out without overflow', (tester) async {
    final container = await _Harness.pump(tester);
    tester.view.physicalSize = const Size(320, 1400);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _Harness.seed(tester, container, ['Barbell Bench Press', 'Row']);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
