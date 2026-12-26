import 'package:aedify/shared/constants/app_strings.dart';

/// Copy specific to the workout runner.
abstract final class WorkoutRunnerStrings {
  // v2 runner layout.
  static const minimiseWorkout = 'Minimise workout';
  static const exerciseOptions = 'Exercise options';
  static const setColumn = 'Set';
  static const targetColumn = 'Target';
  static const repsColumn = 'Reps';
  static const durationColumn = 'Sec';
  static const rpeColumn = AppStrings.rpe;
  static const skip = 'Skip';
  static const addFifteenSeconds = 'Add 15 seconds';
  static const addSet = '+ Add set';
  static const addSuperset = '+ Add superset round';
  static const warmupPrefix = 'W';
  static const setCompleted = 'Set completed';
  static const completeSet = 'Complete set';

  static String targetSummary(String target) => 'Target $target';

  /// Screen-reader label for the workout builder's note on an exercise.
  static String workoutNote(String note) => 'Workout note: $note';

  static String exerciseProgress(int current, int total) =>
      'Exercise $current of $total';

  static String setsTarget(int sets, String reps) => '$sets × $reps';

  static String restSummary(String duration) => 'rest $duration';

  static String supersetWith(String letter) => 'superset with $letter';
}
