import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/instruction_set/instruction_section.dart';
import 'package:aedify/ai/instruction_set/instruction_set.dart';
import 'package:aedify/ai/instruction_set/instruction_set_repository.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/prompt_builder/prompt_variables.dart';
import 'package:aedify/ai/prompt_builder/section_router.dart';
import 'package:aedify/ai/prompt_builder/token_estimator.dart';
import 'package:aedify/ai/prompt_builder/variable_resolver.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/reference/reference_file_loader.dart';
import 'package:aedify/ai/reference/reference_selection_policy.dart';
import 'package:aedify/ai/schemas/ai_response_type.dart';
import 'package:aedify/ai/schemas/ai_schema_registry.dart';

/// Assembles prompts from the bundled instruction set and local facts.
///
/// Fails closed: an unknown placeholder, a missing required input or data the
/// operation may not carry stops the request before any provider call.
class PromptBuilder {
  const PromptBuilder({
    required InstructionSetRepository instructions,
    required ReferenceFileLoader references,
    ReferenceSelectionPolicy referencePolicy = const ReferenceSelectionPolicy(),
    SectionRouter router = const SectionRouter(),
    VariableResolver resolver = const VariableResolver(),
    TokenEstimator estimator = const TokenEstimator(),
  }) : _instructions = instructions,
       _references = references,
       _referencePolicy = referencePolicy,
       _router = router,
       _resolver = resolver,
       _estimator = estimator;

  final InstructionSetRepository _instructions;
  final ReferenceFileLoader _references;
  final ReferenceSelectionPolicy _referencePolicy;
  final SectionRouter _router;
  final VariableResolver _resolver;
  final TokenEstimator _estimator;

  static const _schemaVariables = <String, AiResponseType>{
    'schema.daily_workout_json': AiResponseType.dailyWorkout,
    'schema.chat_saved_workout_json': AiResponseType.chatSavedWorkout,
    'schema.multi_week_program_json': AiResponseType.multiWeekProgram,
    'schema.chat_saved_programme_json': AiResponseType.chatSavedProgramme,
    'schema.programme_update_json': AiResponseType.programUpdate,
    'schema.deload_week_json': AiResponseType.deloadWeek,
    'schema.three_week_plateau_plan_json': AiResponseType.plateauPlan,
    'schema.external_program_import_json': AiResponseType.externalProgramImport,
    'schema.external_workout_import_json': AiResponseType.externalWorkoutImport,
    'schema.external_exercise_match_json': AiResponseType.externalExerciseMatch,
    'schema.progress_physique_analysis_json': AiResponseType.physiqueAnalysis,
    'schema.ai_refusal_or_needs_input_json': AiResponseType.needsInput,
  };

  Future<AiPrompt> build(
    AiOperationSpec spec,
    PromptInputs inputs, {
    int? maxContextTokens,
  }) async {
    _checkInputs(spec, inputs);
    final references = _referencePolicy.select(
      spec: spec,
      isBeginner: inputs.isBeginner,
      goals: inputs.goals,
      requestText: inputs.requestText,
      isPrimaryLiftPlateau: inputs.isPrimaryLiftPlateau,
      excluded: inputs.excludedReferences,
    );
    final candidates = AiCandidate.formatList(inputs.candidates);
    return _assemble(
      spec,
      contextPolicy: spec.contextPolicy,
      isBeginner: inputs.isBeginner,
      references: references,
      history: inputs.history,
      userMessage: inputs.userMessage,
      images: inputs.images,
      candidateIds: {for (final item in inputs.candidates) item.id},
      responseTypes: spec.responseTypes,
      maxContextTokens: maxContextTokens,
      values: {
        ...inputs.values,
        for (final name in const [
          'filtered',
          'beginner_filtered',
          'swap_filtered',
          'plateau_filtered',
          'chat_save_filtered',
          'chat_save_programme_filtered',
          'exercise_matching_candidates',
        ])
          'candidates.$name': candidates,
        if (inputs.images.isNotEmpty) ...{
          'import.image_count': '${inputs.images.length}',
          'import.images': [
            for (var i = 1; i <= inputs.images.length; i++) 'attached image $i',
          ].join(', '),
        },
      },
    );
  }

