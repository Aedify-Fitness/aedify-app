/// JSON Schemas for app-actionable AI output, version 1.
///
/// One definition feeds the prompt and the local validator, so what the model
/// is told and what the app checks cannot drift apart. Shapes follow PRD
/// §9.8–9.13. The PRD names the update, deload and plateau responses without
/// field lists; those three shapes are defined here from its rules.
class AiSchemas {
  AiSchemas._();

  static const version = 1;

  static const _text = <String, Object?>{'type': 'string', 'minLength': 1};
  static const _optionalText = <String, Object?>{
    'type': ['string', 'null'],
  };
  static const _bool = <String, Object?>{'type': 'boolean'};
  static const _texts = <String, Object?>{
    'type': 'array',
    'items': {'type': 'string'},
  };
  static const _positiveInt = <String, Object?>{
    'type': 'integer',
    'minimum': 1,
  };
  static const _optionalPositiveInt = <String, Object?>{
    'type': ['integer', 'null'],
    'minimum': 1,
  };
  static const _optionalCount = <String, Object?>{
    'type': ['integer', 'null'],
    'minimum': 0,
  };
  static const _optionalAmount = <String, Object?>{
    'type': ['number', 'null'],
    'minimum': 0,
  };
  static const _optionalPercent = <String, Object?>{
    'type': ['number', 'null'],
    'minimum': -100,
    'maximum': 100,
  };
  static const _optionalRpe = <String, Object?>{
    'type': ['number', 'null'],
    'minimum': 1,
    'maximum': 10,
  };
  static const _confidence = <String, Object?>{
    'type': 'string',
    'enum': ['low', 'medium', 'high'],
  };
  static const _exerciseList = <String, Object?>{
    'type': 'array',
    'items': {r'$ref': r'#/$defs/exercise'},
    'minItems': 1,
  };
  static const _difficulty = <String, Object?>{
    'type': ['string', 'null'],
    'enum': ['novice', 'beginner', 'intermediate', 'advanced'],
  };

  static Map<String, Object?> _object(
    Map<String, Object?> properties, {
    List<String> required = const [],
  }) => {
    'type': 'object',
    'properties': properties,
    if (required.isNotEmpty) 'required': required,
  };

  static Map<String, Object?> _choice(
    List<String> values, {
    bool isOptional = false,
  }) => {
    'type': isOptional ? ['string', 'null'] : 'string',
    'enum': values,
  };

  static Map<String, Object?> _list(
    Map<String, Object?> items, {
    int minItems = 0,
  }) => {
    'type': 'array',
    'items': items,
    if (minItems > 0) 'minItems': minItems,
  };

  static final _set = _object(
    {
      'set_index': _positiveInt,
      'set_type': _choice(['warmup', 'working']),
      'set_intent': _choice([
        'warmup',
        'top_set',
        'backoff',
        'volume',
        'technique',
        'pump',
        'test',
        'taper_practice',
      ], isOptional: true),
      'reps': _object({
        'reps_min': _optionalPositiveInt,
        'reps_max': _optionalPositiveInt,
        'duration_seconds': _optionalPositiveInt,
        'distance_meters': _optionalAmount,
      }),
      'weight': _object(
        {
          'type': _choice([
            'absolute',
            'percent_1rm',
            'bodyweight_based',
            'bodyweight_only',
            'not_applicable',
          ]),
          'value_kg': _optionalAmount,
          'percent_1rm': _optionalPercent,
          'bodyweight_multiplier': _optionalAmount,
          'is_calibration_estimate': _bool,
          'rounding_note': _optionalText,
        },
        required: ['type'],
      ),
      'effort': _object({
        'rpe_min': _optionalRpe,
        'rpe_max': _optionalRpe,
        'rir_target': _optionalCount,
        'failure_allowed': _bool,
      }),
      'rest_seconds': _optionalCount,
      'derived_from_working_set_index': _optionalPositiveInt,
      'warmup_weight_rule': _optionalText,
    },
    required: ['set_index', 'set_type', 'reps', 'weight'],
  );

