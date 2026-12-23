import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_builder/application/load_workout_draft_use_case.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_repository.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_aggregate.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements SavedWorkoutRepository {
  _Repo(this.aggregate);
  final SavedWorkoutAggregate aggregate;

  @override
  Future<SavedWorkoutAggregate?> getSavedWorkout(String id) async =>
      id == aggregate.savedWorkout.id ? aggregate : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SavedWorkoutAggregate _aggregate() {
  final t = DateTime(2025, 1, 1);
  SavedWorkoutExercise exercise(String id, int order, String? group) =>
      SavedWorkoutExercise(
        id: id,
        savedWorkoutId: 'w1',
        exerciseId: order + 1,
        sortOrder: order,
        exerciseRef: 'Lift $order',
        supersetGroupId: group,
        supersetOrder: group == null ? null : order,
        createdAt: t,
      );
  return SavedWorkoutAggregate(
    savedWorkout: SavedWorkout(
      id: 'w1',
      name: 'Push A',
      source: 'manual',
      creationMethod: 'manual',
      status: 'active',
      goalTagsJson: '[]',
      equipmentJson: '[]',
      imported: false,
      isFavorite: false,
      createdAt: t,
      updatedAt: t,
    ),
    exercises: [
      exercise('ex1', 0, null),
      exercise('ex2', 1, 'g1'),
      exercise('ex3', 2, 'g1'),
    ],
    sets: [
      for (final (i, ex) in ['ex1', 'ex1', 'ex2', 'ex3'].indexed)
        SavedWorkoutExerciseSet(
          id: 's$i',
          savedWorkoutExerciseId: ex,
          setIndex: i,
          setType: SetType.working.dbValue,
          prescribedWeightKg: 60,
          isCalibrationEstimate: false,
          createdAt: t,
        ),
    ],
  );
}

void main() {
  const key = (mode: WorkoutBuilderMode.create, savedWorkoutId: null);

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        AppProviders.loadWorkoutDraftUseCaseProvider.overrideWith(
          (ref) => LoadWorkoutDraftUseCase(
            savedWorkoutRepository: _Repo(_aggregate()),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('an empty named start is clean, so leaving asks nothing', () async {
    final c = container();
    final provider = AppProviders.workoutBuilderControllerProvider(key);
    await c.read(provider.future);
    await c.read(provider.notifier).startNew(name: 'Push day');

    final state = c.read(provider).requireValue;
    expect(state.draft.name, 'Push day');
    expect(state.draft.exercises, isEmpty);
    expect(state.isDirty, isFalse);
  });

  test('a copy gets new ids throughout and keeps its supersets', () async {
    final c = container();
    final provider = AppProviders.workoutBuilderControllerProvider(key);
    await c.read(provider.future);
    await c.read(provider.notifier).startNew(name: 'Push B', copyOfId: 'w1');

    final draft = c.read(provider).requireValue.draft;
    expect(draft.id, isNot('w1'));
    expect(draft.name, 'Push B');
    expect(draft.exercises.map((e) => e.exercise.name), [
      'Lift 0',
      'Lift 1',
      'Lift 2',
    ]);
    expect(
      draft.exercises.map((e) => e.id),
      everyElement(isNot(anyOf('ex1', 'ex2', 'ex3'))),
    );
    final sets = [for (final e in draft.exercises) ...e.sets];
    expect(sets, hasLength(4));
    expect(sets.map((s) => s.id).toSet(), hasLength(4));
    expect(sets.map((s) => s.id), everyElement(hasLength(36)));
    final groups = draft.exercises.map((e) => e.supersetGroupId).toList();
    expect(groups[0], isNull);
    expect(groups[1], isNotNull);
    expect(groups[1], groups[2]);
    expect(groups[1], isNot('g1'));
    expect(c.read(provider).requireValue.isDirty, isTrue);
  });
}
