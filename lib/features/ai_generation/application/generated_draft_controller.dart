import 'package:aedify/ai/providers/ai_provider_target.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/runner/ai_operation_request.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/ai_generation/application/generated_draft_mapper.dart';
import 'package:aedify/features/ai_generation/application/generation_input_mapper.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft_check.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise_edit.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/ai_provider_name.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

enum GeneratedDraftError { invalid, saveFailed }

class GeneratedDraftState {
  const GeneratedDraftState({this.draft, this.isSaving = false, this.error});

  final GeneratedDraft? draft;
  final bool isSaving;
  final GeneratedDraftError? error;
}

/// Holds one reviewed draft and is the only way to save it.
class GeneratedDraftController extends Notifier<GeneratedDraftState> {
  static final _logger = AppLogger(name: 'GeneratedDraftController');

  @override
  GeneratedDraftState build() => const GeneratedDraftState();

  /// The run for [request]. Local data is read only when the run needs it.
  AiOperationRequest operationFor(GenerationRequest request) =>
      AiOperationRequest(
        id: request.operation,
        load: () => ref
            .read(AppProviders.aiOperationInputServiceProvider)
            .load(request.operation, GenerationInputMapper.toDraft(request)),
      );

  /// Opens a checked answer for review, replacing any earlier draft.
  Future<void> accept(
    AiReviewOutcome outcome,
    GenerationRequest request,
    AiProviderTarget? target,
  ) async {
    final profile = await ref
        .read(AppProviders.profileRepositoryProvider)
        .getProfile();
    if (profile == null) throw StateError('No profile');
    final reader = ref.read(GenerationProviders.facts);
    final facts = await reader.read(GeneratedDraftMapper.exerciseIds(outcome));
    final basis = await reader.readBasis(bodyweightKg: profile.bodyweightKg);
    state = GeneratedDraftState(
      draft: GeneratedDraftMapper(
        facts: facts,
        basis: basis,
        experience: profile.experienceLevel,
        units: profile.preferredUnits,
        providerLabel: _label(target?.provider),
        modelLabel: target?.model ?? '',
        newId: const Uuid().v4,
      ).map(outcome, request),
    );
  }

  void rename(String name) => _edit((draft) => draft.renamed(name));

  void updateExercise(String workoutKey, GeneratedExercise exercise) =>
      _editWorkout(
        workoutKey,
        (workout) => GeneratedExerciseEdit.replace(workout, exercise),
      );

  /// False when it is the only exercise left.
  bool removeExercise(String workoutKey, String exerciseId) {
    final workout = _workout(workoutKey);
    if (workout == null || workout.exercises.length < 2) return false;
    _editWorkout(
      workoutKey,
      (workout) => GeneratedExerciseEdit.remove(workout, exerciseId),
    );
    return true;
  }

  Future<GeneratedExercise?> swapped(
    GeneratedExercise exercise,
    int exerciseId,
  ) async {
    final facts = await ref.read(GenerationProviders.facts).read({exerciseId});
    final found = facts[exerciseId];
    return found == null
        ? null
        : GeneratedExerciseEdit.swap(
            exercise,
            exerciseId: exerciseId,
            facts: found,
          );
  }

  /// Stores the draft and returns the new id, or null with an error set. The
  /// draft stays open after a failure.
  Future<String?> save({bool activate = false}) async {
    final draft = state.draft;
    if (draft == null || state.isSaving) return null;
    if (!GeneratedDraftCheck.isSavable(draft)) {
      state = GeneratedDraftState(
        draft: draft,
        error: GeneratedDraftError.invalid,
      );
      return null;
    }
    state = GeneratedDraftState(draft: draft, isSaving: true);
    final saver = ref.read(GenerationProviders.saver);
    final String id;
    try {
      id = switch (draft) {
        GeneratedWorkoutDraft() => await saver.saveWorkout(draft),
        GeneratedProgrammeDraft() => await saver.saveProgramme(
          draft,
          activate: activate,
        ),
      };
    } on Object catch (error) {
      _logger.warn(
        'save failed',
        metadata: {'error_type': error.runtimeType.toString()},
      );
      state = GeneratedDraftState(
        draft: draft,
        error: GeneratedDraftError.saveFailed,
      );
      return null;
    }
    state = const GeneratedDraftState();
    ref.read(AppProviders.aiOperationControllerProvider.notifier).markSaved();
    await _refresh(draft);
    return id;
  }

  /// Forgets the draft and the answer it came from.
  void discard() {
    state = const GeneratedDraftState();
    ref.read(AppProviders.aiOperationControllerProvider.notifier).reset();
  }

  /// The draft is stored by now, so a failed refresh must not look like a
  /// failed save.
  Future<void> _refresh(GeneratedDraft draft) async {
    try {
      switch (draft) {
        case GeneratedWorkoutDraft():
          await ref
              .read(AppProviders.savedWorkoutLibraryControllerProvider.notifier)
              .reload();
        case GeneratedProgrammeDraft():
          await ref
              .read(AppProviders.programmeLibraryControllerProvider.notifier)
              .programmesChanged();
      }
      ref.read(AppProviders.homeRefreshTriggerProvider.notifier).trigger();
    } on Object {
      _logger.warn('refresh after save failed');
    }
  }

  GeneratedWorkout? _workout(String key) =>
      state.draft?.workouts.where((item) => item.key == key).firstOrNull;

  void _editWorkout(
    String key,
    GeneratedWorkout Function(GeneratedWorkout workout) change,
  ) {
    final workout = _workout(key);
    if (workout == null) return;
    _edit((draft) => draft.withWorkout(change(workout)));
  }

  void _edit(GeneratedDraft Function(GeneratedDraft draft) change) {
    final draft = state.draft;
    if (draft == null || state.isSaving) return;
    state = GeneratedDraftState(draft: change(draft));
  }

  static String _label(AiProviderName? provider) => switch (provider) {
    AiProviderName.openai => AppStrings.byokProviderNameOpenAi,
    AiProviderName.anthropic => AppStrings.byokProviderNameAnthropic,
    AiProviderName.google => AppStrings.byokProviderNameGoogle,
    _ => '',
  };
}
