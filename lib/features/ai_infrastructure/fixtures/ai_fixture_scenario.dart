import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_answers.dart';

/// Runs the real prompt, checks and repair flow against canned answers.
enum AiFixtureScenario {
  valid('Valid workout'),
  repaired('Invalid JSON, then repaired'),
  unrepairable('Invented exercise twice'),
  needsInput('Needs input'),
  refusal('Provider refusal'),
  rateLimited('Rate limited'),
  offline('Offline'),
  blockedModel('Unsupported model'),
  chat('Chat answer');

  const AiFixtureScenario(this.label);

  /// Developer-only label.
  final String label;

  AiErrorCode? get blockedBy => switch (this) {
    offline => AiErrorCode.offline,
    blockedModel => AiErrorCode.capabilityBlocked,
    _ => null,
  };

  FakeAiProvider provider() => FakeAiProvider(switch (this) {
    valid => [FakeAiReply(_workout)],
    repaired => [const FakeAiReply('{"schema_version": 1,'), _good],
    unrepairable => [_invented, _invented, _invented],
    needsInput => [
      FakeAiReply(
        AiFixtureAnswers.encode(
          AiFixtureAnswers.envelope(
            'needs_input',
            {
              'missing_fields': ['focus'],
            },
            status: 'needs_input',
            message: 'Which muscles do you want to train?',
          ),
        ),
      ),
    ],
    refusal => [const FakeAiReply.error(AiErrorCode.providerRefusal)],
    rateLimited => [const FakeAiReply.error(AiErrorCode.rateLimited)],
    offline || blockedModel => const [],
    chat => [const FakeAiReply('Rest two minutes between heavy sets.')],
  });

  static String get _workout =>
      AiFixtureAnswers.encode(AiFixtureAnswers.dailyWorkout());
  static FakeAiReply get _good => FakeAiReply(_workout);
  static FakeAiReply get _invented =>
      FakeAiReply(AiFixtureAnswers.inventedExercise());

  AiOperationRequest request() {
    final id = this == chat ? AiOperationId.chat : AiOperationId.dailyWorkout;
    return AiOperationRequest(
      id: id,
      load: () async => AiOperationInputs(
        prompt: PromptInputs(
          userMessage: this == chat ? 'How long should I rest?' : null,
          candidates: this == chat ? const [] : AiFixtureAnswers.candidates,
        ),
        validation: AiValidationContext(
          operation: id,
          expectedTypes: AiOperationRegistry.of(id).responseTypes,
          candidates: AiFixtureAnswers.candidates,
        ),
      ),
    );
  }
}
