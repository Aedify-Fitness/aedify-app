import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/operations/ai_consent_type.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompts/prompt_template.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';

/// The single list of allowed AI operations and their routing.
class AiOperationRegistry {
  AiOperationRegistry._();

  static const _dailyLimits = AiCandidateLimits(60, 80);
  static const _programmeLimits = AiCandidateLimits(120, 180);
  static const _swapLimits = AiCandidateLimits(10, 25);
  static const _plateauLimits = AiCandidateLimits(40, 80);

  static const _programmeTypes = {AiResponseType.multiWeekProgram};
  static const _importTypes = {
    AiResponseType.externalProgramImport,
    AiResponseType.externalWorkoutImport,
  };
  static const _importSections = {
    InstructionSection.tone,
    InstructionSection.programmingRules,
    InstructionSection.structuredOutputRules,
  };
  static const _physiqueSections = {
    InstructionSection.tone,
    InstructionSection.structuredOutputRules,
  };

  static AiOperationSpec of(AiOperationId id) => switch (id) {
    AiOperationId.init => const AiOperationSpec(
      id: AiOperationId.init,
      template: PromptTemplate.init,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.liftLog,
        InstructionSection.programmingRules,
      },
      maxOutputTokens: AiOperationSpec.chatOutputTokens,
      timeout: AiOperationSpec.chatTimeout,
    ),
    AiOperationId.dailyWorkout => const AiOperationSpec(
      id: AiOperationId.dailyWorkout,
      template: PromptTemplate.dailyWorkout,
      responseTypes: {AiResponseType.dailyWorkout},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.liftLog,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.powerbuildingOnly,
      candidateLimits: _dailyLimits,
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.programmeGeneral => const AiOperationSpec(
      id: AiOperationId.programmeGeneral,
      template: PromptTemplate.programmeGeneral,
      responseTypes: _programmeTypes,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.liftLog,
        InstructionSection.referenceFiles,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.full,
      candidateLimits: _programmeLimits,
      requiresCandidates: true,
      seedsStrengthProgramme: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.programmeBeginnerChoice => const AiOperationSpec(
      id: AiOperationId.programmeBeginnerChoice,
      template: PromptTemplate.programmeBeginnerChoice,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.referenceFiles,
        InstructionSection.programmingRules,
      },
      referencePolicy: AiReferencePolicy.full,
      maxOutputTokens: AiOperationSpec.chatOutputTokens,
      timeout: AiOperationSpec.chatTimeout,
    ),
    AiOperationId.programmeBeginnerPathA => const AiOperationSpec(
      id: AiOperationId.programmeBeginnerPathA,
      template: PromptTemplate.programmeBeginnerPathA,
      responseTypes: _programmeTypes,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.referenceFiles,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.full,
      candidateLimits: _programmeLimits,
      requiresCandidates: true,
      seedsStrengthProgramme: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.programmeBeginnerPathB => const AiOperationSpec(
      id: AiOperationId.programmeBeginnerPathB,
      template: PromptTemplate.programmeBeginnerPathB,
      responseTypes: _programmeTypes,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.referenceFiles,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.full,
      candidateLimits: _programmeLimits,
      requiresCandidates: true,
      seedsStrengthProgramme: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.swapRecommendation => const AiOperationSpec(
      id: AiOperationId.swapRecommendation,
      template: PromptTemplate.swapRecommendation,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.liftLog,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
      },
      candidateLimits: _swapLimits,
      requiresCandidates: true,
      maxOutputTokens: AiOperationSpec.chatOutputTokens,
      timeout: AiOperationSpec.chatTimeout,
    ),
    // The user already picked the replacement, so the app supplies just that
    // exercise as the allowed ID instead of a ranked list.
    AiOperationId.swapApplyUpdate => const AiOperationSpec(
      id: AiOperationId.swapApplyUpdate,
      template: PromptTemplate.swapApplyUpdate,
      responseTypes: {AiResponseType.programUpdate},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    // Allowed IDs are the source week's exercises; there is no ranked list.
    AiOperationId.deloadWeek => const AiOperationSpec(
      id: AiOperationId.deloadWeek,
      template: PromptTemplate.deload,
      responseTypes: {AiResponseType.deloadWeek},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.liftLog,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.powerbuildingOnly,
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.plateauPlan => const AiOperationSpec(
      id: AiOperationId.plateauPlan,
      template: PromptTemplate.plateau,
      responseTypes: {AiResponseType.plateauPlan},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.workingWeights,
        InstructionSection.liftLog,
        InstructionSection.referenceFiles,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.full,
      candidateLimits: _plateauLimits,
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.chat => const AiOperationSpec(
      id: AiOperationId.chat,
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.identity,
        InstructionSection.athleteProfile,
        InstructionSection.liftLog,
        InstructionSection.referenceFiles,
        InstructionSection.programmingRules,
        InstructionSection.howToRespond,
      },
      referencePolicy: AiReferencePolicy.full,
      maxOutputTokens: AiOperationSpec.chatOutputTokens,
      timeout: AiOperationSpec.chatTimeout,
    ),
    AiOperationId.chatSaveWorkout => const AiOperationSpec(
      id: AiOperationId.chatSaveWorkout,
      template: PromptTemplate.chatSaveWorkout,
      responseTypes: {AiResponseType.chatSavedWorkout},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      candidateLimits: _dailyLimits,
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.chatSaveProgramme => const AiOperationSpec(
      id: AiOperationId.chatSaveProgramme,
      template: PromptTemplate.chatSaveProgramme,
      responseTypes: {AiResponseType.chatSavedProgramme},
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
      referencePolicy: AiReferencePolicy.powerbuildingOnly,
      candidateLimits: _programmeLimits,
      requiresCandidates: true,
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.importParse => const AiOperationSpec(
      id: AiOperationId.importParse,
      template: PromptTemplate.importParse,
      responseTypes: _importTypes,
      contextPolicy: AiContextPolicy.extractOnly,
      sections: _importSections,
      consents: {AiConsentType.byokTerms, AiConsentType.externalImport},
      repairOperation: AiOperationId.importRepair,
    ),
    AiOperationId.importRepair => const AiOperationSpec(
      id: AiOperationId.importRepair,
      template: PromptTemplate.importRepair,
      responseTypes: _importTypes,
      contextPolicy: AiContextPolicy.extractOnly,
      sections: _importSections,
      consents: {AiConsentType.byokTerms, AiConsentType.externalImport},
    ),
    AiOperationId.importExerciseMatch => const AiOperationSpec(
      id: AiOperationId.importExerciseMatch,
      template: PromptTemplate.importExerciseMatch,
      responseTypes: {AiResponseType.externalExerciseMatch},
      contextPolicy: AiContextPolicy.extractOnly,
      sections: {
        InstructionSection.tone,
        InstructionSection.candidateList,
        InstructionSection.structuredOutputRules,
      },
      requiresCandidates: true,
      consents: {AiConsentType.byokTerms, AiConsentType.externalImport},
      repairOperation: AiOperationId.structuredOutputRepair,
    ),
    AiOperationId.importImageParse => const AiOperationSpec(
      id: AiOperationId.importImageParse,
      template: PromptTemplate.importImageParse,
      responseTypes: _importTypes,
      contextPolicy: AiContextPolicy.extractOnly,
      sections: _importSections,
      requiresImages: true,
      consents: {AiConsentType.byokTerms, AiConsentType.imageImport},
      repairOperation: AiOperationId.importImageRepair,
    ),
    AiOperationId.importImageRepair => const AiOperationSpec(
      id: AiOperationId.importImageRepair,
      template: PromptTemplate.importImageRepair,
      responseTypes: _importTypes,
      contextPolicy: AiContextPolicy.extractOnly,
      sections: _importSections,
      consents: {AiConsentType.byokTerms, AiConsentType.imageImport},
    ),
    AiOperationId.physiqueAnalyze => const AiOperationSpec(
      id: AiOperationId.physiqueAnalyze,
      template: PromptTemplate.physiqueAnalyze,
      responseTypes: {AiResponseType.physiqueAnalysis},
      contextPolicy: AiContextPolicy.mediaOnly,
      sections: _physiqueSections,
      requiresImages: true,
      consents: {AiConsentType.byokTerms, AiConsentType.progressMedia},
      repairOperation: AiOperationId.physiqueRepair,
    ),
    AiOperationId.physiqueCompare => const AiOperationSpec(
      id: AiOperationId.physiqueCompare,
      template: PromptTemplate.physiqueCompare,
      responseTypes: {AiResponseType.physiqueAnalysis},
      contextPolicy: AiContextPolicy.mediaOnly,
      sections: _physiqueSections,
      requiresImages: true,
      consents: {AiConsentType.byokTerms, AiConsentType.progressMedia},
      repairOperation: AiOperationId.physiqueRepair,
    ),
    AiOperationId.physiqueRepair => const AiOperationSpec(
      id: AiOperationId.physiqueRepair,
      template: PromptTemplate.physiqueRepair,
      responseTypes: {AiResponseType.physiqueAnalysis},
      contextPolicy: AiContextPolicy.mediaOnly,
      sections: _physiqueSections,
      consents: {AiConsentType.byokTerms, AiConsentType.progressMedia},
    ),
    AiOperationId.structuredOutputRepair => const AiOperationSpec(
      id: AiOperationId.structuredOutputRepair,
      template: PromptTemplate.structuredOutputRepair,
      responseTypes: {
        AiResponseType.dailyWorkout,
        AiResponseType.chatSavedWorkout,
        AiResponseType.multiWeekProgram,
        AiResponseType.chatSavedProgramme,
        AiResponseType.programUpdate,
        AiResponseType.deloadWeek,
        AiResponseType.plateauPlan,
        AiResponseType.externalExerciseMatch,
      },
      contextPolicy: AiContextPolicy.athlete,
      sections: {
        InstructionSection.tone,
        InstructionSection.athleteProfile,
        InstructionSection.candidateList,
        InstructionSection.programmingRules,
        InstructionSection.structuredOutputRules,
      },
    ),
  };

  /// Looks an operation up by its stored key; null for anything unknown.
  static AiOperationSpec? lookup(String category, String subtype) {
    for (final id in AiOperationId.values) {
      if (id.category == category && id.subtype == subtype) return of(id);
    }
    return null;
  }

  /// Whether the app may start [id] itself. Repairs only follow a failure.
  static bool isUserStartable(AiOperationId id) => switch (id) {
    AiOperationId.structuredOutputRepair ||
    AiOperationId.importRepair ||
    AiOperationId.importImageRepair ||
    AiOperationId.physiqueRepair => false,
    _ => true,
  };
}
