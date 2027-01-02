import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/exercise_id_validator.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/workout_validator.dart';

/// Proves a template programme can expand into concrete weeks and days.
class ProgrammeValidator {
  const ProgrammeValidator({
    WorkoutValidator workouts = const WorkoutValidator(),
    ExerciseIdValidator exerciseIds = const ExerciseIdValidator(),
  }) : _workouts = workouts,
       _exerciseIds = exerciseIds;

  static const minimumWeeks = 8;
  static const maximumWeeks = 16;

  /// Weeks of building before a lighter one is due.
  static const _maxWeeksWithoutDeload = 5;
  static const _maxUpperIncrementKg = 5;
  static const _maxLowerIncrementKg = 10;
  static const _hybridStyles = {'strength_hypertrophy', 'powerbuilding'};

  final WorkoutValidator _workouts;
  final ExerciseIdValidator _exerciseIds;

  List<AiValidationIssue> validate(
    Map<String, Object?> program,
    AiValidationContext context, {
    bool isImport = false,
  }) {
    const root = r'$.data.program';
    final issues = <AiValidationIssue>[];
    void add(AiIssueCode code, String path, String expected) =>
        issues.add(AiValidationIssue(code, path: path, expected: expected));

    final weeks = JsonRead.integer(program['duration_weeks']) ?? 0;
    final days = JsonRead.integer(program['days_per_week']) ?? 0;
    if (!isImport) {
      if (weeks < minimumWeeks) {
        add(
          AiIssueCode.programmeTooShort,
          '$root.duration_weeks',
          'at least $minimumWeeks',
        );
      }
      if (weeks > maximumWeeks) {
        add(
          AiIssueCode.programmeTooLong,
          '$root.duration_weeks',
          'at most $maximumWeeks',
        );
      }
      final wantedWeeks = context.weeksTotal;
      if (wantedWeeks != null && weeks != wantedWeeks) {
        add(
          AiIssueCode.programmeRequestMismatch,
          '$root.duration_weeks',
          '$wantedWeeks',
        );
      }
      final wantedDays = context.daysPerWeek;
      if (wantedDays != null && days != wantedDays) {
        add(
          AiIssueCode.programmeRequestMismatch,
          '$root.days_per_week',
          '$wantedDays',
        );
      }
      final path = _generationPath(context.operation);
      if (path != null && program['generation_path'] != path) {
        add(
          AiIssueCode.programmeRequestMismatch,
          '$root.generation_path',
          path,
        );
      }
    }

    final keys = <String>{};
    final templates = JsonRead.maps(program['workout_templates']);
    for (var i = 0; i < templates.length; i++) {
      final path = '$root.workout_templates[$i]';
      if (!keys.add(JsonRead.text(templates[i]['template_key']) ?? '')) {
        add(
          AiIssueCode.programmeUnexpandable,
          '$path.template_key',
          'a unique key',
        );
      }
      issues.addAll(
        _workouts.validate(
          JsonRead.maps(templates[i]['exercises']),
          '$path.exercises',
          context,
          isImport: isImport,
        ),
      );
    }

    final schedule = JsonRead.maps(program['weekly_schedule']);
    if (schedule.length != weeks) {
      add(
        AiIssueCode.programmeUnexpandable,
        '$root.weekly_schedule',
        'one entry per week of duration_weeks',
      );
    }
    for (var w = 0; w < schedule.length; w++) {
      final path = '$root.weekly_schedule[$w]';
      if (schedule[w]['week_number'] != w + 1) {
        add(
          AiIssueCode.programmeUnexpandable,
          '$path.week_number',
          'counting up from 1',
        );
      }
      final scheduled = JsonRead.maps(schedule[w]['days']);
      if (scheduled.length != days) {
        // A source file may really have uneven weeks.
        issues.add(
          AiValidationIssue(
            isImport
                ? AiIssueCode.importSourceIncomplete
                : AiIssueCode.programmeUnexpandable,
            path: '$path.days',
            expected: 'exactly days_per_week entries',
          ),
        );
      }
      final indexes = <Object?>{};
      for (var d = 0; d < scheduled.length; d++) {
        if (!indexes.add(scheduled[d]['day_index'])) {
          add(
            AiIssueCode.programmeUnexpandable,
            '$path.days[$d].day_index',
            'unique in the week',
          );
        }
        if (!keys.contains(scheduled[d]['template_key'])) {
          add(
            AiIssueCode.programmeUnexpandable,
            '$path.days[$d].template_key',
            'a key from workout_templates',
          );
        }
      }
    }

    if (_generationPath(context.operation) != null) {
      issues.addAll(_recovery(program, schedule, context, root));
    }

    final candidates = context.candidatesById;
    final rules = JsonRead.maps(program['progression_rules']);
    for (var i = 0; i < rules.length; i++) {
      final action = JsonRead.map(rules[i]['progression_action']);
      final upper = JsonRead.number(action['upper_body_increment_kg']) ?? 0;
      final lower = JsonRead.number(action['lower_body_increment_kg']) ?? 0;
      if (!isImport &&
          (upper > _maxUpperIncrementKg || lower > _maxLowerIncrementKg)) {
        add(
          AiIssueCode.progressionTooSteep,
          '$root.progression_rules[$i].progression_action',
          'at most $_maxUpperIncrementKg kg upper and '
              '$_maxLowerIncrementKg kg lower body per week',
        );
      }
      final target = JsonRead.map(rules[i]['applies_to']);
      final path = '$root.progression_rules[$i].applies_to';
      if (!JsonRead.strings(target['template_keys']).every(keys.contains)) {
        add(
          AiIssueCode.programmeUnexpandable,
          '$path.template_keys',
          'keys from workout_templates',
        );
      }
      final ids = target['exercise_ids'];
      if (ids is List && ids.isNotEmpty) {
        if (isImport) {
          add(AiIssueCode.unknownExerciseId, '$path.exercise_ids', 'empty');
        } else {
          for (final id in ids) {
            final issue = _exerciseIds.checkId(
              id,
              candidates,
              '$path.exercise_ids',
            );
            if (issue != null) issues.add(issue);
          }
        }
      }
    }

    final overrides = JsonRead.maps(program['explicit_overrides']);
    for (var i = 0; i < overrides.length; i++) {
      final path = '$root.explicit_overrides[$i]';
      final hasSlot = schedule.any(
        (week) =>
            week['week_number'] == overrides[i]['week_number'] &&
            JsonRead.maps(
              week['days'],
            ).any((day) => day['day_index'] == overrides[i]['day_index']),
      );
      if (!hasSlot) {
        add(
          AiIssueCode.programmeUnexpandable,
          path,
          'a scheduled week and day',
        );
      }
      issues.addAll(
        _workouts.validate(
          JsonRead.maps(overrides[i]['exercises']),
          '$path.exercises',
          context,
          isImport: isImport,
          requiresWarmups: false,
        ),
      );
    }
    return issues;
  }

