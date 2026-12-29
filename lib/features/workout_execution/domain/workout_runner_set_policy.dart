import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_effort.dart';

/// Validates actual results without treating prescribed targets as results.
abstract final class WorkoutRunnerSetPolicy {
  static ExerciseLoggingType loggingType(
    WorkoutRunnerSetItem set, {
    ExerciseLoggingType? snapshot,
  }) =>
      snapshot ??
      (set.prescribedDurationSeconds != null ||
              set.prescribedDistanceMeters != null ||
              (set.prescribedRepsExact == null &&
                  set.prescribedRepsMin == null &&
                  set.prescribedRepsMax == null &&
                  (set.actualDurationSeconds != null ||
                      set.actualDistanceMeters != null))
          ? (set.prescribedDistanceMeters == null &&
                    (set.prescribedWeightKg != null ||
                        set.actualWeightKg != null)
                ? ExerciseLoggingType.durationWeight
                : ExerciseLoggingType.duration)
          : set.prescribedWeightKg != null || set.actualWeightKg != null
          ? ExerciseLoggingType.repsWeight
          : ExerciseLoggingType.repsOnly);

  static bool hasCompletedLog(
    WorkoutRunnerSetItem set, {
    ExerciseLoggingType? loggingType,
  }) {
    if (!set.completed || set.skipped) return false;
    final reps = set.actualReps != null && set.actualReps! > 0;
    final weight =
        set.actualWeightKg != null &&
        set.actualWeightKg!.isFinite &&
        set.actualWeightKg! >= 0;
    final duration =
        set.actualDurationSeconds != null && set.actualDurationSeconds! > 0;
    final distance =
        set.actualDistanceMeters != null &&
        set.actualDistanceMeters!.isFinite &&
        set.actualDistanceMeters! > 0;
    return switch (loggingType) {
      ExerciseLoggingType.repsWeight => reps && weight,
      ExerciseLoggingType.repsOnly => reps,
      ExerciseLoggingType.duration => duration,
      ExerciseLoggingType.distance => distance,
      ExerciseLoggingType.durationWeight => duration && weight,
      null => reps || duration || distance,
    };
  }

  static bool hasValidActuals(WorkoutRunnerSetItem set) =>
      (set.actualReps == null || set.actualReps! > 0) &&
      (set.actualWeightKg == null ||
          set.actualWeightKg!.isFinite && set.actualWeightKg! >= 0) &&
      (set.actualDurationSeconds == null || set.actualDurationSeconds! > 0) &&
      (set.actualDistanceMeters == null ||
          set.actualDistanceMeters!.isFinite &&
              set.actualDistanceMeters! > 0) &&
      (set.actualRpe == null ||
          set.actualRpe!.isFinite &&
              set.actualRpe! >= 1 &&
              set.actualRpe! <= 10) &&
      (set.actualRir == null || set.actualRir! >= 0 && set.actualRir! <= 5);

  /// Fills empty reps, weight, duration, distance and effort with the
  /// builder's targets. Ranges use their lower end. Values already entered
  /// are kept.
  static WorkoutRunnerSetItem withTargets(WorkoutRunnerSetItem set) {
    final reps =
        set.prescribedRepsExact ??
        set.prescribedRepsMin ??
        set.prescribedRepsMax;
    final rpe =
        set.prescribedRpeMin ??
        set.prescribedRpeMax ??
        SetEffort.rpeFromRir(set.prescribedRir);
    final fillEffort =
        set.actualRpe == null && set.actualRir == null && rpe != null;
    final fillReps = set.actualReps == null && reps != null;
    final fillWeight =
        set.actualWeightKg == null && set.prescribedWeightKg != null;
    final fillDuration =
        set.actualDurationSeconds == null &&
        set.prescribedDurationSeconds != null;
    final fillDistance =
        set.actualDistanceMeters == null &&
        set.prescribedDistanceMeters != null;
    if (!fillEffort &&
        !fillReps &&
        !fillWeight &&
        !fillDuration &&
        !fillDistance) {
      return set;
    }
    return set.copyWith(
      actualReps: fillReps ? reps : null,
      actualWeightKg: fillWeight ? set.prescribedWeightKg : null,
      actualDurationSeconds: fillDuration
          ? set.prescribedDurationSeconds
          : null,
      actualDistanceMeters: fillDistance ? set.prescribedDistanceMeters : null,
      actualRpe: fillEffort ? rpe : null,
      actualRir: fillEffort ? SetEffort.rirFromRpe(rpe) : null,
    );
  }

  static bool canComplete(
    WorkoutRunnerSetItem set, {
    ExerciseLoggingType? loggingType,
    int? currentExerciseId,
  }) {
    if (!hasValidActuals(set)) return false;
    return switch (WorkoutRunnerSetPolicy.loggingType(
      set,
      snapshot: currentExerciseId == null || currentExerciseId == set.exerciseId
          ? loggingType
          : null,
    )) {
      ExerciseLoggingType.repsWeight =>
        set.actualReps != null && set.actualWeightKg != null,
      ExerciseLoggingType.repsOnly => set.actualReps != null,
      ExerciseLoggingType.duration => set.actualDurationSeconds != null,
      ExerciseLoggingType.distance => set.actualDistanceMeters != null,
      ExerciseLoggingType.durationWeight =>
        set.actualDurationSeconds != null && set.actualWeightKg != null,
    };
  }
}
