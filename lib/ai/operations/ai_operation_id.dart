/// Every AI operation the app may start, keyed by the instruction set's
/// category and subtype. Anything else fails closed.
enum AiOperationId {
  init('INIT', 'init'),
  dailyWorkout('DAILY_WORKOUT', 'generate_daily_workout'),
  programmeGeneral('MULTI_WEEK_PROGRAM', 'general'),
  programmeBeginnerChoice('MULTI_WEEK_PROGRAM', 'beginner_choice'),
  programmeBeginnerPathA('MULTI_WEEK_PROGRAM', 'beginner_path_a'),
  programmeBeginnerPathB('MULTI_WEEK_PROGRAM', 'beginner_path_b'),
  swapRecommendation('EXERCISE_SWAP', 'recommendation'),
  swapApplyUpdate('EXERCISE_SWAP', 'apply_update'),
  deloadWeek('DELOAD', 'generate_deload_week'),
  plateauPlan('PLATEAU_SUGGESTION', 'three_week_plateau_plan'),
  chat('AI_TRAINER_CHAT', 'chat'),
  chatSaveWorkout('AI_TRAINER_CHAT', 'chat_save_workout'),
  chatSaveProgramme('AI_TRAINER_CHAT', 'chat_save_programme'),
  importParse('EXTERNAL_PLAN_IMPORT', 'parse'),
  importRepair('EXTERNAL_PLAN_IMPORT', 'repair'),
  importExerciseMatch('EXTERNAL_PLAN_IMPORT', 'exercise_match_assist'),
  importImageParse('EXTERNAL_PLAN_IMPORT', 'image_parse'),
  importImageRepair('EXTERNAL_PLAN_IMPORT', 'image_repair'),
  physiqueAnalyze('PROGRESS_MEDIA_ANALYSIS', 'analyze'),
  physiqueCompare('PROGRESS_MEDIA_ANALYSIS', 'compare'),
  physiqueRepair('PROGRESS_MEDIA_ANALYSIS', 'repair'),
  structuredOutputRepair('INTERNAL', 'structured_output_repair');

  const AiOperationId(this.category, this.subtype);

  final String category;
  final String subtype;

  /// Stable, payload-free name for logs and local records.
  String get key => '$category/$subtype';
}