  static Map<String, Object?> _exercise({required bool isImport}) => _object(
    {
      'order_index': _positiveInt,
      'block': _choice([
        'warmup',
        'main',
        'accessory',
        'conditioning',
        'cooldown',
        'mobility',
        'recovery',
      ]),
      'exercise_role': _choice([
        'primary',
        'secondary',
        'tertiary',
        'conditioning',
        'mobility_recovery',
      ], isOptional: true),
      'loading_model': _choice([
        'fixed_percent_1rm',
        'percent_1rm_bracket',
        'rpe_target',
        'rpe_range',
        'top_set_backoff',
        'double_progression',
        'linear',
        'calibration',
        'bodyweight',
        'time_based',
      ], isOptional: true),
      'execution_group': _object(
        {
          'mode': _choice(['single', 'superset']),
          'group_key': _optionalText,
          'label': _optionalText,
          'position_in_group': _optionalPositiveInt,
          'rest_between_exercises_seconds': _optionalCount,
          'rest_after_group_seconds': _optionalCount,
        },
        required: ['mode'],
      ),
      'exercise_id': isImport
          ? const {
              'type': ['integer', 'null'],
              'description': 'Always null. The app matches exercises itself.',
            }
          : const {
              'type': 'integer',
              'description': 'An id from the supplied candidate list.',
            },
      'exercise_name': _text,
      'sets': _list(const {r'$ref': r'#/$defs/set'}, minItems: 1),
      'tempo': _optionalText,
      'coaching_cues': _texts,
      'substitution_note': _optionalText,
      'progression_rule': _optionalText,
    },
    required: [
      'order_index',
      'block',
      'execution_group',
      'exercise_id',
      'exercise_name',
      'sets',
    ],
  );

  static Map<String, Object?> _workout({
    required bool isChatSaved,
    required bool isImport,
  }) => _object(
    {
      'name': _text,
      'source': {
        'const': isImport
            ? 'custom'
            : isChatSaved
            ? 'ai-chat'
            : 'ai-generated',
      },
      if (isImport) ..._importOrigin,
      'goal_tags': _texts,
      'focus_tags': _texts,
      'difficulty_target': _difficulty,
      'estimated_duration_minutes': _optionalPositiveInt,
      'equipment_used': _texts,
      if (!isImport)
        'session_intent': isChatSaved
            ? const {'const': 'chat_saved_session'}
            : _text,
      if (!isImport) ...{
        'training_style': _trainingStyle,
        'reference_strategy': _referenceStrategy,
      },
      'warmup_included': _bool,
      'cooldown_included': _bool,
      'exercises': _exerciseList,
      'session_notes': _texts,
      if (!isImport)
        'validation_summary': _object({
          'candidate_filter_applied': _bool,
          'injury_constraints_respected': _bool,
          'substitution_constraints_respected': _bool,
          'all_exercise_ids_from_candidate_list': _bool,
        }),
    },
    required: [
      'name',
      'source',
      if (isImport) ...['creation_method', 'import_origin'],
      if (!isImport) ...['goal_tags', 'session_intent'],
      'exercises',
    ],
  );

  static const _importOrigin = <String, Object?>{
    'creation_method': {'const': 'ai_file_import'},
    'import_origin': {'const': 'external_file'},
  };

  static final _trainingStyle = _choice([
    'strength_hypertrophy',
    'powerbuilding',
  ], isOptional: true);

  static final _referenceStrategy = _object({
    'reference_files_used': _texts,
    'source_integrity_note': _optionalText,
  });

  static final _template = _object(
    {
      'template_key': _text,
      'name': _text,
      'focus_tags': _texts,
      'estimated_duration_minutes': _optionalPositiveInt,
      'template_role': _choice([
        'primary_strength_day',
        'hypertrophy_day',
        'conditioning_day',
        'recovery_day',
        'mobility_day',
        'mixed_day',
      ], isOptional: true),
      'exercises': _exerciseList,
    },
    required: ['template_key', 'name', 'exercises'],
  );

  static final _week = _object(
    {
      'week_number': _positiveInt,
      'phase_name': _optionalText,
      'week_emphasis': _choice([
        'strength',
        'hypertrophy',
        'technique',
        'deload',
        'taper',
        'test',
      ], isOptional: true),
      'is_deload': _bool,
      'week_goal': _optionalText,
      'days': _list(
        _object(
          {
            'day_index': _positiveInt,
            'day_name': _optionalText,
            'template_key': _text,
            'template_modifiers': _object({
              'load_adjustment_percent': _optionalPercent,
              'volume_adjustment_percent': _optionalPercent,
              'rpe_cap': _optionalRpe,
              'notes': _optionalText,
            }),
          },
          required: ['day_index', 'template_key'],
        ),
        minItems: 1,
      ),
    },
    required: ['week_number', 'is_deload', 'days'],
  );

  static final _progressionRule = _object(
    {
      'rule_key': _text,
      'applies_to': _object({
        'template_keys': _texts,
        'exercise_ids': _list(const {'type': 'integer'}),
        'set_type': const {'const': 'working'},
      }),
      'trigger': _object({
        'condition': _optionalText,
        'target_rpe_max': _optionalRpe,
      }),
      'progression_action': _object({
        'type': _optionalText,
        'upper_body_increment_kg': _optionalAmount,
        'lower_body_increment_kg': _optionalAmount,
        'accessory_action': _optionalText,
      }),
      'stall_action': _object({'type': _optionalText, 'notes': _optionalText}),
    },
    required: ['rule_key'],
  );

