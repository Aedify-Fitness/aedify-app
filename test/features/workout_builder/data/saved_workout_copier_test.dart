import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_builder/data/saved_workout_copier.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a copy keeps every set under new ids and leaves the original',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final at = DateTime.utc(2026, 12, 1);
      final later = DateTime.utc(2026, 12, 31);
      await db
          .into(db.savedWorkouts)
          .insert(
            SavedWorkoutsCompanion.insert(
              id: 'push',
              name: 'Push',
              source: 'manual',
              creationMethod: 'manual',
              status: const Value('archived'),
              goalTagsJson: const Value('[]'),
              equipmentJson: const Value('[]'),
              isFavorite: const Value(true),
              archivedAt: Value(at),
              createdAt: at,
              updatedAt: at,
            ),
          );
      for (final id in ['a', 'b']) {
        await db
            .into(db.savedWorkoutExercises)
            .insert(
              SavedWorkoutExercisesCompanion.insert(
                id: id,
                savedWorkoutId: 'push',
                exerciseId: 1,
                sortOrder: id == 'a' ? 0 : 1,
                supersetGroupId: const Value('group'),
                createdAt: at,
              ),
            );
        await db
            .into(db.savedWorkoutExerciseSets)
            .insert(
              SavedWorkoutExerciseSetsCompanion.insert(
                id: 'set-$id',
                savedWorkoutExerciseId: id,
                setIndex: 0,
                setType: 'working',
                prescribedWeightKg: const Value(80),
                loadSelectionNote: const Value('Pause'),
                createdAt: at,
              ),
            );
      }
      final originals = await db.select(db.savedWorkoutExerciseSets).get();

      final id = await SavedWorkoutCopier(
        db,
      ).duplicate('push', name: 'Push (copy)', now: later);

      final workouts = await db.select(db.savedWorkouts).get();
      final copy = workouts.singleWhere((row) => row.id == id);
      expect(copy.name, 'Push (copy)');
      expect((copy.status, copy.isFavorite), ('active', false));
      expect(copy.archivedAt, isNull);
      final exercises = await db.select(db.savedWorkoutExercises).get();
      final copied = exercises
          .where((row) => row.savedWorkoutId == id)
          .toList();
      expect(copied, hasLength(2));
      expect(copied.map((row) => row.supersetGroupId).toSet(), hasLength(1));
      expect(copied.first.supersetGroupId, isNot('group'));
      final sets = await db.select(db.savedWorkoutExerciseSets).get();
      expect(sets, hasLength(4));
      expect(sets.where((row) => originals.contains(row)), hasLength(2));
      expect(sets.map((row) => row.loadSelectionNote).toSet(), {'Pause'});

      await expectLater(
        SavedWorkoutCopier(db).duplicate('gone', name: 'x', now: later),
        throwsStateError,
      );
    },
  );
}
