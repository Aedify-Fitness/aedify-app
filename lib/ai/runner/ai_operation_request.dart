import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';

/// Local inputs for one run, read only after setup and consent checks pass.
class AiOperationInputs {
  const AiOperationInputs({
    required this.prompt,
    required this.validation,
    this.candidateDiagnostics = const {},
    this.missingFields = const [],
  });

  final PromptInputs prompt;
  final AiValidationContext validation;

  /// Counts only.
  final Map<String, Object> candidateDiagnostics;

  /// What the user must add first. Any entry stops the run before a call.
  final List<String> missingFields;
}

/// A run the user asked for.
class AiOperationRequest {
  const AiOperationRequest({
    required this.id,
    required this.load,
    this.sourceEntityType,
    this.sourceEntityId,
    this.mediaSessionIds = const [],
  });

  final AiOperationId id;

  /// Gathers local data. Not called while consent is missing.
  final Future<AiOperationInputs> Function() load;
  final String? sourceEntityType;
  final String? sourceEntityId;
  final List<String> mediaSessionIds;
}

/// Ready to send. Holds prompt text, so it stays in memory.
class AiPreparedOperation {
  const AiPreparedOperation({
    required this.request,
    required this.spec,
    required this.target,
    required this.inputs,
    required this.prompt,
    required this.estimatedCostUsd,
    required this.needsCostConfirmation,
  });

  final AiOperationRequest request;
  final AiOperationSpec spec;
  final AiProviderTarget target;
  final AiOperationInputs inputs;
  final AiPrompt prompt;
  final double? estimatedCostUsd;
  final bool needsCostConfirmation;
}
