import 'package:aedify/ai/validation/ai_validation_issue.dart';

/// Finds invented local IDs, prompt text, reasoning and copied source text.
///
/// Runs on the raw answer, before unlisted fields are removed.
class ContentLeakValidator {
  const ContentLeakValidator();

  static const _idKeys = {
    'id',
    'uuid',
    'local_id',
    'local_ref',
    'database_id',
    'program_id',
    'programme_id',
    'workout_id',
    'saved_workout_id',
    'template_id',
    'set_id',
    'session_id',
  };
  static const _leakKeys = {
    'reasoning',
    'thinking',
    'chain_of_thought',
    'analysis_steps',
    'prompt',
    'system_prompt',
    'raw_response',
    'raw_prompt',
    'instructions_received',
  };
  static const _sourceKeys = {
    'source_excerpt',
    'source_text',
    'raw_text',
    'source_file_excerpt',
    'source_image_excerpt',
    'extracted_text',
  };
  static const _leakPhrases = [
    'STRUCTURED-OUTPUT SCHEMA',
    'STRUCTURED OUTPUT RULES',
    'CANDIDATE EXERCISES',
    'ATHLETE PROFILE',
    '<thinking>',
    '{{',
  ];

  /// Longest run of import text one field may repeat.
  static const maxCopiedCharacters = 240;

  List<AiValidationIssue> validate(Object? value, {String? sourceText}) {
    final issues = <AiValidationIssue>[];
    final source = sourceText == null ? null : _normalize(sourceText);
    void visit(Object? node, String path) {
      switch (node) {
        case final Map<Object?, Object?> map:
          for (final entry in map.entries) {
            final key = '${entry.key}'.toLowerCase();
            // The key itself comes from the answer, so report the parent.
            if (_idKeys.contains(key)) {
              issues.add(
                AiValidationIssue(AiIssueCode.localIdNotAllowed, path: path),
              );
            } else if (_leakKeys.contains(key)) {
              issues.add(
                AiValidationIssue(
                  AiIssueCode.promptOrReasoningLeak,
                  path: path,
                ),
              );
            } else if (_sourceKeys.contains(key)) {
              issues.add(
                AiValidationIssue(AiIssueCode.sourceTextPersisted, path: path),
              );
            }
            visit(entry.value, '$path.*');
          }
        case final List<Object?> list:
          for (var i = 0; i < list.length; i++) {
            visit(list[i], '$path[$i]');
          }
        case final String text:
          if (_leakPhrases.any(text.contains)) {
            issues.add(
              AiValidationIssue(AiIssueCode.promptOrReasoningLeak, path: path),
            );
          }
          if (source != null && text.length > maxCopiedCharacters) {
            final copied = _normalize(text);
            if (copied.length > maxCopiedCharacters &&
                source.contains(copied.substring(0, maxCopiedCharacters))) {
              issues.add(
                AiValidationIssue(AiIssueCode.sourceTextPersisted, path: path),
              );
            }
          }
      }
    }

    visit(value, r'$');
    return issues;
  }

  static String _normalize(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();
}
