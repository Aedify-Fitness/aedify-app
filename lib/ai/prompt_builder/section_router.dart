import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/instruction_set/instruction_set.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';

/// Chooses which instruction sections one prompt carries.
class SectionRouter {
  const SectionRouter();

  static const _powerbuildingRules =
      'Powerbuilding / strength + hypertrophy reference use';
  static const _importRules = {'Warm-up and working sets', 'Supersets'};

  /// [contextPolicy] is the originating flow's policy, so a repair never adds
  /// personal data the first call did not have.
  List<InstructionSection> route(
    AiOperationSpec spec, {
    required AiContextPolicy contextPolicy,
    required bool hasReferences,
  }) => [
    for (final section in InstructionSection.values)
      if (_includes(spec, section, contextPolicy, hasReferences)) section,
  ];

  bool _includes(
    AiOperationSpec spec,
    InstructionSection section,
    AiContextPolicy contextPolicy,
    bool hasReferences,
  ) {
    final personal =
        section == InstructionSection.athleteProfile ||
        section == InstructionSection.workingWeights ||
        section == InstructionSection.liftLog;
    if (personal && contextPolicy != AiContextPolicy.athlete) return false;
    if (section == InstructionSection.referenceFiles &&
        (spec.id == AiOperationId.dailyWorkout ||
            spec.id == AiOperationId.deloadWeek)) {
      return hasReferences;
    }
    return spec.sections.contains(section);
  }

  String text(
    InstructionSet instructions,
    InstructionSection section, {
    required AiContextPolicy contextPolicy,
    required bool isBeginner,
  }) {
    final text = instructions.section(section);
    if (section != InstructionSection.programmingRules) return text;
    if (contextPolicy == AiContextPolicy.extractOnly) {
      return InstructionSet.onlySubsections(text, _importRules);
    }
    return isBeginner
        ? InstructionSet.withoutSubsection(text, _powerbuildingRules)
        : text;
  }
}
