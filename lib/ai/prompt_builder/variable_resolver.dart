import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/prompt_builder/prompt_variables.dart';

/// Replaces `{{namespace.field}}` placeholders in one pass.
///
/// A single pass matters: braces inside user text are never expanded.
class VariableResolver {
  const VariableResolver();

  static final _placeholder = RegExp(r'\{\{\s*([a-z0-9_]+\.[a-z0-9_]+)\s*\}\}');

  Set<String> placeholdersIn(String template) => {
    for (final match in _placeholder.allMatches(template)) match[1]!,
  };

  String resolve(String template, Map<String, String?> values) {
    final rest = template.replaceAll(_placeholder, '');
    if (rest.contains('{{') || rest.contains('}}')) {
      throw const AiFailure(AiErrorCode.unknown, detail: 'bad_placeholder');
    }
    return template.replaceAllMapped(_placeholder, (match) {
      final name = match[1]!;
      if (!PromptVariables.isKnown(name)) {
        throw AiFailure(AiErrorCode.unknown, detail: 'no_resolver:$name');
      }
      final value = values[name]?.trim() ?? '';
      return value.isEmpty ? PromptVariables.notProvided : value;
    });
  }
}
