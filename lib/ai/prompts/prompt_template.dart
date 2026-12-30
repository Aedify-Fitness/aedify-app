/// Per-call user-message templates, by their exact instruction-set heading.
enum PromptTemplate {
  init('`INIT`'),
  dailyWorkout('`DAILY_WORKOUT`'),
  programmeGeneral('`MULTI_WEEK_PROGRAM` — general'),
  programmeBeginnerChoice('`MULTI_WEEK_PROGRAM` — beginner choice'),
  programmeBeginnerPathA('`MULTI_WEEK_PROGRAM_BEGINNER_PATH_A`'),
  programmeBeginnerPathB('`MULTI_WEEK_PROGRAM_BEGINNER_PATH_B`'),
  swapRecommendation('`EXERCISE_SWAP_RECOMMENDATION`'),
  swapApplyUpdate('`EXERCISE_SWAP_APPLY_UPDATE`'),
  deload('`DELOAD`'),
  plateau('`PLATEAU_SUGGESTION`'),
  chatSaveWorkout('`AI_TRAINER_CHAT_SAVE_WORKOUT`'),
  chatSaveProgramme('`AI_TRAINER_CHAT_SAVE_PROGRAMME`'),
  importParse('`EXTERNAL_PLAN_IMPORT_PARSE`'),
  importRepair('`EXTERNAL_PLAN_IMPORT_REPAIR`'),
  importExerciseMatch('`EXTERNAL_PLAN_IMPORT_EXERCISE_MATCH_ASSIST`'),
  importImageParse('`EXTERNAL_PLAN_IMPORT_IMAGE_PARSE`'),
  importImageRepair('`EXTERNAL_PLAN_IMPORT_IMAGE_REPAIR`'),
  physiqueAnalyze('`PROGRESS_MEDIA_ANALYSIS_ANALYZE`'),
  physiqueCompare('`PROGRESS_MEDIA_ANALYSIS_COMPARE`'),
  physiqueRepair('`PROGRESS_MEDIA_ANALYSIS_REPAIR`'),
  structuredOutputRepair('`STRUCTURED_OUTPUT_REPAIR`');

  const PromptTemplate(this.heading);

  final String heading;
}
