import 'package:aedify/features/lift_log/domain/workout_history_detail_view_data.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';

/// Totals for a completed session's detail page.
class WorkoutHistoryDetailSummary {
  const WorkoutHistoryDetailSummary({
    required this.loggedSets,
    required this.totalSets,
    required this.volumeKg,
  });

  /// Counts every set; volume is kg × reps of logged, weighted working sets
  /// (warm-ups excluded), or null when there are none.
  factory WorkoutHistoryDetailSummary.of(WorkoutHistoryDetailViewData detail) {
    var logged = 0;
    var total = 0;
    double? volume;
    for (final exercise in detail.exercises) {
      for (final set in exercise.sets) {
        total++;
        if (!set.hasCompletedLog) continue;
        logged++;
        final weight = set.actualWeightKg;
        final reps = set.actualReps;
        if (set.setType == SetType.warmup ||
            set.resolvedLoggingType != ExerciseLoggingType.repsWeight ||
            weight == null ||
            reps == null ||
            weight <= 0 ||
            reps <= 0) {
          continue;
        }
        volume = (volume ?? 0) + weight * reps;
      }
    }
    return WorkoutHistoryDetailSummary(
      loggedSets: logged,
      totalSets: total,
      volumeKg: volume,
    );
  }

  final int loggedSets;
  final int totalSets;
  final double? volumeKg;
}