  static final _warmupPolicy = _object({
    'applies_to': _optionalText,
    'required_for': _texts,
    'excluded_for': _texts,
    'derivation_rule': _optionalText,
    'max_percent_of_working_weight': const {
      'type': ['number', 'null'],
      'minimum': 0,
      'maximum': 80,
    },
    'default_three_set_bands': _list(
      _object({
        'set': _positiveInt,
        'min_percent': _optionalPercent,
        'max_percent': _optionalPercent,
      }),
    ),
  });

  static final _deloadRules = _object({
    'included': _bool,
    'type': _optionalText,
    'weeks': _list(_positiveInt),
    'volume_reduction_percent': _optionalPercent,
    'intensity_reduction_percent': _optionalPercent,
    'rpe_cap': _optionalRpe,
    'movement_selection_rule': _optionalText,
    'progression_rule': _optionalText,
  });

  static final _override = _object(
    {
      'week_number': _positiveInt,
      'day_index': _positiveInt,
      'template_key': _optionalText,
      'reason': _optionalText,
      'exercises': _exerciseList,
    },
    required: ['week_number', 'day_index', 'exercises'],
  );

  static Map<String, Object?> _program({
    required bool isChatSaved,
    required bool isImport,
  }) => _object(
    {
      'name': _text,
      'source': {
        'const': isImport
            ? 'custom'
            : isChatSaved
            ? 'ai-chat'
            : 'ai-generated',
      },
      if (isImport) ..._importOrigin,
      if (!isImport)
        'generation_path': isChatSaved
            ? const {'const': 'chat_saved'}
            : _choice(['general', 'beginner_path_a', 'beginner_path_b']),
      'output_mode': _choice(['template_based', 'fully_expanded']),
      if (!isImport) ...{
        'experience_target': _difficulty,
        'training_style': _trainingStyle,
        'programme_emphasis': _choice([
          'balanced_powerbuilding',
          'hypertrophy_biased_powerbuilding',
          'strength_biased_powerbuilding',
          'peak_strength',
        ], isOptional: true),
        'reference_strategy': _referenceStrategy,
      },
      'goal_tags': _texts,
      'duration_weeks': _positiveInt,
      'days_per_week': const {'type': 'integer', 'minimum': 1, 'maximum': 7},
      'training_day_names': _texts,
      'estimated_session_minutes': _optionalPositiveInt,
      'periodisation_model': _optionalText,
      'progression_model': _optionalText,
      'workout_templates': _list(const {
        r'$ref': r'#/$defs/template',
      }, minItems: 1),
      'weekly_schedule': _list(const {r'$ref': r'#/$defs/week'}, minItems: 1),
      'progression_rules': _list(_progressionRule),
      'warmup_policy': _warmupPolicy,
      'deload_rules': _deloadRules,
      if (!isImport)
        'template_expansion_rules': _object({'notes': _optionalText}),
      'explicit_overrides': _list(_override),
      if (!isImport) ...{
        'source_guidance': _object({
          'reference_files_used': _texts,
          'guidance_summary': _optionalText,
        }),
        'candidate_filter_summary': _object({'notes': _optionalText}),
      },
      'program_notes': _texts,
    },
    required: [
      'name',
      'source',
      if (isImport) ...['creation_method', 'import_origin'],
      if (!isImport) ...['generation_path', 'goal_tags'],
      'output_mode',
      'duration_weeks',
      'days_per_week',
      'workout_templates',
      'weekly_schedule',
      if (!isImport) ...['progression_rules', 'warmup_policy', 'deload_rules'],
    ],
  );