  /// Deloads and, for strength + hypertrophy plans, fatigue management. The
  /// beginner linear plan (Path A) has no planned deloads.
  List<AiValidationIssue> _recovery(
    Map<String, Object?> program,
    List<Map<String, Object?>> schedule,
    AiValidationContext context,
    String root,
  ) {
    final issues = <AiValidationIssue>[];
    final deloads = [for (final week in schedule) week['is_deload'] == true];
    final hasDeload = deloads.contains(true);
    if (context.operation != AiOperationId.programmeBeginnerPathA) {
      if (!hasDeload) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.programmeMissingDeload,
            path: '$root.weekly_schedule',
            expected: 'a week with is_deload true every 4-5 weeks',
          ),
        );
      } else if (program['periodisation_model'] != 'block' &&
          _longestBuild(deloads) > _maxWeeksWithoutDeload) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.programmeDeloadSpacing,
            path: '$root.weekly_schedule',
          ),
        );
      }
    }
    if (_hybridStyles.contains(program['training_style']) &&
        !hasDeload &&
        !_limitsFatigue(program, schedule)) {
      issues.add(
        AiValidationIssue(
          AiIssueCode.programmeFatigueUnmanaged,
          path: '$root.deload_rules',
          expected:
              'a deload week, volume reduction, RPE cap, taper or '
              'conservative progression',
        ),
      );
    }
    return issues;
  }

  static int _longestBuild(List<bool> deloads) {
    var longest = 0;
    var current = 0;
    for (final isDeload in deloads) {
      current = isDeload ? 0 : current + 1;
      if (current > longest) longest = current;
    }
    return longest;
  }

  static bool _limitsFatigue(
    Map<String, Object?> program,
    List<Map<String, Object?>> schedule,
  ) {
    final rules = JsonRead.map(program['deload_rules']);
    if (rules['volume_reduction_percent'] != null || rules['rpe_cap'] != null) {
      return true;
    }
    if (schedule.any((week) => week['week_emphasis'] == 'taper')) return true;
    return JsonRead.maps(
      program['progression_rules'],
    ).any((rule) => JsonRead.map(rule['trigger'])['target_rpe_max'] != null);
  }

  String? _generationPath(AiOperationId id) => switch (id) {
    AiOperationId.programmeGeneral => 'general',
    AiOperationId.programmeBeginnerPathA => 'beginner_path_a',
    AiOperationId.programmeBeginnerPathB => 'beginner_path_b',
    _ => null,
  };
}
