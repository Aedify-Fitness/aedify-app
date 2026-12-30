import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/ai/validation/ai_validation_result.dart';

/// How a finished run ended. None of these saves anything.
sealed class AiOperationOutcome {
  const AiOperationOutcome({this.snapshotId});

  /// Local traceability record, when one was written.
  final String? snapshotId;
}

/// Conversational text.
class AiTextOutcome extends AiOperationOutcome {
  const AiTextOutcome({
    required this.text,
    required this.isTruncated,
    super.snapshotId,
  });

  final String text;
  final bool isTruncated;
}

/// A checked draft for the user to review.
class AiReviewOutcome extends AiOperationOutcome {
  const AiReviewOutcome({
    required this.envelope,
    required this.warnings,
    required this.wasRepaired,
    super.snapshotId,
  });

  final AiEnvelope envelope;
  final List<AiValidationIssue> warnings;
  final bool wasRepaired;
}

/// The user must add something first. [message] is null when the app itself
/// found the gap and no call was made.
class AiNeedsInputOutcome extends AiOperationOutcome {
  const AiNeedsInputOutcome({
    required this.missingFields,
    this.message,
    super.snapshotId,
  });

  final List<String> missingFields;
  final String? message;
}

/// The model declined for a safety or scope reason.
class AiBlockedOutcome extends AiOperationOutcome {
  const AiBlockedOutcome({required this.message, super.snapshotId});

  final String message;
}

/// The answer failed local checks.
class AiInvalidOutcome extends AiOperationOutcome {
  const AiInvalidOutcome({
    required this.issues,
    required this.retry,
    super.snapshotId,
  });

  final List<AiValidationIssue> issues;

  /// Set when the user may pay for one more repair.
  final AiRepairTicket? retry;
}

/// Private state for a user-requested repair. Memory only.
class AiRepairTicket {
  const AiRepairTicket({
    required this.invalidJson,
    required this.errorsJson,
    required this.attempts,
  });

  final String invalidJson;
  final String errorsJson;
  final int attempts;

  @override
  String toString() => 'AiRepairTicket($attempts)';
}
