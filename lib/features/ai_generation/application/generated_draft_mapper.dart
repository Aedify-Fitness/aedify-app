import 'dart:convert';

import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/workout_validator.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/exercise_facts.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise_edit.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/domain/load_rounding.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/exercise_role.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/loading_model.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_intent.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/domain/weight_prescription_type.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';

/// Turns a checked answer into a draft with app-made ids. Takes only
/// [AiReviewOutcome], so an answer that failed its checks cannot get here.
class GeneratedDraftMapper {
  const GeneratedDraftMapper({
    required this.facts,
    required this.basis,
    required this.experience,
    required this.units,
    required this.providerLabel,
    required this.modelLabel,
    required this.newId,
  });

  final Map<int, ExerciseFacts> facts;
  final LoadBasis basis;
  final ExperienceLevel experience;
  final PreferredUnit units;
  final String providerLabel;
  final String modelLabel;
  final String Function() newId;

  /// Exercise ids an answer mentions, for loading [facts].
  static Set<int> exerciseIds(AiReviewOutcome outcome) {
    final ids = <int>{};
    void visit(Object? node) {
      switch (node) {
        case final Map<String, Object?> map:
          if (JsonRead.integer(map['exercise_id']) case final id?) ids.add(id);
          map.values.forEach(visit);
        case final List<Object?> list:
          list.forEach(visit);
      }
    }

    visit(outcome.envelope.data);
    return ids;
  }

  GeneratedDraft map(AiReviewOutcome outcome, GenerationRequest request) {
    final data = outcome.envelope.data;
    return request.isProgramme
        ? _programme(JsonRead.map(data['program']), outcome, request)
        : _workoutDraft(JsonRead.map(data['workout']), outcome, request);
  }

  GeneratedWorkoutDraft _workoutDraft(
    Map<String, Object?> json,
    AiReviewOutcome outcome,
    GenerationRequest request,
  ) => GeneratedWorkoutDraft(
    name: _text(json['name']) ?? AiGenerationStrings.untitledWorkout,
    summary: outcome.envelope.userMessage,
    request: request,
    provenance: _provenance(outcome, json),
    experience: experience,
    units: units,
    trainingStyle: GeneratedTrainingStyle.fromCode(json['training_style']),
    intent: _text(json['session_intent']),
    notes: JsonRead.strings(json['session_notes']),
    workout: _workout(json, 'workout'),
  );

  GeneratedProgrammeDraft _programme(
    Map<String, Object?> json,
    AiReviewOutcome outcome,
    GenerationRequest request,
  ) {
    final rules = JsonRead.map(json['deload_rules']);
    final guidance = JsonRead.map(json['source_guidance']);
    return GeneratedProgrammeDraft(
      name: _text(json['name']) ?? AiGenerationStrings.untitledProgramme,
      summary: outcome.envelope.userMessage,
      request: request,
      provenance: _provenance(outcome, json),
      experience: experience,
      units: units,
      trainingStyle: GeneratedTrainingStyle.fromCode(json['training_style']),
      periodisation:
          _text(json['periodisation_model']) ?? request.periodisation?.name,
      guidance: _text(guidance['guidance_summary']),
      notes: JsonRead.strings(json['program_notes']),
      templates: [
        for (final item in JsonRead.maps(json['workout_templates']))
          _workout(item, JsonRead.text(item['template_key'])!),
      ],
      weeks: [
        for (final week in JsonRead.maps(json['weekly_schedule'])) _week(week),
      ],
      progression: [
        for (final rule in JsonRead.maps(json['progression_rules']))
          _rule(rule),
      ],
      deload: GeneratedDeloadRules(
        volumeReductionPercent: JsonRead.number(
          rules['volume_reduction_percent'],
        )?.abs(),
        loadReductionPercent: JsonRead.number(
          rules['intensity_reduction_percent'],
        )?.abs(),
        rpeCap: JsonRead.number(rules['rpe_cap']),
        note:
            _text(rules['progression_rule']) ??
            _text(rules['movement_selection_rule']),
      ),
      overrides: [
        for (final item in JsonRead.maps(json['explicit_overrides']))
          _override(item, json),
      ],
      rules: GeneratedRuleJson(
        progression: _encode(json['progression_rules']),
        deload: _encode(json['deload_rules']),
        warmup: _encode(json['warmup_policy']),
        fatigue: _encode({
          'progression_model': ?_text(json['progression_model']),
          'programme_emphasis': ?_text(json['programme_emphasis']),
        }),
        reference: _encode({
          ...JsonRead.map(json['reference_strategy']),
          if (guidance.isNotEmpty) 'source_guidance': guidance,
        }),
      ),
    );
  }

