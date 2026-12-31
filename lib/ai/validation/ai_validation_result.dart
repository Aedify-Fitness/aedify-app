import 'dart:convert';

import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';

enum AiValidationStatus {
  valid,
  validWithWarnings,
  repairableInvalid,
  blockedInvalid,
}

/// A checked answer. Only fields the schema lists remain in [data].
class AiEnvelope {
  const AiEnvelope({
    required this.schemaVersion,
    required this.responseType,
    required this.status,
    required this.userMessage,
    required this.data,
  });

  final int schemaVersion;
  final AiResponseType responseType;
  final AiResponseStatus status;
  final String userMessage;
  final Map<String, Object?> data;

  List<String> get missingFields =>
      (data['missing_fields'] as List<Object?>?)
          ?.whereType<String>()
          .toList() ??
      const [];

  @override
  String toString() => 'AiEnvelope(${responseType.code})';
}

class AiValidationResult {
  const AiValidationResult({required this.issues, this.envelope});

  final List<AiValidationIssue> issues;

  /// Set only when the answer is usable.
  final AiEnvelope? envelope;

  AiValidationStatus get status {
    final errors = issues.where((issue) => !issue.code.isWarning);
    if (errors.any((issue) => !issue.code.isRepairable)) {
      return AiValidationStatus.blockedInvalid;
    }
    if (errors.isNotEmpty) return AiValidationStatus.repairableInvalid;
    return issues.isEmpty
        ? AiValidationStatus.valid
        : AiValidationStatus.validWithWarnings;
  }

  bool get isUsable =>
      status == AiValidationStatus.valid ||
      status == AiValidationStatus.validWithWarnings;

  bool get isRepairable => status == AiValidationStatus.repairableInvalid;

  /// Distinct codes, safe to store and log.
  List<String> get codes =>
      {for (final issue in issues) issue.code.code}.toList();

  /// Error list for a repair prompt. Holds paths and rules, not values.
  String get errorsJson => jsonEncode([
    for (final issue in issues)
      if (!issue.code.isWarning) issue.toJson(),
  ]);
}
