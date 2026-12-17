import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';

/// Totals shown on the session-complete screens, derived from a finished
/// session. Volume is canonical kg × reps of completed sets.
class SessionCompleteSummary {
  const SessionCompleteSummary._({
    required this.durationSeconds,
    required this.volumeKg,
    required this.completedSets,
    required this.totalSets,
    required this.completedExercises,
    required this.totalExercises,
    required this.completionPercent,
  });

  factory SessionCompleteSummary.from(
    WorkoutRunnerSessionViewData session, {
    DateTime? now,
  }) {
    final completedAt = session.completedAt ?? now ?? DateTime.now();
    var volume = 0.0;
    var plannedVolume = 0.0;
    var allPrescribed = true;
    var completedSets = 0;
    var totalSets = 0;
    for (final exercise in session.exercises) {
      volume += exerciseVolumeKg(exercise);
      for (final set in exercise.sets) {
        totalSets++;
        if (set.completed) completedSets++;
        final reps =
            set.prescribedRepsExact ??
            set.prescribedRepsMin ??
            set.prescribedRepsMax;
        if (set.prescribedWeightKg == null || reps == null) {
          allPrescribed = false;
        } else {
          plannedVolume += set.prescribedWeightKg! * reps;
        }
      }
    }
    final percent = allPrescribed && plannedVolume > 0
        ? (volume / plannedVolume * 100).round()
        : totalSets > 0
        ? (completedSets / totalSets * 100).round()
        : 0;
    return SessionCompleteSummary._(
      durationSeconds:
          session.durationSeconds ??
          completedAt.difference(session.startedAt).inSeconds,
      volumeKg: volume,
      completedSets: completedSets,
      totalSets: totalSets,
      completedExercises: session.exercises
          .where((exercise) => exercise.isCompleted)
          .length,
      totalExercises: session.exercises.length,
      completionPercent: percent.clamp(0, 100),
    );
  }

  final int durationSeconds;
  final double volumeKg;
  final int completedSets;
  final int totalSets;
  final int completedExercises;
  final int totalExercises;

  /// Planned-volume completion when every set has a weight and rep target,
  /// otherwise completed-set share; 0–100.
  final int completionPercent;

  static double exerciseVolumeKg(WorkoutRunnerExerciseItem exercise) {
    var volume = 0.0;
    for (final set in exercise.sets) {
      if (set.completed &&
          set.actualWeightKg != null &&
          set.actualReps != null) {
        volume += set.actualWeightKg! * set.actualReps!;
      }
    }
    return volume;
  }
}
