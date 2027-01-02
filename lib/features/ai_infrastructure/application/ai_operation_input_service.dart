import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/ai/candidate_selection/candidate_exercise_selector.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/operations/ai_operation_registry.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/ai/prompt_builder/ai_prompt.dart';
import 'package:aedify/ai/prompt_builder/prompt_inputs.dart';
import 'package:aedify/ai/prompt_builder/prompt_variables.dart';
import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/ai/reference/reference_selection_policy.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/features/ai_infrastructure/data/drift_ai_athlete_context_reader.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// What a feature knows about its own request. Personal data is not passed
/// here; the service reads it when the operation may use it.
class AiOperationDraft {
  const AiOperationDraft({
    this.values = const {},
    this.userMessage,
    this.history = const [],
    this.images = const [],
    this.goals,
    this.equipment,
    this.requestNotes,
    this.focusGroups = const {},
    this.requiredExerciseIds = const {},
    this.onlyExerciseIds,
    this.originalExerciseId,
    this.weeksTotal,
    this.daysPerWeek,
    this.update,
    this.deload,
    this.plateauExerciseId,
    this.isPrimaryLiftPlateau = false,
    this.sourceText,
  });

  final Map<String, String?> values;
  final String? userMessage;
  final List<AiPromptMessage> history;
  final List<AiPromptImage> images;

  /// Goals chosen for this request. Null uses the profile's goals.
  final Set<GoalTag>? goals;

  /// Equipment available for this request. Null uses the profile's equipment.
  final Set<EquipmentTag>? equipment;

  /// Wishes for this request only, added below the profile's own notes for
  /// templates that have no field for them.
  final String? requestNotes;
  final Set<String> focusGroups;
  final Set<int> requiredExerciseIds;
  final Set<int>? onlyExerciseIds;
  final int? originalExerciseId;
  final int? weeksTotal;
  final int? daysPerWeek;
  final AiUpdateExpectation? update;
  final AiDeloadExpectation? deload;
  final int? plateauExerciseId;
  final bool isPrimaryLiftPlateau;
  final String? sourceText;
}

/// Gathers the least local data an operation needs, plus the facts its answer
/// is checked against.
class AiOperationInputService {
  const AiOperationInputService({
    required AiAthleteContextReader athlete,
    required CandidateExerciseSelector candidates,
    required AiCandidateSource source,
    ReferenceSelectionPolicy references = const ReferenceSelectionPolicy(),
    Future<Set<ReferenceFile>> Function()? excludedReferences,
  }) : _athlete = athlete,
       _candidates = candidates,
       _source = source,
       _references = references,
       _excludedReferences = excludedReferences;

  static const missingProfile = 'profile';
  static const missingStrengthBasis = 'strength_basis';
  static const missingCandidates = 'candidate_exercises';
  static const _otherNotes = 'profile.other_notes';

  /// Words for a max test, a peak or a competition.
  static final _asksForTest = RegExp(
    r'\b(test|testing|peak|peaking|powerlifting meet|competition|new (max|1rm|pr))\b',
    caseSensitive: false,
  );

  final AiAthleteContextReader _athlete;
  final CandidateExerciseSelector _candidates;
  final AiCandidateSource _source;
  final ReferenceSelectionPolicy _references;
  final Future<Set<ReferenceFile>> Function()? _excludedReferences;

  Future<AiOperationInputs> load(
    AiOperationId id,
    AiOperationDraft draft,
  ) async {
    final spec = AiOperationRegistry.of(id);
    return switch (spec.contextPolicy) {
      AiContextPolicy.athlete => _athleteInputs(spec, draft),
      AiContextPolicy.extractOnly => _importInputs(spec, draft),
      AiContextPolicy.mediaOnly => _inputs(spec, draft, values: draft.values),
    };
  }

