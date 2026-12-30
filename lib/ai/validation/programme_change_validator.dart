import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/workout_validator.dart';

/// Checks swaps, deload weeks and plateau plans against the user's programme.
class ProgrammeChangeValidator {
  const ProgrammeChangeValidator({
    WorkoutValidator workouts = const WorkoutValidator(),
  }) : _workouts = workouts;

  static const _deloadRpeCap = 6;

  final WorkoutValidator _workouts;

  List<AiValidationIssue> update(
    Map<String, Object?> value,
    AiValidationContext context,
  ) {
    const root = r'$.data.program_update';
    final expected = context.update;
    final issues = <AiValidationIssue>[];
    if (expected == null) {
      return const [
        AiValidationIssue(AiIssueCode.updateScopeMismatch, path: root),
      ];
    }
    void match(String field, Object wanted) {
      if (value[field] != wanted) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.updateScopeMismatch,
            path: '$root.$field',
            expected: '$wanted',
          ),
        );
      }
    }

    match('apply_to', expected.applyTo);
    match('original_exercise_id', expected.originalExerciseId);
    match('replacement_exercise_id', expected.replacementExerciseId);

    final updates = JsonRead.maps(value['updates']);
    final seen = <String>{};
    for (var i = 0; i < updates.length; i++) {
      final path = '$root.updates[$i]';
      final ref = JsonRead.text(updates[i]['occurrence_ref']) ?? '';
      if (!expected.occurrenceRefs.contains(ref) || !seen.add(ref)) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.unknownOccurrenceRef,
            path: '$path.occurrence_ref',
            expected: 'each app-provided ref once',
          ),
        );
      }
      final exercise = JsonRead.map(updates[i]['exercise']);
      if (exercise['exercise_id'] != expected.replacementExerciseId) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.updateScopeMismatch,
            path: '$path.exercise.exercise_id',
            expected: '${expected.replacementExerciseId}',
          ),
        );
      }
      // The rest of the workout is not in this answer, so a superset cannot
      // be checked here; only the replacement itself is.
      issues.addAll(
        _workouts
            .validate(
              [exercise],
              '$path.exercise',
              context,
              requiresWarmups: false,
            )
            .where((issue) => issue.code != AiIssueCode.malformedSuperset),
      );
    }
    if (seen.length < expected.occurrenceRefs.length) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.updateScopeMismatch,
          path: '$root.updates',
          expected: 'one update for every affected occurrence',
        ),
      );
    }
    return issues;
  }

  List<AiValidationIssue> deload(
    Map<String, Object?> value,
    AiValidationContext context,
  ) {
    const root = r'$.data.deload_week';
    final expected = context.deload;
    if (expected == null) {
      return const [
        AiValidationIssue(AiIssueCode.updateScopeMismatch, path: root),
      ];
    }
    final issues = <AiValidationIssue>[
      if (value['source_week_number'] != expected.sourceWeekNumber)
        AiValidationIssue(
          AiIssueCode.updateScopeMismatch,
          path: '$root.source_week_number',
          expected: '${expected.sourceWeekNumber}',
        ),
      if (value['target_week_number'] != expected.targetWeekNumber)
        AiValidationIssue(
          AiIssueCode.updateScopeMismatch,
          path: '$root.target_week_number',
          expected: '${expected.targetWeekNumber}',
        ),
    ];
    final used = <Object?>{};
    var workingSets = 0;
    final workouts = JsonRead.maps(value['workouts']);
    for (var i = 0; i < workouts.length; i++) {
      final path = '$root.workouts[$i].exercises';
      final exercises = JsonRead.maps(workouts[i]['exercises']);
      issues.addAll(
        _workouts.validate(exercises, path, context, requiresWarmups: false),
      );
      for (var e = 0; e < exercises.length; e++) {
        final id = exercises[e]['exercise_id'];
        used.add(id);
        final sourceWeight = expected.sourceMaxWeightKg[id];
        final sets = JsonRead.maps(exercises[e]['sets']);
        for (var s = 0; s < sets.length; s++) {
          final setPath = '$path[$e].sets[$s]';
          final effort = JsonRead.map(sets[s]['effort']);
          final rpe = JsonRead.number(effort['rpe_max']) ?? 0;
          if (rpe > _deloadRpeCap) {
            issues.add(
              AiValidationIssue(
                AiIssueCode.deloadNotReduced,
                path: '$setPath.effort.rpe_max',
                expected: 'at most $_deloadRpeCap',
              ),
            );
          }
          if (sets[s]['set_type'] != 'working') continue;
          workingSets++;
          final weight = JsonRead.number(
            JsonRead.map(sets[s]['weight'])['value_kg'],
          );
          if (weight != null &&
              sourceWeight != null &&
              sourceWeight > 0 &&
              weight >= sourceWeight) {
            issues.add(
              AiValidationIssue(
                AiIssueCode.deloadNotReduced,
                path: '$setPath.weight.value_kg',
                expected: 'about 20% below the source week',
              ),
            );
          }
        }
      }
    }
    if (workingSets >= expected.sourceWorkingSetCount) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.deloadNotReduced,
          path: '$root.workouts',
          expected: 'about 40% fewer working sets than the source week',
        ),
      );
    }
    if (!used.containsAll(context.candidatesById.keys)) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.deloadExerciseChanged,
          path: '$root.workouts',
          expected: 'the same exercises as the source week',
        ),
      );
    }
    return issues;
  }

  List<AiValidationIssue> plateau(
    Map<String, Object?> value,
    AiValidationContext context,
  ) {
    const root = r'$.data.plateau_plan';
    final target = context.plateauExerciseId;
    final issues = <AiValidationIssue>[];
    var includesTarget = false;
    final weeks = JsonRead.maps(value['weeks']);
    for (var w = 0; w < weeks.length; w++) {
      if (weeks[w]['week_number'] != w + 1) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.programmeUnexpandable,
            path: '$root.weeks[$w].week_number',
            expected: '${w + 1}',
          ),
        );
      }
      final sessions = JsonRead.maps(weeks[w]['sessions']);
      for (var s = 0; s < sessions.length; s++) {
        final exercises = JsonRead.maps(sessions[s]['exercises']);
        includesTarget =
            includesTarget ||
            exercises.any((item) => item['exercise_id'] == target);
        issues.addAll(
          _workouts.validate(
            exercises,
            '$root.weeks[$w].sessions[$s].exercises',
            context,
            requiresWarmups: exercises.any(
              (item) => item['exercise_id'] == target,
            ),
          ),
        );
      }
    }
    final reason = JsonRead.text(value['target_excluded_reason'])?.trim() ?? '';
    // The app knows whether the lift is still allowed; the answer does not.
    final isAllowed = context.candidatesById.containsKey(target);
    if (value['target_exercise_id'] != target ||
        (!includesTarget && (isAllowed || reason.isEmpty))) {
      issues.add(
        AiValidationIssue(
          AiIssueCode.plateauTargetMissing,
          path: root,
          expected: 'the plateaued exercise $target in the plan',
        ),
      );
    }
    return issues;
  }
}
