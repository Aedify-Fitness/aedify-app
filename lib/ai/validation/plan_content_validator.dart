import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Compares a generated plan with what its goal calls for. Everything here is
/// a note for the review screen: injuries, equipment or few training days can
/// be a good reason to differ.
class PlanContentValidator {
  const PlanContentValidator();

  static const _test = 'test';
  static const _cardio = 'cardio';
  static const _barbell = 'barbell';
  static const _conditioning = 'conditioning';
  static const _trainingBlocks = {'main', 'accessory'};
  static const _wantedPerWeek = 2;

  /// The beginner routine alternates two workouts; a third allows for a
  /// variation. More than that is a split.
  static const _maxPathAWorkouts = 3;

  static const _push = {'Chest', 'Shoulders'};
  static const _pull = {'Back'};
  static const _legs = {'Quads', 'Hamstrings', 'Glutes'};
  static const _majorMuscles = {..._push, ..._pull, ..._legs};

  List<AiValidationIssue> workout(
    Map<String, Object?> workout,
    AiValidationContext context,
  ) => [
    if (!context.allowsMaxTesting &&
        _hasTestSet(JsonRead.maps(workout['exercises'])))
      const AiValidationIssue(
        AiIssueCode.maxTestUnrequested,
        path: r'$.data.workout.exercises',
      ),
  ];

  List<AiValidationIssue> programme(
    Map<String, Object?> program,
    AiValidationContext context,
  ) {
    final candidates = context.candidatesById;
    final workouts = {
      for (final item in JsonRead.maps(program['workout_templates']))
        item['template_key']: JsonRead.maps(item['exercises']),
    };
    final weeks = JsonRead.maps(program['weekly_schedule']);
    final isPathA = context.operation == AiOperationId.programmeBeginnerPathA;
    // A deload week may leave work out on purpose.
    final buildingWeeks = [
      for (final week in weeks)
        if (week['is_deload'] != true)
          [
            for (final day in JsonRead.maps(week['days']))
              workouts[day['template_key']] ?? const <Map<String, Object?>>[],
          ],
    ];
    return [
      if (!context.allowsMaxTesting &&
          (weeks.any((week) => week['week_emphasis'] == _test) ||
              workouts.values.any(_hasTestSet) ||
              JsonRead.maps(
                program['explicit_overrides'],
              ).any((item) => _hasTestSet(JsonRead.maps(item['exercises'])))))
        const AiValidationIssue(
          AiIssueCode.maxTestUnrequested,
          path: r'$.data.program.weekly_schedule',
        ),
      if (context.goals.contains(GoalTag.loseWeight) &&
          buildingWeeks.any(
            (week) => !week.any((day) => _hasCardio(day, candidates)),
          ))
        const AiValidationIssue(
          AiIssueCode.programmeMissingCardio,
          path: r'$.data.program.workout_templates',
        ),
      if (!isPathA &&
          context.goals.contains(GoalTag.buildMuscle) &&
          buildingWeeks.any((week) => !_isFrequent(week, candidates)))
        const AiValidationIssue(
          AiIssueCode.programmeLowFrequency,
          path: r'$.data.program.weekly_schedule',
        ),
      if (isPathA && !_followsBeginnerRoutine(workouts.values, candidates))
        const AiValidationIssue(
          AiIssueCode.beginnerRoutineChanged,
          path: r'$.data.program.workout_templates',
        ),
    ];
  }

  static bool _hasTestSet(List<Map<String, Object?>> exercises) =>
      exercises.any(
        (item) => JsonRead.maps(
          item['sets'],
        ).any((set) => set['set_intent'] == _test),
      );

  static bool _hasCardio(
    List<Map<String, Object?>> exercises,
    Map<int, AiCandidate> candidates,
  ) => exercises.any(
    (item) =>
        item['block'] == _conditioning ||
        candidates[item['exercise_id']]?.modality == _cardio,
  );

  static bool _isFrequent(
    List<List<Map<String, Object?>>> week,
    Map<int, AiCandidate> candidates,
  ) {
    final days = [for (final day in week) _muscles(day, candidates)];
    return _majorMuscles.every(
      (muscle) =>
          days.where((day) => day.contains(muscle)).length >= _wantedPerWeek,
    );
  }

  /// The shape of the bundled beginner routine: a few full-body workouts, each
  /// with a push, a pull and a leg exercise, on barbells when there are any.
  static bool _followsBeginnerRoutine(
    Iterable<List<Map<String, Object?>>> workouts,
    Map<int, AiCandidate> candidates,
  ) {
    if (workouts.length > _maxPathAWorkouts) return false;
    final hasBarbell = candidates.values.any(
      (item) => item.isCompound && item.equipment == _barbell,
    );
    return workouts.every((exercises) {
      final muscles = _muscles(exercises, candidates);
      return [
            _push,
            _pull,
            _legs,
          ].every((group) => group.any(muscles.contains)) &&
          (!hasBarbell ||
              exercises.any(
                (item) =>
                    candidates[item['exercise_id']]?.equipment == _barbell,
              ));
    });
  }

  static Set<String> _muscles(
    List<Map<String, Object?>> exercises,
    Map<int, AiCandidate> candidates,
  ) => {
    for (final item in exercises)
      if (_trainingBlocks.contains(item['block']))
        ...?candidates[item['exercise_id']]?.muscleGroups,
  };
}
