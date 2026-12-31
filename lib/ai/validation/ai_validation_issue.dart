/// Reasons an AI answer fails or needs attention. Codes are stored.
enum AiIssueCode {
  invalidJson('invalid_json'),
  markdownWrapped('markdown_wrapped', isWarning: true),
  outputTruncated('output_truncated'),
  missingSchemaVersion('missing_schema_version'),
  unsupportedSchemaVersion('unsupported_schema_version', isRepairable: false),
  unexpectedResponseType('unexpected_response_type'),
  invalidStatus('invalid_status'),
  unexpectedTopLevelField('unexpected_top_level_field'),
  schemaMismatch('schema_mismatch'),
  missingSetType('missing_set_type'),
  unlistedFieldRemoved('unlisted_field_removed', isWarning: true),
  localIdNotAllowed('local_id_not_allowed'),
  promptOrReasoningLeak('prompt_or_reasoning_leak'),
  unknownExerciseId('unknown_exercise_id'),
  exerciseNotInCandidateList('exercise_not_in_candidate_list'),
  exerciseNameCorrected('exercise_name_corrected', isWarning: true),
  invalidSetOrder('invalid_set_order'),
  missingRepTarget('missing_rep_target'),
  invalidRange('invalid_range'),
  invalidWeight('invalid_weight'),
  missingWorkingSet('missing_working_set'),
  missingWarmup('missing_warmup'),
  warmupAfterWorkingSet('warmup_after_working_set'),
  warmupNotIncreasing('warmup_not_increasing'),
  warmupOutsideBand('warmup_outside_band'),
  warmupExceedsLimit('warmup_exceeds_80_percent_working_weight'),
  warmupUnitMismatch('warmup_unit_mismatch'),
  tooManyWarmups('too_many_warmup_sets', isWarning: true),
  beginnerSuperset('beginner_superset_not_allowed'),
  malformedSuperset('malformed_superset'),
  primaryLiftInSuperset('primary_lift_in_superset', isWarning: true),
  beginnerMetadataRemoved('beginner_metadata_removed', isWarning: true),
  powerbuildingReferenceNotAllowed('powerbuilding_reference_not_allowed'),
  programmeTooShort('programme_below_minimum_duration'),
  programmeTooLong('programme_above_maximum_duration'),
  programmeMissingDeload('programme_missing_deload'),
  programmeDeloadSpacing('programme_deload_spacing', isWarning: true),
  programmeFatigueUnmanaged('programme_fatigue_unmanaged'),
  progressionTooSteep('progression_increment_too_large'),
  maxTestUnrequested('max_test_unrequested', isWarning: true),
  programmeMissingCardio('programme_missing_cardio', isWarning: true),
  programmeLowFrequency('programme_low_muscle_frequency', isWarning: true),
  beginnerRoutineChanged('beginner_routine_changed', isWarning: true),
  restBelowMinimum('rest_below_minimum', isWarning: true),
  programmeRequestMismatch('programme_request_mismatch'),
  programmeUnexpandable('programme_schedule_unexpandable'),
  importExerciseUnresolved('import_unresolved_exercise_match', isWarning: true),
  importUnitsAmbiguous('import_units_ambiguous'),
  importSourceIncomplete('import_source_incomplete', isWarning: true),
  sourceTextPersisted('source_text_in_persisted_field'),
  imageUnreadableNotReported('image_unreadable_content_not_reported'),
  matchNeedsConfirmation('match_needs_confirmation', isWarning: true),
  updateScopeMismatch('update_scope_mismatch'),
  unknownOccurrenceRef('unknown_occurrence_ref'),
  deloadNotReduced('deload_not_reduced'),
  deloadExerciseChanged('deload_exercise_changed'),
  plateauTargetMissing('plateau_target_missing'),
  bodyFatExactValue('body_fat_exact_value_not_allowed'),
  medicalClaim('medical_claim_not_allowed', isRepairable: false),
  unsafePhysiqueLanguage('unsafe_physique_language_not_allowed'),
  missingDisclaimer('missing_disclaimer');

  const AiIssueCode(
    this.code, {
    this.isWarning = false,
    this.isRepairable = true,
  });

  final String code;
  final bool isWarning;
  final bool isRepairable;
}

/// One problem, described without quoting the answer.
class AiValidationIssue {
  const AiValidationIssue(this.code, {this.path = r'$', this.expected});

  final AiIssueCode code;

  /// Schema path such as `$.data.workout.exercises[0]`.
  final String path;

  /// The rule, from the schema or app limits. Never the received value.
  final String? expected;

  Map<String, Object?> toJson() => {
    'code': code.code,
    'path': path,
    if (expected != null) 'expected': expected,
  };
}
