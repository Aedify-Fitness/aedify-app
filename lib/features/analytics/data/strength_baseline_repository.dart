import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/analytics/domain/analytics_query_failure.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:aedify/shared/domain/profile_strength_lift.dart';
import 'package:aedify/shared/domain/strength_anchor_source.dart';
import 'package:aedify/shared/domain/strength_anchor_type.dart';
import 'package:drift/drift.dart';

class StrengthBaselineRepository {
  StrengthBaselineRepository(this._db);
  final AppDatabase _db;

  Stream<List<StrengthBaseline>> watch() async* {
    final anchors = _db.strengthAnchors;
    final exercises = _db.exercises;
    try {
      final query =
          _db.select(anchors).join([
            innerJoin(exercises, exercises.id.equalsExp(anchors.exerciseId)),
          ])..where(
            anchors.anchorType.equals(StrengthAnchorType.known1rm.dbValue) &
                anchors.source.equals(
                  StrengthAnchorSource.userEntered.dbValue,
                ) &
                anchors.sourceSetLogId.isNull() &
                exercises.deletedAt.isNull() &
                exercises.isCustom.equals(false),
          );
      await for (final rows in query.watch()) {
        final baselines = <StrengthBaseline>[];
        for (final lift in ProfileStrengthLift.values) {
          for (final row in rows) {
            final anchor = row.readTable(anchors);
            final exercise = row.readTable(exercises);
            final weight = anchor.weightKg;
            final date = anchor.loggedAt;
            if (anchor.id != lift.anchorId ||
                exercise.id != lift.exerciseId ||
                weight == null ||
                !weight.isFinite ||
                weight <= 0 ||
                date == null) {
              continue;
            }
            baselines.add(
              StrengthBaseline(
                exerciseId: exercise.id,
                exerciseName: exercise.name,
                weightKg: weight,
                recordedAt: date,
              ),
            );
          }
        }
        yield List.unmodifiable(baselines);
      }
    } catch (_) {
      throw AnalyticsQueryFailure.unavailable;
    }
  }
}
