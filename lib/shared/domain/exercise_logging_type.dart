enum ExerciseLoggingType {
  repsWeight,
  repsOnly,
  duration,
  distance,

  /// A timed set with an external load: weighted holds and carries.
  durationWeight;

  String get dbValue => name;

  static ExerciseLoggingType fromDb(String value) {
    return ExerciseLoggingType.values.firstWhere((e) => e.dbValue == value);
  }

  static ExerciseLoggingType fromDbWithDefault(
    String? dbValue, [
    ExerciseLoggingType defaultValue = ExerciseLoggingType.repsWeight,
  ]) {
    if (dbValue == null || dbValue.isEmpty) return defaultValue;
    return ExerciseLoggingType.fromDb(dbValue);
  }
}
