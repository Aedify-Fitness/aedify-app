import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';

/// Keeps powerbuilding metadata and sources out of beginner plans, and out of
/// any plan whose prompt did not include them.
class BeginnerPolicyValidator {
  const BeginnerPolicyValidator();

  static const _metadata = {
    'training_style',
    'programme_emphasis',
    'week_emphasis',
    'exercise_role',
    'set_intent',
  };

  List<AiValidationIssue> validate(
    Map<String, Object?> data,
    AiValidationContext context,
  ) {
    final issues = <AiValidationIssue>[];
    var removed = false;
    void visit(Object? node, String path) {
      switch (node) {
        case final Map<String, Object?> map:
          if (context.isBeginner) {
            for (final key in _metadata) {
              if (map.remove(key) != null) removed = true;
            }
          }
          for (final entry in map.entries) {
            visit(entry.value, '$path.${entry.key}');
          }
        case final List<Object?> list:
          for (var i = 0; i < list.length; i++) {
            visit(list[i], '$path[$i]');
          }
        case final String text:
          if (path.contains('reference_files_used') &&
              text.contains(ReferenceFile.powerbuilding.fileName) &&
              (context.isBeginner || !context.usesPowerbuildingReference)) {
            issues.add(
              AiValidationIssue(
                AiIssueCode.powerbuildingReferenceNotAllowed,
                path: path,
                expected: 'only reference files supplied in the request',
              ),
            );
          }
      }
    }

    visit(data, r'$.data');
    if (removed) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.beginnerMetadataRemoved,
          path: r'$.data',
        ),
      );
    }
    return issues;
  }
}
