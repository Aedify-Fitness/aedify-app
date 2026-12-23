import 'dart:convert';

import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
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

  /// For exercises working any of [muscles]: how many there are, and how
  /// many of them also work each other muscle (through their muscle groups
  /// or a custom exercise's secondary muscles).
  Future<MuscleOverlap> muscleOverlap(Set<BodymapBucket> muscles);
}

/// What the exercises for some muscles work besides them.
class MuscleOverlap {
  const MuscleOverlap({required this.total, required this.counts});

  static const empty = MuscleOverlap(total: 0, counts: {});

  /// Exercises working any of the chosen muscles.
  final int total;

  /// For each other muscle, how many of those exercises also work it.
  final Map<BodymapBucket, int> counts;

  /// Muscles that at least [share] of the exercises also work.
  Set<BodymapBucket> common({double share = 0.1}) {
    if (total == 0) return const {};
    final needed = (total * share).ceil().clamp(1, total);
    return {
      for (final MapEntry(:key, :value) in counts.entries)
        if (value >= needed) key,
    };
  }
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
  Future<MuscleOverlap> muscleOverlap(Set<BodymapBucket> muscles) async {
    if (muscles.isEmpty) return MuscleOverlap.empty;
    final rows = await _exerciseDao.searchExercises(
      muscleGroups: [for (final bucket in muscles) bucket.label],
    );
    final counts = <BodymapBucket, int>{};
    for (final row in rows) {
      final worked = {
        ..._buckets(row.muscleGroupsJson),
        ..._buckets(row.secondaryMusclesJson),
      }..removeAll(muscles);
      for (final bucket in worked) {
        counts[bucket] = (counts[bucket] ?? 0) + 1;
      }
    }
    return MuscleOverlap(total: rows.length, counts: counts);
  }

  static Set<BodymapBucket> _buckets(String? json) {
    if (json == null || json.isEmpty) return const {};
    try {
      final labels = jsonDecode(json);
      if (labels is! List) return const {};
      return {
        for (final label in labels)
          for (final bucket in BodymapBucket.values)
            if (bucket.label == label) bucket,
      };
    } on FormatException {
      return const {};
    }
  }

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
