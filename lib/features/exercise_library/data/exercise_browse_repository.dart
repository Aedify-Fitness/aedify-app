import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:drift/drift.dart';

/// Read-only lookups that help people browse the library: which equipment
/// exercises use, and which exercises they trained recently.
abstract interface class ExerciseBrowseRepository {
  /// Equipment that at least one exercise uses.
  Future<Set<EquipmentTag>> availableEquipment();

  /// Exercises with a completed, not skipped set in a completed workout since
  /// [since],
  /// most recently trained first.
  Future<List<int>> recentExerciseIds({required DateTime since});
}

class DriftExerciseBrowseRepository implements ExerciseBrowseRepository {
  DriftExerciseBrowseRepository(this._database)
    : _exerciseDao = ExerciseDao(_database);

  final AppDatabase _database;
  final ExerciseDao _exerciseDao;

  @override
  Future<Set<EquipmentTag>> availableEquipment() async => {
    for (final value in await _exerciseDao.distinctEquipment())
      if (value.isNotEmpty) EquipmentTag.fromDb(value),
  };

  @override
  Future<List<int>> recentExerciseIds({required DateTime since}) async {
    final logs = _database.setLogs;
    final sessionExercises = _database.workoutSessionExercises;
    final sessions = _database.workoutSessions;
    final lastPerformed = logs.performedAt.max();
    final query =
        _database.selectOnly(logs).join([
            innerJoin(
              sessionExercises,
              sessionExercises.id.equalsExp(logs.workoutSessionExerciseId),
            ),
            innerJoin(
              sessions,
              sessions.id.equalsExp(sessionExercises.workoutSessionId),
            ),
          ])
          ..addColumns([logs.exerciseId, lastPerformed])
          ..where(
            logs.completed.equals(true) &
                logs.skipped.equals(false) &
                sessions.status.equals(WorkoutSessionStatus.completed.dbValue) &
                logs.performedAt.isBiggerOrEqualValue(since),
          )
          ..groupBy([logs.exerciseId])
          ..orderBy([OrderingTerm.desc(lastPerformed)]);
    final rows = await query.get();
    return [for (final row in rows) row.read(logs.exerciseId)!];
  }
}
