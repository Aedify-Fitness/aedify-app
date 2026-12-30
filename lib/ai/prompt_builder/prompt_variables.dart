import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';

/// Every placeholder the prompt builder understands.
class PromptVariables {
  PromptVariables._();

  static const notProvided = '(not provided)';

  static const _known = <String, Set<String>>{
    'profile': {
      'name',
      'sex',
      'dob',
      'height',
      'bodyweight',
      'bodyweight_date',
      'experience_level',
      'goals',
      'training_days',
      'training_day_names',
      'session_length_minutes',
      'equipment',
      'bench_1rm',
      'bench_1rm_date',
      'squat_1rm',
      'squat_1rm_date',
      'deadlift_1rm',
      'deadlift_1rm_date',
      'favorites',
      'substitutions',
      'injuries',
      'other_notes',
      'preferred_units',
    },
    'working_weights': {'formatted_table'},
    'lift_log': {'window_weeks', 'recent_slice', 'exercise_specific_4_weeks'},
    'reference_files': {
      'selected',
      'powerbuilding_optional',
      'beginner_relevant_excerpt',
    },
    'library': {'summary'},
    'request': {
      'session_length_minutes',
      'focus',
      'session_intent',
      'context_note',
      'equipment_or_profile_default',
      'include_warmup',
      'include_cooldown',
      'weeks_total',
      'weeks_total_or_default_12',
      'days_per_week',
      'periodisation_model',
      'exercise_name',
      'exercise_id',
      'swap_reason',
      'current_prescription',
    },
    'programme': {
      'active_today_or_none',
      'current_block_summary',
      'current_programme_json',
    },
    'swap': {
      'selected_replacement_exercise_json',
      'original_exercise_json',
      'apply_to',
      'apply_from_week_number',
      'apply_from_day_index',
      'affected_occurrences_json',
    },
    'deload': {
      'source_week_number',
      'target_week_number',
      'reason',
      'source_week_json',
    },
    'plateau': {
      'lift_name',
      'exercise_id',
      'weight',
      'session_count',
      'detection_summary',
    },
    'chat': {'relevant_excerpt'},
    'import': {
      'file_type',
      'extracted_content',
      'unresolved_exercise_names',
      'exercise_context_from_file',
      'source_input_type',
      'image_count',
      'image_order',
      'image_quality',
      'enhancement_applied',
      'enhancement_methods',
      'images',
    },
    'analysis': {'analysis_type', 'comparison_mode'},
    'progress_media': {
      'capture_date',
      'media_types',
      'available_poses',
      'bodyweight',
      'measurements',
    },
    'current_session': {
      'capture_date',
      'available_poses',
      'bodyweight',
      'measurements',
    },
    'comparison_session': {
      'capture_date',
      'available_poses',
      'bodyweight',
      'measurements',
    },
    'repair': {
      'expected_response_type',
      'expected_schema',
      'validation_errors_json',
      'invalid_json',
      'candidate_exercises_json',
    },
    'candidates': {
      'filtered',
      'beginner_filtered',
      'swap_filtered',
      'plateau_filtered',
      'chat_save_filtered',
      'chat_save_programme_filtered',
      'exercise_matching_candidates',
    },
    'schema': {
      'daily_workout_json',
      'chat_saved_workout_json',
      'multi_week_program_json',
      'chat_saved_programme_json',
      'programme_update_json',
      'deload_week_json',
      'three_week_plateau_plan_json',
      'external_program_import_json',
      'external_workout_import_json',
      'external_exercise_match_json',
      'progress_physique_analysis_json',
      'expected_external_import_schema',
      'ai_refusal_or_needs_input_json',
    },
  };

  /// Filled by the builder itself; callers may not set these.
  static const _builderOwned = {
    'reference_files',
    'candidates',
    'schema',
    'repair',
  };

  static const _extractOnly = {'import'};
  static const _mediaNamespaces = {
    'analysis',
    'progress_media',
    'current_session',
    'comparison_session',
  };
  static const _mediaProfile = {'profile.goals', 'profile.preferred_units'};

  static bool isKnown(String name) {
    final dot = name.indexOf('.');
    return dot > 0 &&
        (_known[name.substring(0, dot)]?.contains(name.substring(dot + 1)) ??
            false);
  }

  static bool isBuilderOwned(String name) =>
      _builderOwned.contains(name.split('.').first);

  /// Whether [policy] lets a caller put [name] in a prompt.
  static bool isAllowed(String name, AiContextPolicy policy) {
    final namespace = name.split('.').first;
    return switch (policy) {
      AiContextPolicy.extractOnly => _extractOnly.contains(namespace),
      AiContextPolicy.mediaOnly =>
        _mediaNamespaces.contains(namespace) || _mediaProfile.contains(name),
      AiContextPolicy.athlete =>
        !_extractOnly.contains(namespace) &&
            !_mediaNamespaces.contains(namespace),
    };
  }

  /// Inputs an operation cannot run without.
  static Set<String> requiredFor(AiOperationId id) => switch (id) {
    AiOperationId.programmeGeneral ||
    AiOperationId.programmeBeginnerChoice ||
    AiOperationId.programmeBeginnerPathB => const {
      'request.weeks_total',
      'request.days_per_week',
    },
    AiOperationId.programmeBeginnerPathA => const {
      'request.weeks_total_or_default_12',
      'request.days_per_week',
    },
    AiOperationId.swapRecommendation => const {
      'request.exercise_name',
      'request.exercise_id',
      'request.current_prescription',
    },
    AiOperationId.swapApplyUpdate => const {
      'swap.selected_replacement_exercise_json',
      'swap.original_exercise_json',
      'swap.apply_to',
      'swap.affected_occurrences_json',
      'programme.current_programme_json',
    },
    AiOperationId.deloadWeek => const {
      'deload.source_week_number',
      'deload.target_week_number',
      'deload.source_week_json',
    },
    AiOperationId.plateauPlan => const {
      'plateau.lift_name',
      'plateau.exercise_id',
      'plateau.weight',
      'plateau.session_count',
      'plateau.detection_summary',
    },
    AiOperationId.chatSaveWorkout => const {'chat.relevant_excerpt'},
    AiOperationId.chatSaveProgramme => const {
      'chat.relevant_excerpt',
      'request.weeks_total',
      'request.days_per_week',
    },
    AiOperationId.importParse => const {
      'import.file_type',
      'import.extracted_content',
    },
    AiOperationId.importExerciseMatch => const {
      'import.unresolved_exercise_names',
    },
    AiOperationId.importImageParse => const {'import.image_order'},
    AiOperationId.physiqueAnalyze => const {
      'analysis.analysis_type',
      'progress_media.available_poses',
    },
    AiOperationId.physiqueCompare => const {
      'analysis.comparison_mode',
      'current_session.capture_date',
      'comparison_session.capture_date',
    },
    _ => const {},
  };
}
