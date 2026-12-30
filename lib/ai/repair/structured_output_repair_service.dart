import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_builder.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/validation/ai_validation_result.dart';

/// Decides when a repair may run and builds its prompt.
class StructuredOutputRepairService {
  const StructuredOutputRepairService(this._prompts);

  /// One automatic attempt, then one more only if the user asks.
  static const maxAutomaticAttempts = 1;
  static const maxAttempts = 2;

  final PromptBuilder _prompts;

  bool canRepair(
    AiOperationSpec origin,
    AiValidationResult result, {
    required int attempts,
    required bool isUserRequested,
  }) =>
      origin.repairOperation != null &&
      result.isRepairable &&
      attempts < (isUserRequested ? maxAttempts : maxAutomaticAttempts);

  Future<AiPrompt> buildPrompt(
    AiPreparedOperation operation,
    AiRepairTicket ticket,
  ) => _prompts.buildRepair(
    operation.spec,
    RepairInputs(
      expectedTypes: operation.inputs.validation.expectedTypes,
      errorsJson: ticket.errorsJson,
      invalidJson: ticket.invalidJson,
      candidates: operation.inputs.prompt.candidates,
      isBeginner: operation.inputs.prompt.isBeginner,
    ),
    profileValues: operation.inputs.prompt.values,
    maxContextTokens: operation.target.capabilities.maxContextTokens,
  );
}