  GenerationProvenance _provenance(
    AiReviewOutcome outcome,
    Map<String, Object?> json,
  ) {
    final strategy = JsonRead.map(json['reference_strategy']);
    final guidance = JsonRead.map(json['source_guidance']);
    return GenerationProvenance(
      schemaVersion: outcome.envelope.schemaVersion,
      providerLabel: providerLabel,
      modelLabel: modelLabel,
      snapshotId: outcome.snapshotId,
      wasRepaired: outcome.wasRepaired,
      warningCodes: {
        for (final issue in outcome.warnings) issue.code.code,
      }.toList(),
      referenceFiles: {
        ...JsonRead.strings(strategy['reference_files_used']),
        ...JsonRead.strings(guidance['reference_files_used']),
      }.toList(),
      sourceNote: _text(strategy['source_integrity_note']),
    );
  }

  GeneratedWorkout _workout(Map<String, Object?> json, String key) {
    final items = JsonRead.maps(json['exercises']);
    return GeneratedWorkout(
      key: key,
      name: _text(json['name']) ?? AiGenerationStrings.untitledWorkout,
      focusTags: JsonRead.strings(json['focus_tags']),
      durationMinutes: JsonRead.integer(json['estimated_duration_minutes']),
      exercises: _exercises(items),
    );
  }

  GeneratedOverride _override(
    Map<String, Object?> json,
    Map<String, Object?> program,
  ) {
    final week = JsonRead.integer(json['week_number'])!;
    final day = JsonRead.integer(json['day_index'])!;
    final slot = JsonRead.maps(program['weekly_schedule'])
        .where((item) => item['week_number'] == week)
        .expand((item) => JsonRead.maps(item['days']))
        .where((item) => item['day_index'] == day)
        .firstOrNull;
    final template = JsonRead.maps(program['workout_templates'])
        .where((item) => item['template_key'] == slot?['template_key'])
        .firstOrNull;
    return GeneratedOverride(
      weekNumber: week,
      dayIndex: day,
      reason: _text(json['reason']),
      workout: _workout({
        ...json,
        'name': _text(template?['name']),
        'focus_tags': template?['focus_tags'],
        'estimated_duration_minutes': template?['estimated_duration_minutes'],
      }, 'override_w${week}_d$day'),
    );
  }

  GeneratedWeek _week(Map<String, Object?> json) => GeneratedWeek(
    number: JsonRead.integer(json['week_number'])!,
    phaseName: _text(json['phase_name']),
    goal: _text(json['week_goal']),
    type: json['is_deload'] == true
        ? WeekType.deload
        : switch (json['week_emphasis']) {
            'strength' => WeekType.strength,
            'hypertrophy' => WeekType.hypertrophy,
            'taper' => WeekType.taper,
            'test' => WeekType.test,
            'deload' => WeekType.deload,
            _ => WeekType.normal,
          },
    days: [
      for (final day in JsonRead.maps(json['days']))
        _day(day, JsonRead.map(day['template_modifiers'])),
    ]..sort((a, b) => a.dayIndex.compareTo(b.dayIndex)),
  );

  GeneratedDay _day(Map<String, Object?> json, Map<String, Object?> change) =>
      GeneratedDay(
        dayIndex: JsonRead.integer(json['day_index'])!,
        workoutKey: JsonRead.text(json['template_key'])!,
        loadPercent: JsonRead.number(change['load_adjustment_percent']),
        volumePercent: JsonRead.number(change['volume_adjustment_percent']),
        rpeCap: JsonRead.number(change['rpe_cap']),
        note: _text(change['notes']),
      );

  GeneratedProgressionRule _rule(Map<String, Object?> json) {
    final target = JsonRead.map(json['applies_to']);
    final action = JsonRead.map(json['progression_action']);
    final ids = target['exercise_ids'];
    return GeneratedProgressionRule(
      workoutKeys: JsonRead.strings(target['template_keys']).toSet(),
      exerciseIds: ids is List
          ? {for (final id in ids) ?JsonRead.integer(id)}
          : const {},
      type: _text(action['type']),
      condition: _text(JsonRead.map(json['trigger'])['condition']),
      upperIncrementKg: JsonRead.number(action['upper_body_increment_kg']) ?? 0,
      lowerIncrementKg: JsonRead.number(action['lower_body_increment_kg']) ?? 0,
      accessoryAction: _text(action['accessory_action']),
      stallNote:
          _text(JsonRead.map(json['stall_action'])['notes']) ??
          _text(JsonRead.map(json['stall_action'])['type']),
    );
  }