  Future<AiOperationInputs> _athleteInputs(
    AiOperationSpec spec,
    AiOperationDraft draft,
  ) async {
    final athlete = await _athlete.read();
    if (athlete == null) {
      return _inputs(
        spec,
        draft,
        values: draft.values,
        missing: const [missingProfile],
      );
    }
    final goals = draft.goals ?? athlete.goals;
    var selection = AiCandidateSelection.empty;
    if (spec.requiresCandidates) {
      final originalId = draft.originalExerciseId;
      final original = originalId == null
          ? const <AiCandidate>[]
          : await _source.byIds({originalId});
      selection = await _candidates.select(
        AiCandidateRequest(
          experience: athlete.experience,
          equipment: draft.equipment ?? athlete.equipment,
          goals: goals,
          excludedIds: athlete.substitutedIds,
          injuries: athlete.injuries,
          focusGroups: draft.focusGroups,
          favouriteIds: athlete.favouriteIds,
          recentIds: athlete.recentExerciseIds,
          requiredIds: draft.requiredExerciseIds,
          onlyIds: draft.onlyExerciseIds,
          original: original.firstOrNull,
        ),
        limits: spec.candidateLimits,
      );
    }
    final needsStrengthBasis =
        spec.seedsStrengthProgramme &&
        goals.contains(GoalTag.increaseStrength) &&
        !athlete.hasStrengthBasis;
    return _inputs(
      spec,
      draft,
      values: {
        ...athlete.values,
        ...draft.values,
        if (draft.requestNotes != null)
          _otherNotes: [
            athlete.values[_otherNotes],
            draft.requestNotes,
          ].nonNulls.join('\n'),
      },
      candidates: selection,
      goals: goals,
      experience: athlete.experience,
      missing: [
        if (needsStrengthBasis) missingStrengthBasis,
        if (spec.requiresCandidates && selection.candidates.isEmpty)
          missingCandidates,
      ],
    );
  }

  /// Imports never read the profile. Matching candidates come from the whole
  /// library, chosen by the import flow by ID.
  Future<AiOperationInputs> _importInputs(
    AiOperationSpec spec,
    AiOperationDraft draft,
  ) async {
    final ids = draft.onlyExerciseIds;
    final selection = !spec.requiresCandidates || ids == null
        ? AiCandidateSelection.empty
        : await _candidates.select(
            AiCandidateRequest(
              experience: ExperienceLevel.advanced,
              equipment: const {},
              goals: const {},
              onlyIds: ids,
            ),
          );
    return _inputs(
      spec,
      draft,
      values: draft.values,
      candidates: selection,
      missing: [
        if (spec.requiresCandidates && selection.candidates.isEmpty)
          missingCandidates,
      ],
    );
  }

  Future<AiOperationInputs> _inputs(
    AiOperationSpec spec,
    AiOperationDraft draft, {
    required Map<String, String?> values,
    AiCandidateSelection candidates = AiCandidateSelection.empty,
    Set<GoalTag> goals = const {},
    ExperienceLevel? experience,
    List<String> missing = const [],
  }) async {
    final isBeginner =
        experience == ExperienceLevel.novice ||
        experience == ExperienceLevel.beginner;
    final excluded = await _excludedReferences?.call() ?? const {};
    final prompt = PromptInputs(
      values: {
        for (final entry in values.entries)
          if (PromptVariables.isAllowed(entry.key, spec.contextPolicy) ||
              draft.values.containsKey(entry.key))
            entry.key: entry.value,
      },
      userMessage: draft.userMessage,
      history: draft.history,
      images: draft.images,
      candidates: candidates.candidates,
      goals: goals,
      isBeginner: isBeginner,
      isPrimaryLiftPlateau: draft.isPrimaryLiftPlateau,
      excludedReferences: excluded,
    );
    return AiOperationInputs(
      prompt: prompt,
      missingFields: missing,
      candidateDiagnostics: spec.requiresCandidates
          ? candidates.diagnostics
          : const {},
      validation: AiValidationContext(
        operation: spec.id,
        expectedTypes: spec.responseTypes,
        candidates: candidates.candidates,
        isBeginner: isBeginner,
        goals: goals,
        usesPowerbuildingReference: _references
            .select(
              spec: spec,
              isBeginner: isBeginner,
              goals: goals,
              requestText: prompt.requestText,
              isPrimaryLiftPlateau: draft.isPrimaryLiftPlateau,
              excluded: excluded,
            )
            .contains(ReferenceFile.powerbuilding),
        allowsMaxTesting:
            experience == ExperienceLevel.advanced ||
            _asksForTest.hasMatch(prompt.requestText),
        weeksTotal: draft.weeksTotal,
        daysPerWeek: draft.daysPerWeek,
        update: draft.update,
        deload: draft.deload,
        plateauExerciseId: draft.plateauExerciseId,
        sourceText: draft.sourceText,
      ),
    );
  }
}
