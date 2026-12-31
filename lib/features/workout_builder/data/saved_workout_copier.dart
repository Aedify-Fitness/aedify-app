import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Copies a saved workout row by row under new ids, so nothing in it is lost
/// and editing the copy never touches the original.
class SavedWorkoutCopier {
  SavedWorkoutCopier(this._db, {String Function()? newId})
    : _newId = newId ?? const Uuid().v4;

  final AppDatabase _db;
  final String Function() _newId;

  /// Returns the new workout's id. Throws when [id] no longer exists.
  Future<String> duplicate(
    String id, {
    required String name,
    required DateTime now,
  }) => _db.transaction(() async {
    final source = await (_db.select(
      _db.savedWorkouts,
    )..where((row) => row.id.equals(id) & row.deletedAt.isNull())).getSingle();
    final copyId = _newId();
    await _db
        .into(_db.savedWorkouts)
        .insert(
          source.copyWith(
            id: copyId,
            name: name,
            status: SavedWorkoutStatus.active.dbValue,
            isFavorite: false,
            externalShareId: const Value(null),
            createdAt: now,
            updatedAt: now,
            archivedAt: const Value(null),
          ),
        );
    final groups = <String, String>{};
    final exercises = await (_db.select(
      _db.savedWorkoutExercises,
    )..where((row) => row.savedWorkoutId.equals(id))).get();
    for (final exercise in exercises) {
      final exerciseId = _newId();
      final group = exercise.supersetGroupId;
      await _db
          .into(_db.savedWorkoutExercises)
          .insert(
            exercise.copyWith(
              id: exerciseId,
              savedWorkoutId: copyId,
              supersetGroupId: Value(
                group == null ? null : groups.putIfAbsent(group, _newId),
              ),
              createdAt: now,
            ),
          );
      final sets = await (_db.select(
        _db.savedWorkoutExerciseSets,
      )..where((row) => row.savedWorkoutExerciseId.equals(exercise.id))).get();
      for (final set in sets) {
        await _db
            .into(_db.savedWorkoutExerciseSets)
            .insert(
              set.copyWith(
                id: _newId(),
                savedWorkoutExerciseId: exerciseId,
                createdAt: now,
              ),
            );
      }
    }
    return copyId;
  });
}