  /// Builds the repair prompt that belongs to [origin].
  ///
  /// Only the schema, the error list, the invalid answer and the candidates
  /// are added, plus [profileValues] when the first call carried a profile.
  Future<AiPrompt> buildRepair(
    AiOperationSpec origin,
    RepairInputs inputs, {
    Map<String, String?> profileValues = const {},
    int? maxContextTokens,
  }) async {
    final repairId = origin.repairOperation;
    if (repairId == null) {
      throw const AiFailure(AiErrorCode.unknown, detail: 'not_repairable');
    }
    final schema = [
      for (final type in inputs.expectedTypes)
        AiSchemaRegistry.promptText(type),
    ].join('\n');
    return _assemble(
      AiOperationRegistry.of(repairId),
      contextPolicy: origin.contextPolicy,
      isBeginner: inputs.isBeginner,
      references: const [],
      history: const [],
      userMessage: null,
      images: const [],
      candidateIds: {for (final item in inputs.candidates) item.id},
      responseTypes: inputs.expectedTypes,
      maxContextTokens: maxContextTokens,
      values: {
        for (final entry in profileValues.entries)
          if (entry.key.startsWith('profile.') &&
              PromptVariables.isAllowed(entry.key, origin.contextPolicy))
            entry.key: entry.value,
        'repair.expected_response_type': inputs.expectedTypes
            .map((type) => type.code)
            .join(' or '),
        'repair.expected_schema': schema,
        'schema.expected_external_import_schema': schema,
        'repair.validation_errors_json': inputs.errorsJson,
        'repair.invalid_json': inputs.invalidJson,
        'repair.candidate_exercises_json': AiCandidate.formatList(
          inputs.candidates,
        ),
      },
    );
  }

  void _checkInputs(AiOperationSpec spec, PromptInputs inputs) {
    for (final name in inputs.values.keys) {
      if (!PromptVariables.isKnown(name) ||
          PromptVariables.isBuilderOwned(name)) {
        throw AiFailure(AiErrorCode.unknown, detail: 'unknown_input:$name');
      }
      if (!PromptVariables.isAllowed(name, spec.contextPolicy)) {
        throw AiFailure(
          AiErrorCode.privacyGuardBlocked,
          detail: 'input_not_allowed:$name',
        );
      }
    }
    for (final name in PromptVariables.requiredFor(spec.id)) {
      if ((inputs.values[name] ?? '').trim().isEmpty) {
        throw AiFailure(AiErrorCode.unknown, detail: 'missing_input:$name');
      }
    }
    final isChat = spec.template == null;
    if (isChat && (inputs.userMessage ?? '').trim().isEmpty) {
      throw const AiFailure(AiErrorCode.unknown, detail: 'missing_message');
    }
    if (!isChat && (inputs.userMessage != null || inputs.history.isNotEmpty)) {
      throw const AiFailure(
        AiErrorCode.privacyGuardBlocked,
        detail: 'chat_not_allowed',
      );
    }
    if (spec.requiresImages != inputs.images.isNotEmpty) {
      throw const AiFailure(
        AiErrorCode.privacyGuardBlocked,
        detail: 'images_mismatch',
      );
    }
  }

