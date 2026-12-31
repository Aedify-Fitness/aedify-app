import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';

/// Checks superset grouping across one workout.
class SupersetValidator {
  const SupersetValidator();

  static const superset = 'superset';

  List<AiValidationIssue> validate(
    List<Map<String, Object?>> exercises,
    String path, {
    required bool isBeginner,
    required bool isImport,
  }) {
    final issues = <AiValidationIssue>[];
    final groups = <String, List<int>>{};
    for (var i = 0; i < exercises.length; i++) {
      final group = JsonRead.map(exercises[i]['execution_group']);
      if (group['mode'] != superset) continue;
      final itemPath = '$path[$i].execution_group';
      if (isBeginner && !isImport) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.beginnerSuperset,
            path: itemPath,
            expected: 'single',
          ),
        );
        continue;
      }
      final key = JsonRead.text(group['group_key'])?.trim() ?? '';
      if (key.isEmpty) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.malformedSuperset,
            path: itemPath,
            expected: 'a group_key',
          ),
        );
        continue;
      }
      groups.putIfAbsent(key, () => []).add(i);
      if (exercises[i]['exercise_role'] == 'primary') {
        issues.add(
          AiValidationIssue(AiIssueCode.primaryLiftInSuperset, path: itemPath),
        );
      }
    }
    for (final members in groups.values) {
      final groupPath = '$path[${members.first}].execution_group';
      if (members.length < 2) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.malformedSuperset,
            path: groupPath,
            expected: 'at least 2 exercises',
          ),
        );
        continue;
      }
      if (members.last - members.first != members.length - 1) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.malformedSuperset,
            path: groupPath,
            expected: 'grouped exercises next to each other',
          ),
        );
      }
      final counts = {
        for (final index in members)
          JsonRead.maps(
            exercises[index]['sets'],
          ).where((set) => set['set_type'] == 'working').length,
      };
      // Imports keep the source layout; AI supersets must match.
      if (!isImport && counts.length > 1) {
        issues.add(
          AiValidationIssue(
            AiIssueCode.malformedSuperset,
            path: groupPath,
            expected: 'equal working-set counts',
          ),
        );
      }
    }
    return issues;
  }
}
