import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/exercise_id_validator.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/superset_validator.dart';
import 'package:aedify/ai/validation/warmup_rule_validator.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Checks the exercises of one workout, whatever response carries them.
class WorkoutValidator {
  const WorkoutValidator({
    ExerciseIdValidator exerciseIds = const ExerciseIdValidator(),
    SupersetValidator supersets = const SupersetValidator(),
    WarmupRuleValidator warmups = const WarmupRuleValidator(),
  }) : _exerciseIds = exerciseIds,
       _supersets = supersets,
       _warmups = warmups;

  final ExerciseIdValidator _exerciseIds;
  final SupersetValidator _supersets;
  final WarmupRuleValidator _warmups;

  static const _trainingBlocks = {'main', 'accessory'};

  /// Shortest rest between working sets outside a superset. Shorter rests are
  /// raised to this when the draft is built.
  static const minimumRestSeconds = 30;

  List<AiValidationIssue> validate(
    List<Map<String, Object?>> exercises,
    String path,
    AiValidationContext context, {
    bool isImport = false,
    bool requiresWarmups = true,
  }) {
    final issues = <AiValidationIssue>[];
    final candidates = context.candidatesById;
    var seenMainLift = false;
    for (var i = 0; i < exercises.length; i++) {
      final exercise = exercises[i];
      final itemPath = '$path[$i]';
      if (JsonRead.integer(exercise['order_index']) != i + 1) {
        // Order is the list order; keep the app's own numbering.
        exercise['order_index'] = i + 1;
      }
      issues.addAll(
        _exerciseIds.validate(
          exercise,
          candidates,
          itemPath,
          isImport: isImport,
        ),
      );
      final sets = JsonRead.maps(exercise['sets']);
      issues.addAll(_sets(sets, '$itemPath.sets', isImport: isImport));

      final isTraining = _trainingBlocks.contains(exercise['block']);
      final hasWorking = sets.any((set) => set['set_type'] == 'working');
      if (isTraining && !hasWorking && !isImport) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.missingWorkingSet,
            path: '$itemPath.sets',
            expected: 'at least 1 working set',
          ),
        );
      }

      final isSingle =
          JsonRead.map(exercise['execution_group'])['mode'] !=
          SupersetValidator.superset;
      if (isTraining &&
          isSingle &&
          !isImport &&
          sets.any(
            (set) =>
                set['set_type'] == 'working' &&
                (JsonRead.integer(set['rest_seconds']) ?? minimumRestSeconds) <
                    minimumRestSeconds,
          )) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.restBelowMinimum,
            path: '$itemPath.sets',
            expected: 'at least $minimumRestSeconds seconds',
          ),
        );
      }

      final candidate = candidates[exercise['exercise_id']];
      final isLoadedMain =
          exercise['block'] == 'main' &&
          candidate != null &&
          candidate.isCompound &&
          candidate.isLoaded;
      final role = exercise['exercise_role'];
      final isPrimary =
          isLoadedMain &&
          (role == 'primary' || (role == null && !seenMainLift));
      seenMainLift = seenMainLift || isLoadedMain;
      issues.addAll(
        _warmups.validate(
          sets,
          '$itemPath.sets',
          isImport: isImport,
          requiresWarmup:
              requiresWarmups &&
              !isImport &&
              !context.isBeginner &&
              context.goals.contains(GoalTag.increaseStrength) &&
              isPrimary &&
              sets.any(_hasLoad),
        ),
      );
    }
    issues.addAll(
      _supersets.validate(
        exercises,
        path,
        isBeginner: context.isBeginner,
        isImport: isImport,
      ),
    );
    return issues;
  }

  static bool _hasLoad(Map<String, Object?> set) {
    final weight = JsonRead.map(set['weight']);
    return set['set_type'] == 'working' &&
        switch (weight['type']) {
          'absolute' => weight['value_kg'] != null,
          'percent_1rm' => weight['percent_1rm'] != null,
          _ => false,
        };
  }

  List<AiValidationIssue> _sets(
    List<Map<String, Object?>> sets,
    String path, {
    required bool isImport,
  }) {
    final issues = <AiValidationIssue>[];
    void add(AiIssueCode code, String itemPath, String expected) =>
        issues.add(AiValidationIssue(code, path: itemPath, expected: expected));
    for (var i = 0; i < sets.length; i++) {
      final set = sets[i];
      final itemPath = '$path[$i]';
      if (set['set_index'] != i + 1) {
        add(
          AiIssueCode.invalidSetOrder,
          '$itemPath.set_index',
          'counting up from 1',
        );
      }
      final reps = JsonRead.map(set['reps']);
      final minimum = JsonRead.integer(reps['reps_min']);
      final maximum = JsonRead.integer(reps['reps_max']);
      final distance = JsonRead.number(reps['distance_meters']) ?? 0;
      if (minimum == null &&
          reps['duration_seconds'] == null &&
          distance <= 0) {
        issues.add(
          AiValidationIssue(
            isImport
                ? AiIssueCode.importSourceIncomplete
                : AiIssueCode.missingRepTarget,
            path: '$itemPath.reps',
            expected: 'reps_min, duration_seconds or distance_meters',
          ),
        );
      }
      if (minimum != null && maximum != null && maximum < minimum) {
        add(AiIssueCode.invalidRange, '$itemPath.reps', 'reps_min <= reps_max');
      }
      final effort = JsonRead.map(set['effort']);
      final rpeMin = JsonRead.number(effort['rpe_min']);
      final rpeMax = JsonRead.number(effort['rpe_max']);
      if (rpeMin != null && rpeMax != null && rpeMax < rpeMin) {
        add(AiIssueCode.invalidRange, '$itemPath.effort', 'rpe_min <= rpe_max');
      }
      final weight = JsonRead.map(set['weight']);
      final missing = switch (weight['type']) {
        'absolute' => weight['value_kg'] == null,
        'percent_1rm' => (JsonRead.number(weight['percent_1rm']) ?? 0) <= 0,
        _ => false,
      };
      if (missing) {
        issues.add(
          AiValidationIssue(
            isImport
                ? AiIssueCode.importSourceIncomplete
                : AiIssueCode.invalidWeight,
            path: '$itemPath.weight',
            expected: 'a value that matches the weight type',
          ),
        );
      }
    }
    return issues;
  }
}
