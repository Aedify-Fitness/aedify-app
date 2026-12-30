import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/exercise_id_validator.dart';
import 'package:aedify/ai/validation/json_read.dart';
import 'package:aedify/ai/validation/programme_validator.dart';
import 'package:aedify/ai/validation/workout_validator.dart';

/// Checks import drafts and exercise-match answers. Drafts always go to the
/// user for review, whatever the answer claims.
class ImportValidator {
  const ImportValidator({
    WorkoutValidator workouts = const WorkoutValidator(),
    ProgrammeValidator programmes = const ProgrammeValidator(),
    ExerciseIdValidator exerciseIds = const ExerciseIdValidator(),
  }) : _workouts = workouts,
       _programmes = programmes,
       _exerciseIds = exerciseIds;

  final WorkoutValidator _workouts;
  final ProgrammeValidator _programmes;
  final ExerciseIdValidator _exerciseIds;

  static const _unclearUnits = {'unknown', 'mixed'};

  List<AiValidationIssue> draft(
    Map<String, Object?> data,
    AiValidationContext context,
  ) {
    data['needs_user_review'] = true;
    final program = data['program'];
    final issues = <AiValidationIssue>[
      if (program is Map<String, Object?>)
        ..._programmes.validate(program, context, isImport: true)
      else
        ..._workouts.validate(
          JsonRead.maps(JsonRead.map(data['workout'])['exercises']),
          r'$.data.workout.exercises',
          context,
          isImport: true,
        ),
      ...matches(data, context),
    ];
    final summary = JsonRead.map(data['import_summary']);
    if (_unclearUnits.contains(summary['detected_units']) &&
        _hasWeight(program ?? data['workout'])) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.importUnitsAmbiguous,
          path: r'$.data.import_summary.detected_units',
          expected: 'null value_kg while units are unclear',
        ),
      );
    }
    if (context.operation == AiOperationId.importImageParse &&
        summary['confidence'] == 'low' &&
        JsonRead.strings(summary['missing_or_unclear_items']).isEmpty) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.imageUnreadableNotReported,
          path: r'$.data.import_summary.missing_or_unclear_items',
          expected: 'what could not be read',
        ),
      );
    }
    return issues;
  }

  List<AiValidationIssue> matches(
    Map<String, Object?> data,
    AiValidationContext context,
  ) {
    const root = r'$.data.exercise_resolution';
    final resolution = JsonRead.map(data['exercise_resolution']);
    final candidates = context.candidatesById;
    final issues = <AiValidationIssue>[];

    final matched = JsonRead.maps(resolution['matched']);
    for (var i = 0; i < matched.length; i++) {
      final path = '$root.matched[$i]';
      final id = matched[i]['matched_exercise_id'];
      final issue = _exerciseIds.checkId(
        id,
        candidates,
        '$path.matched_exercise_id',
      );
      if (issue != null) {
        issues.add(issue);
        continue;
      }
      matched[i]['matched_exercise_name'] = candidates[id]!.name;
      if (matched[i]['confidence'] != 'high' &&
          matched[i]['requires_user_confirmation'] != true) {
        matched[i]['requires_user_confirmation'] = true;
        issues.add(
          AiValidationIssue(AiIssueCode.matchNeedsConfirmation, path: path),
        );
      }
    }
    final ambiguous = JsonRead.maps(resolution['ambiguous']);
    for (var i = 0; i < ambiguous.length; i++) {
      final options = JsonRead.maps(ambiguous[i]['candidate_matches']);
      for (var m = 0; m < options.length; m++) {
        final issue = _exerciseIds.checkId(
          options[m]['exercise_id'],
          candidates,
          '$root.ambiguous[$i].candidate_matches[$m].exercise_id',
        );
        if (issue != null) {
          issues.add(issue);
        } else {
          options[m]['exercise_name'] =
              candidates[options[m]['exercise_id']]!.name;
        }
      }
    }
    if (ambiguous.isNotEmpty ||
        JsonRead.maps(resolution['unmatched']).isNotEmpty) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.importExerciseUnresolved,
          path: root,
        ),
      );
    }
    return issues;
  }

  bool _hasWeight(Object? node) => switch (node) {
    final Map<Object?, Object?> map => map.entries.any(
      (entry) =>
          (entry.key == 'value_kg' && entry.value != null) ||
          _hasWeight(entry.value),
    ),
    final List<Object?> list => list.any(_hasWeight),
    _ => false,
  };
}
