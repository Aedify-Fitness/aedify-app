/// Allowed structured `response_type` values.
enum AiResponseType {
  dailyWorkout('daily_workout'),
  chatSavedWorkout('chat_saved_workout'),
  multiWeekProgram('multi_week_program'),
  chatSavedProgramme('chat_saved_programme'),
  programUpdate('program_update'),
  deloadWeek('deload_week'),
  plateauPlan('plateau_plan'),
  externalProgramImport('external_program_import'),
  externalWorkoutImport('external_workout_import'),
  externalExerciseMatch('external_exercise_match'),
  physiqueAnalysis('progress_physique_analysis'),
  needsInput('needs_input'),
  blocked('blocked');

  const AiResponseType(this.code);

  final String code;

  static AiResponseType? fromCode(Object? value) {
    for (final type in values) {
      if (type.code == value) return type;
    }
    return null;
  }

  bool get isImport =>
      this == externalProgramImport || this == externalWorkoutImport;
  bool get isProgramme =>
      this == multiWeekProgram || this == chatSavedProgramme;
  bool get isWorkout => this == dailyWorkout || this == chatSavedWorkout;
}

/// Allowed envelope `status` values.
enum AiResponseStatus {
  success('success'),
  partialSuccess('partial_success'),
  needsInput('needs_input'),
  blocked('blocked');

  const AiResponseStatus(this.code);

  final String code;

  static AiResponseStatus? fromCode(Object? value) {
    for (final status in values) {
      if (status.code == value) return status;
    }
    return null;
  }
}