  List<GeneratedExercise> _exercises(List<Map<String, Object?>> items) {
    final groups = <String, GeneratedSuperset>{};
    String? keyOf(Map<String, Object?> item) {
      final group = JsonRead.map(item['execution_group']);
      return group['mode'] == 'superset' ? _text(group['group_key']) : null;
    }

    for (final item in items) {
      final key = keyOf(item);
      if (key == null || groups.containsKey(key)) continue;
      final members = [
        for (final other in items)
          if (keyOf(other) == key) JsonRead.map(other['execution_group']),
      ];
      int? first(String field) => members
          .map((group) => JsonRead.integer(group[field]))
          .nonNulls
          .firstOrNull;
      groups[key] = GeneratedSuperset(
        key: newId(),
        label:
            members
                .map((group) => _text(group['label']))
                .nonNulls
                .firstOrNull ??
            AiGenerationStrings.supersetLabel(groups.length),
        restBetweenSeconds: first('rest_between_exercises_seconds'),
        restAfterSeconds: first('rest_after_group_seconds'),
      );
    }
    return [
      for (var i = 0; i < items.length; i++)
        _exercise(
          items[i],
          groups[keyOf(items[i])],
          isLastOfGroup:
              i + 1 >= items.length || keyOf(items[i + 1]) != keyOf(items[i]),
        ),
    ];
  }

  GeneratedExercise _exercise(
    Map<String, Object?> json,
    GeneratedSuperset? superset, {
    required bool isLastOfGroup,
  }) {
    final id = JsonRead.integer(json['exercise_id'])!;
    final known = facts[id];
    final block = GeneratedBlock.fromCode(json['block']);
    final model = LoadingModel.fromDb(JsonRead.text(json['loading_model']));
    final role = ExerciseRole.fromDb(JsonRead.text(json['exercise_role']));
    final sets = JsonRead.maps(json['sets']);
    final exercise = GeneratedExercise(
      id: newId(),
      exerciseId: id,
      name: known?.name ?? JsonRead.text(json['exercise_name'])!,
      block: block,
      role:
          role ??
          switch (block) {
            GeneratedBlock.conditioning => ExerciseRole.conditioning,
            GeneratedBlock.main || GeneratedBlock.accessory => null,
            _ => ExerciseRole.mobilityRecovery,
          },
      loggingType: known?.loggingType,
      isLowerBody: known?.isLowerBody ?? false,
      superset: superset,
      tempo: _text(json['tempo']),
      cues: JsonRead.strings(json['coaching_cues']),
      substitutionNote: _text(json['substitution_note']),
      progressionNote: _text(json['progression_rule']),
      sets: [
        for (var i = 0; i < sets.length; i++)
          _set(
            sets[i],
            i,
            exerciseId: id,
            model: model,
            rest: _rest(
              JsonRead.integer(sets[i]['rest_seconds']),
              block: block,
              isWarmup: sets[i]['set_type'] == SetType.warmup.dbValue,
              superset: superset,
              isLastOfGroup: isLastOfGroup,
            ),
          ),
      ],
    );
    // Rounding can lift a warm-up just above its limit.
    return GeneratedExerciseEdit.lightWarmups(exercise);
  }

  int? _rest(
    int? seconds, {
    required GeneratedBlock block,
    required bool isWarmup,
    required GeneratedSuperset? superset,
    required bool isLastOfGroup,
  }) {
    if (superset != null) {
      return (isLastOfGroup
              ? superset.restAfterSeconds
              : superset.restBetweenSeconds) ??
          seconds;
    }
    if (seconds == null || isWarmup || !block.isTraining) return seconds;
    return seconds < WorkoutValidator.minimumRestSeconds
        ? WorkoutValidator.minimumRestSeconds
        : seconds;
  }

