import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/prompts/prompt_template.dart';

/// Parsed instruction set: section text and per-call templates.
///
/// Parsing is strict. A missing heading or template throws, so a changed file
/// can never silently drop a safety rule.
class InstructionSet {
  const InstructionSet._({
    required Map<InstructionSection, String> sections,
    required Map<PromptTemplate, String> templates,
  }) : _sections = sections,
       _templates = templates;

  final Map<InstructionSection, String> _sections;
  final Map<PromptTemplate, String> _templates;

  static const _sectionPrefix = '## Section: ';
  static const _templatePrefix = '### ';
  static const _fence = '```';
  static const _rule = '---';

  factory InstructionSet.parse(String markdown) {
    final lines = markdown.replaceAll('\r\n', '\n').split('\n');
    return InstructionSet._(
      sections: {
        for (final section in InstructionSection.values)
          section: _section(lines, section.heading),
      },
      templates: {
        for (final template in PromptTemplate.values)
          template: _template(lines, template.heading),
      },
    );
  }

  String section(InstructionSection section) => _sections[section]!;

  String template(PromptTemplate template) => _templates[template]!;

  /// [section] text without the `###` subsection titled [heading].
  static String withoutSubsection(String text, String heading) {
    final output = <String>[];
    var skipping = false;
    for (final line in text.split('\n')) {
      if (line.startsWith('### ')) skipping = line.substring(4) == heading;
      if (!skipping) output.add(line);
    }
    return output.join('\n').trim();
  }

  /// Only the `###` subsections titled in [headings], in document order.
  static String onlySubsections(String text, Set<String> headings) {
    final output = <String>[];
    var keeping = false;
    for (final line in text.split('\n')) {
      if (line.startsWith('### ')) {
        keeping = headings.contains(line.substring(4));
      }
      if (keeping) output.add(line);
    }
    return output.join('\n').trim();
  }

  static String _section(List<String> lines, String heading) {
    final start = lines.indexOf('$_sectionPrefix$heading');
    if (start < 0) throw FormatException('Missing section', heading);
    final body = <String>[];
    var inFence = false;
    for (var i = start + 1; i < lines.length; i++) {
      final line = lines[i];
      if (line.startsWith(_fence)) inFence = !inFence;
      if (!inFence && line.startsWith('## ')) break;
      body.add(line);
    }
    // The first line only says where the section is used.
    if (body.isNotEmpty && body.first.startsWith('*(')) body.removeAt(0);
    while (body.isNotEmpty &&
        (body.last.trim().isEmpty || body.last == _rule)) {
      body.removeLast();
    }
    final text = body.join('\n').trim();
    if (text.isEmpty) throw FormatException('Empty section', heading);
    return text;
  }

  static String _template(List<String> lines, String heading) {
    final start = lines.indexOf('$_templatePrefix$heading');
    if (start < 0) throw FormatException('Missing template', heading);
    final open = lines.indexOf('${_fence}text', start);
    final next = lines.indexWhere(
      (line) => line.startsWith(_templatePrefix),
      start + 1,
    );
    if (open < 0 || (next >= 0 && open > next)) {
      throw FormatException('Missing template body', heading);
    }
    final close = lines.indexOf(_fence, open);
    if (close < 0) throw FormatException('Unclosed template', heading);
    return lines.sublist(open + 1, close).join('\n').trim();
  }
}
