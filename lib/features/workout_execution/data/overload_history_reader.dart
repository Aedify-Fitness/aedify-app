import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_execution/domain/overload_hold.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:drift/drift.dart';

/// Reads the working sets of a programme's earlier sessions, newest first.
class OverloadHistoryReader {
  const OverloadHistoryReader(this._db);

  static const _limit = 60;

  final AppDatabase _db;

  Future<List<PastWorkingSet>> read({
    required String programId,
    required int exerciseId,
  }) async {
    final logs = _db.setLogs;
    final members = _db.workoutSessionExercises;
    final sessions = _db.workoutSessions;
    final rows =
        await (_db.select(logs).join([
                innerJoin(
                  members,
                  members.id.equalsExp(logs.workoutSessionExerciseId),
                ),
                innerJoin(
                  sessions,
                  sessions.id.equalsExp(members.workoutSessionId),
                ),
              ])
              ..where(
                sessions.programId.equals(programId) &
                    sessions.status.equals(
                      WorkoutSessionStatus.completed.dbValue,
                    ) &
                    logs.exerciseId.equals(exerciseId) &
                    logs.setType.equals(SetType.working.dbValue) &
                    logs.completed.equals(true) &
                    logs.skipped.equals(false),
              )
              ..orderBy([
                OrderingTerm.desc(sessions.completedAt),
                OrderingTerm.desc(sessions.id),
              ])
              ..limit(_limit))
            .get();
    final history = <PastWorkingSet>[];
    for (final row in rows) {
      final log = row.readTable(logs);
      final target =
          log.prescribedRepsExact ??
          log.prescribedRepsMin ??
          log.prescribedRepsMax;
      final weight = log.prescribedWeightKg ?? log.actualWeightKg;
      if (target == null || weight == null || log.actualReps == null) continue;
      history.add(
        PastWorkingSet(
          sessionId: row.readTable(sessions).id,
          targetReps: target,
          actualReps: log.actualReps!,
          weightKg: weight,
        ),
      );
    }
    return history;
  }
}