  SetPrescriptionDraft _set(
    Map<String, Object?> json,
    int index, {
    required int exerciseId,
    required LoadingModel? model,
    required int? rest,
  }) {
    final reps = JsonRead.map(json['reps']);
    final effort = JsonRead.map(json['effort']);
    final weight = JsonRead.map(json['weight']);
    final low = JsonRead.integer(reps['reps_min']);
    final high = JsonRead.integer(reps['reps_max']);
    final isExact = low != null && (high == null || high == low);
    final setType = SetType.fromDb(JsonRead.text(json['set_type'])!);
    final load = _load(weight, exerciseId, isWarmup: setType == SetType.warmup);
    final rule = _text(json['warmup_weight_rule']);
    return SetPrescriptionDraft(
      id: newId(),
      setIndex: index,
      setType: setType,
      setIntent: SetIntent.fromDb(JsonRead.text(json['set_intent'])),
      prescribedRepsExact: isExact ? low : null,
      prescribedRepsMin: isExact ? null : low,
      prescribedRepsMax: isExact ? null : high,
      durationSeconds: JsonRead.integer(reps['duration_seconds']),
      distanceMeters: JsonRead.number(reps['distance_meters']),
      weightPrescriptionType: load.type,
      prescribedWeightKg: load.kilograms,
      prescribedWeightPct1rm: load.fractionOf1rm,
      bodyweightMultiplier: load.bodyweightMultiplier,
      prescribedRpeMin: JsonRead.number(effort['rpe_min']),
      prescribedRpeMax: JsonRead.number(effort['rpe_max']),
      prescribedRir: JsonRead.integer(effort['rir_target']),
      restSeconds: rest,
      loadingModel: model,
      isCalibrationEstimate: load.isEstimate,
      loadSelectionNote: load.note,
      derivedFromWorkingSetIndex: JsonRead.integer(
        json['derived_from_working_set_index'],
      ),
      warmupWeightRuleJson: rule == null ? null : jsonEncode({'rule': rule}),
    );
  }

  _Load _load(
    Map<String, Object?> json,
    int exerciseId, {
    required bool isWarmup,
  }) {
    final isEstimate = json['is_calibration_estimate'] == true;
    final note = _text(json['rounding_note']);
    double round(double kilograms) => isWarmup
        ? LoadRounding.down(kilograms)
        : LoadRounding.nearest(kilograms);
    switch (json['type']) {
      case 'absolute':
        return _Load(
          type: WeightPrescriptionType.absolute,
          kilograms: JsonRead.number(json['value_kg']),
          isEstimate: isEstimate,
          note: isEstimate ? note ?? AiGenerationStrings.calibrationNote : note,
        );
      case 'percent_1rm':
        final percent = JsonRead.number(json['percent_1rm']) ?? 0;
        final max = basis.oneRepMaxKg[exerciseId];
        final label = WeightFormatter.number(percent);
        return _Load(
          type: WeightPrescriptionType.percent1rm,
          fractionOf1rm: percent / 100,
          kilograms: max == null ? null : round(max * percent / 100),
          isEstimate: isEstimate || max == null,
          note: max == null
              ? AiGenerationStrings.percentWithoutMax(label)
              : AiGenerationStrings.percentOfMax(label),
        );
      case 'bodyweight_based':
        final factor = JsonRead.number(json['bodyweight_multiplier']);
        final bodyweight = basis.bodyweightKg;
        final kilograms = factor == null || bodyweight == null || factor <= 0
            ? null
            : round(factor * bodyweight);
        return _Load(
          type: WeightPrescriptionType.bodyweightBased,
          bodyweightMultiplier: factor,
          kilograms: kilograms,
          isEstimate: true,
          note: note ?? AiGenerationStrings.calibrationNote,
        );
      case 'bodyweight_only':
        return _Load(type: WeightPrescriptionType.bodyweightOnly, note: note);
      default:
        return _Load(type: WeightPrescriptionType.notApplicable, note: note);
    }
  }

  static String? _text(Object? value) {
    final text = JsonRead.text(value)?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String? _encode(Object? value) => switch (value) {
    null => null,
    final Map<Object?, Object?> map when map.isEmpty => null,
    final List<Object?> list when list.isEmpty => null,
    _ => jsonEncode(value),
  };
}

class _Load {
  const _Load({
    required this.type,
    this.kilograms,
    this.fractionOf1rm,
    this.bodyweightMultiplier,
    this.isEstimate = false,
    this.note,
  });

  final WeightPrescriptionType type;
  final double? kilograms;
  final double? fractionOf1rm;
  final double? bodyweightMultiplier;
  final bool isEstimate;
  final String? note;
}