  Future<AiPrompt> _assemble(
    AiOperationSpec spec, {
    required AiContextPolicy contextPolicy,
    required bool isBeginner,
    required List<ReferenceFile> references,
    required List<AiPromptMessage> history,
    required String? userMessage,
    required List<AiPromptImage> images,
    required Set<int> candidateIds,
    required Set<AiResponseType> responseTypes,
    required Map<String, String?> values,
    required int? maxContextTokens,
  }) async {
    final instructions = await _instructions.load();
    final template = spec.template;
    final templateText = template == null
        ? null
        : instructions.template(template);
    final budget = _inputBudget(spec, maxContextTokens);
    final keptHistory = [...history];
    final keptReferences = [...references];

    while (true) {
      final sections = _router.route(
        spec,
        contextPolicy: contextPolicy,
        hasReferences: keptReferences.isNotEmpty,
      );
      final all = {
        ...values,
        ...await _referenceValues(keptReferences, templateText ?? ''),
        for (final entry in _schemaVariables.entries)
          entry.key: AiSchemaRegistry.promptText(entry.value),
      };
      final system = _systemText(
        instructions,
        sections,
        all,
        contextPolicy: contextPolicy,
        isBeginner: isBeginner,
      );
      final messages = [
        ...keptHistory,
        AiPromptMessage.user(
          templateText == null
              ? userMessage!.trim()
              : _resolver.resolve(templateText, all),
        ),
      ];
      final tokens = _estimator.prompt(
        system: system,
        messages: messages,
        imageCount: images.length,
      );
      if (tokens <= budget) {
        return AiPrompt(
          operation: spec.id,
          contextPolicy: contextPolicy,
          system: system,
          messages: messages,
          images: images,
          responseTypes: responseTypes,
          sections: sections,
          references: keptReferences,
          candidateIds: candidateIds,
          estimatedInputTokens: tokens,
          maxOutputTokens: spec.maxOutputTokens,
          timeout: spec.timeout,
          trimmedMessageCount: history.length - keptHistory.length,
        );
      }
      if (keptHistory.isNotEmpty) {
        keptHistory.removeAt(0);
        // Providers expect a conversation to open with the user.
        while (keptHistory.isNotEmpty &&
            keptHistory.first.role == AiMessageRole.assistant) {
          keptHistory.removeAt(0);
        }
      } else if (keptReferences.isNotEmpty) {
        keptReferences.removeLast();
      } else {
        throw const AiFailure(AiErrorCode.payloadTooLarge);
      }
    }
  }

  int _inputBudget(AiOperationSpec spec, int? maxContextTokens) {
    if (maxContextTokens == null) return AiOperationSpec.maxInputTokens;
    final available = maxContextTokens - spec.maxOutputTokens;
    return available < AiOperationSpec.maxInputTokens
        ? available
        : AiOperationSpec.maxInputTokens;
  }

  String _systemText(
    InstructionSet instructions,
    List<InstructionSection> sections,
    Map<String, String?> values, {
    required AiContextPolicy contextPolicy,
    required bool isBeginner,
  }) => [
    for (final section in sections)
      '## ${section.heading}\n\n${_resolver.resolve(_router.text(instructions, section, contextPolicy: contextPolicy, isBeginner: isBeginner), values)}',
  ].join('\n\n');

  /// Each file is sent once. When the template has its own reference slot, the
  /// section only names the file.
  Future<Map<String, String>> _referenceValues(
    List<ReferenceFile> files,
    String template,
  ) async {
    final placeholders = _resolver.placeholdersIn(template);
    const beginnerSlot = 'reference_files.beginner_relevant_excerpt';
    const powerbuildingSlot = 'reference_files.powerbuilding_optional';
    final inSection = <String>[];
    final beginner = <String>[];
    final powerbuilding = <String>[];
    for (final file in files) {
      final text = '### ${file.fileName}\n${await _references.load(file)}';
      final slot = file == ReferenceFile.powerbuilding
          ? (placeholders.contains(powerbuildingSlot) ? powerbuilding : null)
          : (placeholders.contains(beginnerSlot) ? beginner : null);
      if (slot == null) {
        inSection.add(text);
      } else {
        slot.add(text);
        inSection.add('${file.fileName} (included in the request below)');
      }
    }
    return {
      'reference_files.selected': inSection.join('\n\n'),
      beginnerSlot: beginner.join('\n\n'),
      powerbuildingSlot: powerbuilding.join('\n\n'),
    };
  }
}