  static final _exerciseResolution = _object(
    {
      'matched': _list(
        _object(
          {
            'source_exercise_name': _text,
            'matched_exercise_id': const {'type': 'integer'},
            'matched_exercise_name': _text,
            'match_type': _text,
            'confidence': _confidence,
            'requires_user_confirmation': _bool,
          },
          required: [
            'source_exercise_name',
            'matched_exercise_id',
            'matched_exercise_name',
            'confidence',
            'requires_user_confirmation',
          ],
        ),
      ),
      'ambiguous': _list(
        _object(
          {
            'source_exercise_name': _text,
            'candidate_matches': _list(
              _object(
                {
                  'exercise_id': const {'type': 'integer'},
                  'exercise_name': _text,
                  'reason': _optionalText,
                },
                required: ['exercise_id', 'exercise_name'],
              ),
            ),
            'confidence': _confidence,
            'requires_user_confirmation': const {'const': true},
          },
          required: ['source_exercise_name', 'requires_user_confirmation'],
        ),
      ),
      'unmatched': _list(
        _object(
          {
            'source_exercise_name': _text,
            'context_from_file': _optionalText,
            'suggested_custom_exercise': {
              'type': ['object', 'null'],
              'properties': {
                'name': _text,
                'modality': _choice([
                  'strength',
                  'flexibility',
                  'cardio',
                  'recovery',
                ], isOptional: true),
                'equipment': _texts,
                'primary_muscle_groups': _texts,
                'difficulty': _difficulty,
                'mechanic': _optionalText,
                'force': _optionalText,
                'instructions': _texts,
                'coaching_cues': _texts,
              },
              'required': ['name'],
            },
            'requires_user_resolution': const {'const': true},
          },
          required: ['source_exercise_name', 'requires_user_resolution'],
        ),
      ),
    },
    required: ['matched', 'ambiguous', 'unmatched'],
  );

  static Map<String, Object?> _importData({required bool isProgram}) => _object(
    {
      'import_summary': _object(
        {
          'detected_content_type': {
            'const': isProgram ? 'program' : 'saved_workout',
          },
          if (isProgram) ...{
            'detected_program_name': _optionalText,
            'detected_duration_weeks': _optionalPositiveInt,
            'detected_days_per_week': _optionalPositiveInt,
          } else
            'detected_workout_name': _optionalText,
          'detected_units': _choice(['kg', 'lb', 'mixed', 'none', 'unknown']),
          'source_file_type': _optionalText,
          'confidence': _confidence,
          'missing_or_unclear_items': _texts,
        },
        required: [
          'detected_content_type',
          'detected_units',
          'confidence',
          'missing_or_unclear_items',
        ],
      ),
      if (isProgram)
        'program': _program(isChatSaved: false, isImport: true)
      else
        'workout': _workout(isChatSaved: false, isImport: true),
      'exercise_resolution': _exerciseResolution,
      'needs_user_review': _bool,
    },
    required: [
      'import_summary',
      isProgram ? 'program' : 'workout',
      'exercise_resolution',
      'needs_user_review',
    ],
  );

  static final _programUpdate = _object(
    {
      'apply_to': _choice([
        'single_occurrence',
        'future_occurrences',
        'entire_program',
      ]),
      'original_exercise_id': const {'type': 'integer'},
      'replacement_exercise_id': const {'type': 'integer'},
      'updates': _list(
        _object(
          {
            'occurrence_ref': _text,
            'week_number': _optionalPositiveInt,
            'day_index': _optionalPositiveInt,
            'exercise': const {r'$ref': r'#/$defs/exercise'},
          },
          required: ['occurrence_ref', 'exercise'],
        ),
        minItems: 1,
      ),
      'change_summary': _texts,
    },
    required: [
      'apply_to',
      'original_exercise_id',
      'replacement_exercise_id',
      'updates',
    ],
  );

  static final _deloadWeek = _object(
    {
      'source_week_number': _positiveInt,
      'target_week_number': _positiveInt,
      'volume_reduction_percent': _optionalPercent,
      'intensity_reduction_percent': _optionalPercent,
      'rpe_cap': const {'type': 'number', 'minimum': 1, 'maximum': 6},
      'workouts': _list(
        _object(
          {
            'day_index': _positiveInt,
            'day_name': _optionalText,
            'name': _text,
            'exercises': _exerciseList,
          },
          required: ['day_index', 'name', 'exercises'],
        ),
        minItems: 1,
      ),
      'notes': _texts,
    },
    required: [
      'source_week_number',
      'target_week_number',
      'rpe_cap',
      'workouts',
    ],
  );

  static final _plateauPlan = _object(
    {
      'target_exercise_id': const {'type': 'integer'},
      'target_excluded_reason': _optionalText,
      'analysis_paragraphs': _list(_text, minItems: 1),
      'weeks': {
        'type': 'array',
        'minItems': 3,
        'maxItems': 3,
        'items': _object(
          {
            'week_number': _positiveInt,
            'week_goal': _optionalText,
            'sessions': _list(
              _object(
                {
                  'session_index': _positiveInt,
                  'name': _text,
                  'rationale_tag': _choice([
                    'technique',
                    'volume',
                    'intensity',
                    'rest',
                    'nutrition',
                  ]),
                  'rationale': _optionalText,
                  'exercises': _exerciseList,
                },
                required: [
                  'session_index',
                  'name',
                  'rationale_tag',
                  'exercises',
                ],
              ),
              minItems: 1,
            ),
          },
          required: ['week_number', 'sessions'],
        ),
      },
      'plan_notes': _texts,
    },
    required: ['target_exercise_id', 'analysis_paragraphs', 'weeks'],
  );

