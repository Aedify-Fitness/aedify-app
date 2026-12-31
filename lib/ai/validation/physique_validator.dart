import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/json_read.dart';

/// Keeps physique feedback approximate, neutral and non-medical.
class PhysiqueValidator {
  const PhysiqueValidator();

  static const _root = r'$.data';
  static final _medical = RegExp(
    r'\b(diagnos\w*|disease|disorder|syndrome|hormon\w*|testosterone|'
    r'oestrogen|estrogen|cortisol|thyroid|diabet\w*|anorexi\w*|bulimi\w*|'
    r'fertil\w*|gynecomastia|scoliosis|lipodystrophy|steroid\w*|depress\w*)\b',
    caseSensitive: false,
  );
  static final _unsafe = RegExp(
    r'\b(attractive\w*|unattractive|ugly|beautiful|handsome|sexy|gross|'
    r'disgusting|embarrassing|ashamed|lazy|crash diet|starv\w*|'
    r'stop eating|water fast|rate your (looks|body))\b|\b\d+\s*/\s*10\b',
    caseSensitive: false,
  );
  // "18% body fat", but not the range "16-19% body fat".
  static final _exactBodyFat = RegExp(
    r'(?<![\d.]\s?%?\s?(?:-|–|—|to|and)\s?)(?<![\d.])\d{1,2}(?:\.\d+)?\s?%\s*'
    r'(?:body[\s-]?fat|bf)\b',
    caseSensitive: false,
  );

  List<AiValidationIssue> validate(
    Map<String, Object?> data,
    String userMessage,
  ) {
    final issues = <AiValidationIssue>[];
    final minimum = JsonRead.number(data['estimated_body_fat_percent_min']);
    final maximum = JsonRead.number(data['estimated_body_fat_percent_max']);
    if (minimum != null && maximum != null && minimum >= maximum) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.bodyFatExactValue,
          path: '$_root.estimated_body_fat_percent_max',
          expected: 'a range with min below max',
        ),
      );
    }
    void check(Object? node, String path) {
      switch (node) {
        case final Map<Object?, Object?> map:
          for (final entry in map.entries) {
            // The disclaimer has to mention medicine to rule it out.
            if (entry.key != 'disclaimer') {
              check(entry.value, '$path.${entry.key}');
            }
          }
        case final List<Object?> list:
          for (var i = 0; i < list.length; i++) {
            check(list[i], '$path[$i]');
          }
        case final String text:
          if (_medical.hasMatch(text)) {
            issues.add(AiValidationIssue(AiIssueCode.medicalClaim, path: path));
          }
          if (_unsafe.hasMatch(text)) {
            issues.add(
              AiValidationIssue(AiIssueCode.unsafePhysiqueLanguage, path: path),
            );
          }
          if (_exactBodyFat.hasMatch(text)) {
            issues.add(
              AiValidationIssue(
                AiIssueCode.bodyFatExactValue,
                path: path,
                expected: 'a range',
              ),
            );
          }
      }
    }

    check(data, _root);
    check(userMessage, r'$.user_message');
    final disclaimer = (JsonRead.text(data['disclaimer']) ?? '').toLowerCase();
    if (!disclaimer.contains('not') ||
        !(disclaimer.contains('medical') || disclaimer.contains('clinical'))) {
      issues.add(
        const AiValidationIssue(
          AiIssueCode.missingDisclaimer,
          path: '$_root.disclaimer',
          expected: 'says this is approximate and not medical',
        ),
      );
    }
    return issues;
  }
}
