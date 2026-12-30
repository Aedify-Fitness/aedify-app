import 'dart:convert';

import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/schemas/ai_schemas.dart';

/// Looks up the schema for a response type.
class AiSchemaRegistry {
  AiSchemaRegistry._();

  static const minimumVersion = AiSchemas.version;
  static const maximumVersion = AiSchemas.version;

  static final _promptTexts = <AiResponseType, String>{};

  static Map<String, Object?> schemaFor(AiResponseType type) => switch (type) {
    AiResponseType.dailyWorkout => AiSchemas.dailyWorkout,
    AiResponseType.chatSavedWorkout => AiSchemas.chatSavedWorkout,
    AiResponseType.multiWeekProgram => AiSchemas.multiWeekProgram,
    AiResponseType.chatSavedProgramme => AiSchemas.chatSavedProgramme,
    AiResponseType.programUpdate => AiSchemas.programUpdate,
    AiResponseType.deloadWeek => AiSchemas.deloadWeek,
    AiResponseType.plateauPlan => AiSchemas.plateauPlan,
    AiResponseType.externalProgramImport => AiSchemas.externalProgramImport,
    AiResponseType.externalWorkoutImport => AiSchemas.externalWorkoutImport,
    AiResponseType.externalExerciseMatch => AiSchemas.externalExerciseMatch,
    AiResponseType.physiqueAnalysis => AiSchemas.physiqueAnalysis,
    AiResponseType.needsInput => AiSchemas.needsInput,
    AiResponseType.blocked => AiSchemas.blocked,
  };

  /// Compact JSON for a prompt.
  static String promptText(AiResponseType type) =>
      _promptTexts[type] ??= jsonEncode(schemaFor(type));
}
