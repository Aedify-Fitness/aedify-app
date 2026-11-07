/// Temporary source selection approved while Firebase Storage setup is deferred.
abstract final class ExerciseDatasetConfig {
  static const useBundledExercises = bool.fromEnvironment(
    'AEDIFY_USE_BUNDLED_EXERCISES',
    defaultValue: true,
  );
}
