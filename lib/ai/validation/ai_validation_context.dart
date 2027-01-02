import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Local facts an answer is checked against. The app supplies all of them.
class AiValidationContext {
  const AiValidationContext({
    required this.operation,
    required this.expectedTypes,
    this.candidates = const [],
    this.isBeginner = false,
    this.goals = const {},
    this.usesPowerbuildingReference = false,
    this.allowsMaxTesting = false,
    this.weeksTotal,
    this.daysPerWeek,
    this.update,
    this.deload,
    this.plateauExerciseId,
    this.sourceText,
  });

  /// The operation the user started, also while a repair is checked.
  final AiOperationId operation;
  final Set<AiResponseType> expectedTypes;
  final List<AiCandidate> candidates;
  final bool isBeginner;
  final Set<GoalTag> goals;
  final bool usesPowerbuildingReference;

  /// The athlete is advanced, or asked for a test or a peak.
  final bool allowsMaxTesting;
  final int? weeksTotal;
  final int? daysPerWeek;
  final AiUpdateExpectation? update;
  final AiDeloadExpectation? deload;
  final int? plateauExerciseId;

  /// Extracted import text, used to spot copied excerpts. Memory only.
  final String? sourceText;

  Map<int, AiCandidate> get candidatesById => {
    for (final item in candidates) item.id: item,
  };
}

class AiUpdateExpectation {
  const AiUpdateExpectation({
    required this.applyTo,
    required this.originalExerciseId,
    required this.replacementExerciseId,
    required this.occurrenceRefs,
  });

  final String applyTo;
  final int originalExerciseId;
  final int replacementExerciseId;

  /// Every occurrence in scope; the answer must cover each exactly once.
  final Set<String> occurrenceRefs;
}

class AiDeloadExpectation {
  const AiDeloadExpectation({
    required this.sourceWeekNumber,
    required this.targetWeekNumber,
    required this.sourceWorkingSetCount,
    this.sourceMaxWeightKg = const {},
  });

  final int sourceWeekNumber;
  final int targetWeekNumber;
  final int sourceWorkingSetCount;

  /// Heaviest working weight per exercise in the source week.
  final Map<int, double> sourceMaxWeightKg;
}
