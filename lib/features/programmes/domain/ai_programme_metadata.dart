/// How an AI-generated program was made and is meant to progress. Kept when
/// the program is edited later. JSON fields hold rules only, never a prompt.
class AiProgrammeMetadata {
  const AiProgrammeMetadata({
    this.snapshotId,
    this.outputSchemaVersion,
    this.periodisationModel,
    this.trainingStyle,
    this.referenceStrategy,
    this.progressionRulesJson,
    this.deloadRulesJson,
    this.warmupPolicyJson,
    this.fatigueManagementJson,
  });

  final String? snapshotId;
  final int? outputSchemaVersion;
  final String? periodisationModel;
  final String? trainingStyle;
  final String? referenceStrategy;
  final String? progressionRulesJson;
  final String? deloadRulesJson;
  final String? warmupPolicyJson;
  final String? fatigueManagementJson;
}
