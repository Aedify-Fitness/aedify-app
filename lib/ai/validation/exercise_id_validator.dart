import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';

/// Accepts only exercise IDs the app supplied, and shows the app's own name
/// for each one.
class ExerciseIdValidator {
  const ExerciseIdValidator();

  AiValidationIssue? checkId(
    Object? id,
    Map<int, AiCandidate> candidates,
    String path,
  ) => candidates.containsKey(id)
      ? null
      : AiValidationIssue(
          AiIssueCode.exerciseNotInCandidateList,
          path: path,
          expected: 'an id from the candidate list',
        );

  List<AiValidationIssue> validate(
    Map<String, Object?> exercise,
    Map<int, AiCandidate> candidates,
    String path, {
    required bool isImport,
  }) {
    final id = exercise['exercise_id'];
    if (isImport) {
      return [
        if (id != null)
          AiValidationIssue(
            AiIssueCode.unknownExerciseId,
            path: '$path.exercise_id',
            expected: 'null',
          ),
      ];
    }
    final issue = checkId(id, candidates, '$path.exercise_id');
    if (issue != null) return [issue];
    final local = candidates[id]!.name;
    final given = JsonRead.text(exercise['exercise_name']) ?? '';
    if (given.trim().toLowerCase() == local.toLowerCase()) return const [];
    exercise['exercise_name'] = local;
    return [
      AiValidationIssue(
        AiIssueCode.exerciseNameCorrected,
        path: '$path.exercise_name',
      ),
    ];
  }
}
