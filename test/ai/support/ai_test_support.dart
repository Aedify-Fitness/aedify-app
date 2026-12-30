import 'dart:convert';
import 'dart:typed_data';

import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/instruction_set/instruction_set_repository.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_builder.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/prompt_builder/prompt_variables.dart';
import 'package:aedify/ai/reference/reference_file_loader.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

class AiTestSupport {
  AiTestSupport._();

  static const profileMarker = 'PROFILE_MARKER';
  static const logMarker = 'LOG_MARKER';

  static PromptBuilder promptBuilder() => PromptBuilder(
    instructions: InstructionSetRepository(),
    references: ReferenceFileLoader(),
  );

  static final image = AiPromptImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    mimeType: 'image/jpeg',
  );

  static PromptInputs inputsFor(
    AiOperationId id, {
    bool isBeginner = false,
    Set<GoalTag> goals = const {GoalTag.buildMuscle},
    List<AiCandidate> candidates = AiFixtureAnswers.candidates,
  }) {
    final spec = AiOperationRegistry.of(id);
    return PromptInputs(
      values: {
        for (final name in PromptVariables.requiredFor(id)) name: 'value',
        if (spec.contextPolicy == AiContextPolicy.athlete) ...{
          'profile.name': profileMarker,
          'lift_log.recent_slice': logMarker,
          'lift_log.window_weeks': '4',
        },
      },
      userMessage: spec.template == null ? 'How do I rest?' : null,
      images: spec.requiresImages ? [image] : const [],
      candidates: spec.requiresCandidates ? candidates : const [],
      isBeginner: isBeginner,
      goals: goals,
    );
  }

  static AiValidationContext context(
    AiOperationId id, {
    bool isBeginner = false,
    Set<GoalTag> goals = const {GoalTag.buildMuscle},
    AiUpdateExpectation? update,
    AiDeloadExpectation? deload,
    int? plateauExerciseId,
    String? sourceText,
    int? weeksTotal,
  }) => AiValidationContext(
    operation: id,
    expectedTypes: AiOperationRegistry.of(id).responseTypes,
    candidates: AiFixtureAnswers.candidates,
    isBeginner: isBeginner,
    goals: goals,
    update: update,
    deload: deload,
    plateauExerciseId: plateauExerciseId,
    sourceText: sourceText,
    weeksTotal: weeksTotal,
  );

  static Map<String, Object?> copy(Map<String, Object?> value) =>
      jsonDecode(jsonEncode(value)) as Map<String, Object?>;

  static String allText(AiPrompt prompt) => [
    prompt.system,
    for (final message in prompt.messages) message.text,
  ].join('\n');
}