  static const _bodyFat = <String, Object?>{
    'type': 'number',
    'minimum': 2,
    'maximum': 70,
  };

  static final _physique = _object(
    {
      'analysis_scope': _text,
      'media_used': _texts,
      'estimated_body_fat_percent_min': _bodyFat,
      'estimated_body_fat_percent_max': _bodyFat,
      'confidence_level': _confidence,
      'confidence_notes': _texts,
      'overall_summary': _text,
      'visual_observations': _texts,
      'muscularity_assessment_by_region': _list(
        _object(
          {'region': _text, 'assessment': _text},
          required: ['region', 'assessment'],
        ),
      ),
      'symmetry_assessment': _optionalText,
      'conditioning_assessment': _optionalText,
      'strengths': _texts,
      'lagging_areas': _texts,
      'progress_vs_baseline': _optionalText,
      'progress_vs_last_check_in': _optionalText,
      'recommended_focus_areas': _texts,
      'likely_next_visual_milestones': _texts,
      'goal_alignment_note': _optionalText,
      'disclaimer': _text,
    },
    required: [
      'analysis_scope',
      'media_used',
      'estimated_body_fat_percent_min',
      'estimated_body_fat_percent_max',
      'confidence_level',
      'confidence_notes',
      'overall_summary',
      'disclaimer',
    ],
  );

  static Map<String, Object?> _envelope(
    String responseType,
    Map<String, Object?> data, {
    List<String> statuses = const ['success', 'partial_success'],
    bool usesExercises = false,
    bool usesTemplates = false,
    bool isImport = false,
  }) => {
    ..._object(
      {
        'schema_version': const {'const': version},
        'response_type': {'const': responseType},
        'status': _choice(statuses),
        'user_message': _text,
        'data': data,
      },
      required: [
        'schema_version',
        'response_type',
        'status',
        'user_message',
        'data',
      ],
    ),
    if (usesExercises)
      r'$defs': {
        'set': _set,
        'exercise': _exercise(isImport: isImport),
        if (usesTemplates) ...{'template': _template, 'week': _week},
      },
  };

  static Map<String, Object?> _wrap(String key, Map<String, Object?> value) =>
      _object({key: value}, required: [key]);

  static final dailyWorkout = _envelope(
    'daily_workout',
    _wrap('workout', _workout(isChatSaved: false, isImport: false)),
    usesExercises: true,
  );
  static final chatSavedWorkout = _envelope(
    'chat_saved_workout',
    _wrap('workout', _workout(isChatSaved: true, isImport: false)),
    usesExercises: true,
  );
  static final multiWeekProgram = _envelope(
    'multi_week_program',
    _wrap('program', _program(isChatSaved: false, isImport: false)),
    usesExercises: true,
    usesTemplates: true,
  );
  static final chatSavedProgramme = _envelope(
    'chat_saved_programme',
    _wrap('program', _program(isChatSaved: true, isImport: false)),
    usesExercises: true,
    usesTemplates: true,
  );
  static final programUpdate = _envelope(
    'program_update',
    _wrap('program_update', _programUpdate),
    usesExercises: true,
  );
  static final deloadWeek = _envelope(
    'deload_week',
    _wrap('deload_week', _deloadWeek),
    usesExercises: true,
  );
  static final plateauPlan = _envelope(
    'plateau_plan',
    _wrap('plateau_plan', _plateauPlan),
    usesExercises: true,
  );
  static final externalProgramImport = _envelope(
    'external_program_import',
    _importData(isProgram: true),
    usesExercises: true,
    usesTemplates: true,
    isImport: true,
  );
  static final externalWorkoutImport = _envelope(
    'external_workout_import',
    _importData(isProgram: false),
    usesExercises: true,
    isImport: true,
  );
  static final externalExerciseMatch = _envelope(
    'external_exercise_match',
    _wrap('exercise_resolution', _exerciseResolution),
  );
  static final physiqueAnalysis = _envelope(
    'progress_physique_analysis',
    _physique,
  );
  static final needsInput = _envelope(
    'needs_input',
    _object({'missing_fields': _texts}),
    statuses: const ['needs_input'],
  );
  static final blocked = _envelope(
    'blocked',
    _object({'blocked_reason': _optionalText}),
    statuses: const ['blocked'],
  );
}
