import 'package:aedify/ai/schemas/ai_schema_registry.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';

/// Rejects answers written for a schema this build does not know.
class SchemaVersionValidator {
  const SchemaVersionValidator();

  AiValidationIssue? validate(Object? version) {
    const path = r'$.schema_version';
    if (version is! int) {
      return const AiValidationIssue(
        AiIssueCode.missingSchemaVersion,
        path: path,
        expected: '${AiSchemaRegistry.maximumVersion}',
      );
    }
    if (version < AiSchemaRegistry.minimumVersion ||
        version > AiSchemaRegistry.maximumVersion) {
      return const AiValidationIssue(
        AiIssueCode.unsupportedSchemaVersion,
        path: path,
        expected: '${AiSchemaRegistry.maximumVersion}',
      );
    }
    return null;
  }
}
