import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:uuid/uuid.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/domain/superset_settings.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_draft.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_save_request.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_validation_error.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/core/logging/app_logger.dart';

class WorkoutBuilderController extends AsyncNotifier<WorkoutBuilderState> {
  WorkoutBuilderController(this.mode, this.savedWorkoutId);

  static final _logger = AppLogger(name: 'WorkoutBuilderController');

  final WorkoutBuilderMode mode;
  final String? savedWorkoutId;

  @override
  Future<WorkoutBuilderState> build() async {
    _logger.info('build — mode: $mode');
    final loadUseCase = ref.read(AppProviders.loadWorkoutDraftUseCaseProvider);

    if (mode != WorkoutBuilderMode.edit) {
      final draft = await loadUseCase.createEmptyDraft();
      return WorkoutBuilderState(
        mode: mode,
        phase: WorkoutBuilderPhase.editing,
        draft: draft,
        originalDraft: draft,
        validationErrors: [],
      );
    }

    if (savedWorkoutId == null) {
      return WorkoutBuilderState.initial();
    }

    try {
      final draft = await loadUseCase.loadForEdit(savedWorkoutId!);
      return WorkoutBuilderState(
        mode: WorkoutBuilderMode.edit,
        phase: WorkoutBuilderPhase.editing,
        draft: draft,
        originalDraft: draft,
        validationErrors: [],
        savedWorkoutId: savedWorkoutId,
      );
    } catch (e) {
      final failedDraft = WorkoutBuilderDraft(
        id: '',
        name: '',
        source: WorkoutSource.manual,
        creationMethod: CreationMethod.manual,
        status: SavedWorkoutStatus.active,
        goalTags: [],
        equipment: [],
        exercises: [],
      );
      return WorkoutBuilderState(
        mode: WorkoutBuilderMode.edit,
        phase: WorkoutBuilderPhase.failure,
        draft: failedDraft,
        originalDraft: failedDraft,
        validationErrors: [
          WorkoutBuilderValidationError(
            scope: WorkoutBuilderValidationScope.workout,
            code: AppErrorCodes.loadFailed,
            message: AppStrings.workoutLoadFailed,
          ),
        ],
        errorCode: AppErrorCodes.loadFailed,
        errorMessage: AppStrings.workoutLoadFailed,
      );
    }
  }

  Future<void> updateExerciseRest(
    String exerciseDraftId,
    int? restSeconds,
  ) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(restBetweenExercisesSeconds: restSeconds);
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> renameWorkout(String value) async {
    _logger.debug('renameWorkout — $value');
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(draft: current.draft.copyWith(name: value)),
    );
  }

  Future<void> updateRestBetweenExercises(int? restSeconds) async {
    final current = state.asData?.value;
    if (current == null) return;
    final updatedDraft = restSeconds != null
        ? current.draft.copyWith(restBetweenExercisesSeconds: restSeconds)
        : current.draft.clearRestBetweenExercises();
    state = AsyncData(current.copyWith(draft: updatedDraft));
  }

  Future<void> updateDescription(String? value) async {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(draft: current.draft.copyWith(description: value)),
    );
  }

  Future<void> updateGoalTags(List<String> tags) async {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(draft: current.draft.copyWith(goalTags: tags)),
    );
  }

  Future<void> updateExerciseNotes(
    String exerciseDraftId,
    String? notes,
  ) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(notes: notes);
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> addExercise(ExerciseReference exercise) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises;
    _logger.debug(
      'addExercise — ${exercise.name}, count: ${exercises.length + 1}',
    );
    final newExercise = WorkoutBuilderExerciseDraft(
      id: _newId(),
      exercise: exercise,
      sortOrder: exercises.length,
      sets: [
        SetPrescriptionDraft(
          id: _newId(),
          setIndex: 0,
          setType: SetType.working,
        ),
      ],
    );
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: [...exercises, newExercise]),
        validationErrors: [],
      ),
    );
  }

  Future<void> removeExercise(String exerciseDraftId) async {
    _logger.debug('removeExercise — $exerciseDraftId');
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises
        .where((e) => e.id != exerciseDraftId)
        .toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: _reindexExercises(exercises)),
        validationErrors: [],
      ),
    );
  }

  Future<void> duplicateExercise(String exerciseDraftId) async {
    final current = state.asData?.value;
    if (current == null) return;
    final index = current.draft.exercises.indexWhere(
      (e) => e.id == exerciseDraftId,
    );
    if (index == -1) return;

    final source = current.draft.exercises[index];
    final duplicate = WorkoutBuilderExerciseDraft(
      id: _newId(),
      exercise: source.exercise,
      sortOrder: source.sortOrder + 1,
      exerciseRole: source.exerciseRole,
      supersetGroupId: source.supersetGroupId,
      supersetOrder: source.supersetOrder,
      notes: source.notes,
      sets: source.sets.map((s) => s.copyWith(id: _newId())).toList(),
    );

    final exercises = [...current.draft.exercises];
    exercises.insert(index + 1, duplicate);
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: _reindexExercises(exercises)),
        validationErrors: [],
      ),
    );
  }

  Future<void> reorderExercises(int oldIndex, int newIndex) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = [...current.draft.exercises];
    final item = exercises.removeAt(oldIndex);
    exercises.insert(newIndex, item);
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: _reindexExercises(exercises)),
        validationErrors: [],
      ),
    );
  }

  Future<void> addSet(
    String exerciseDraftId, {
    SetType setType = SetType.working,
  }) async {
    _logger.debug('addSet — exercise: $exerciseDraftId, setType: $setType');
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      final sets = [
        ...e.sets,
        SetPrescriptionDraft(
          id: _newId(),
          setIndex: e.sets.length,
          setType: setType,
        ),
      ];

      return e.copyWith(sets: _reindexSets(sets));
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  /// Duplicates, inserts next to, or moves one set.
  Future<void> arrangeSet({
    required String exerciseDraftId,
    required String setId,
    required SetArrangement arrangement,
  }) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(
        sets: _reindexSets(
          SetArranger.apply(
            e.sets,
            e.sets.indexWhere((s) => s.id == setId),
            arrangement,
            copy: (source) => source.copyWith(id: _newId()),
            blank: () => SetPrescriptionDraft(
              id: _newId(),
              setIndex: 0,
              setType: SetType.working,
            ),
          ),
        ),
      );
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> addWarmupSet(String exerciseDraftId) async {
    await addSet(exerciseDraftId, setType: SetType.warmup);
  }

  Future<void> updateSetType({
    required String exerciseDraftId,
    required String setId,
    required SetType setType,
  }) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(
        sets: e.sets.map((s) {
          if (s.id != setId) return s;
          return s.copyWith(setType: setType);
        }).toList(),
      );
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> updateSet({
    required String exerciseDraftId,
    required String setId,
    required SetPrescriptionDraft prescription,
  }) async {
    _logger.debug('updateSet — exercise: $exerciseDraftId, set: $setId');
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(
        sets: e.sets.map((s) => s.id == setId ? prescription : s).toList(),
      );
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> removeSet({
    required String exerciseDraftId,
    required String setId,
  }) async {
    _logger.debug('removeSet — exercise: $exerciseDraftId, set: $setId');
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(
        sets: _reindexSets(e.sets.where((s) => s.id != setId).toList()),
      );
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  /// Saves a library workout or returns a validated programme-only draft.
  Future<WorkoutBuilderDraft?> saveWorkout() async {
    _logger.info('saveWorkout — start');
    final current = state.asData?.value;
    if (current == null || current.isSaving) return null;

    final normalizedDraft = _normalizeDraftForSave(current.draft);

    final validator = ref.read(AppProviders.workoutBuilderValidatorProvider);
    final errors = validator.validate(normalizedDraft);

    _logger.info(
      'saveWorkout — validation: ${errors.isEmpty ? "pass" : "fail"}, errors: ${errors.length}',
    );

    if (errors.isNotEmpty) {
      state = AsyncData(
        current.copyWith(
          phase: WorkoutBuilderPhase.editing,
          draft: normalizedDraft,
          validationErrors: errors,
        ),
      );
      return null;
    }

    if (mode == WorkoutBuilderMode.programmeTemplate) {
      state = AsyncData(
        current.copyWith(
          phase: WorkoutBuilderPhase.editing,
          draft: normalizedDraft,
          originalDraft: normalizedDraft,
          validationErrors: [],
        ),
      );
      return normalizedDraft;
    }

    state = AsyncData(current.copyWith(phase: WorkoutBuilderPhase.saving));

    try {
      final saveUseCase = ref.read(
        AppProviders.saveWorkoutDraftUseCaseProvider,
      );
      final savedId = await saveUseCase.save(
        WorkoutBuilderSaveRequest(draft: normalizedDraft),
      );
      _logger.info('saveWorkout — success: $savedId');
      ref.read(AppProviders.homeRefreshTriggerProvider.notifier).trigger();
      if (mode == WorkoutBuilderMode.create) {
        final loadUseCase = ref.read(
          AppProviders.loadWorkoutDraftUseCaseProvider,
        );
        final freshDraft = await loadUseCase.createEmptyDraft();
        state = AsyncData(
          current.copyWith(
            phase: WorkoutBuilderPhase.editing,
            draft: freshDraft,
            originalDraft: freshDraft,
            savedWorkoutId: null,
          ),
        );
      } else {
        state = AsyncData(
          current.copyWith(
            phase: WorkoutBuilderPhase.editing,
            draft: normalizedDraft,
            originalDraft: normalizedDraft,
            savedWorkoutId: savedId,
          ),
        );
      }
      return normalizedDraft;
    } catch (e) {
      _logger.error('saveWorkout — failure', error: e);
      state = AsyncData(
        current.copyWith(
          phase: WorkoutBuilderPhase.failure,
          errorCode: AppErrorCodes.saveFailed,
          errorMessage: AppStrings.workoutSaveFailed,
        ),
      );
      return null;
    }
  }

  // V1-M4-008 — superset / execution groups

  Future<void> createSuperset(List<String> selectedExerciseIds) async {
    _logger.debug('createSuperset — members: ${selectedExerciseIds.length}');
    final current = state.asData?.value;
    if (current == null || selectedExerciseIds.length < 2) return;

    final service = ref.read(
      AppProviders.workoutBuilderSupersetServiceProvider,
    );
    final groupId = _newId();
    final exercises = service.createSuperset(
      exercises: current.draft.exercises,
      selectedExerciseIds: selectedExerciseIds,
      groupId: groupId,
    );

    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  /// Links [selectedExerciseIds] as a new superset and applies [settings].
  Future<void> createSupersetWithSettings(
    List<String> selectedExerciseIds,
    SupersetSettings settings,
  ) async {
    final current = state.asData?.value;
    if (current == null || selectedExerciseIds.length < 2) return;
    final service = ref.read(
      AppProviders.workoutBuilderSupersetServiceProvider,
    );
    final groupId = _newId();
    final linked = service.createSuperset(
      exercises: current.draft.exercises,
      selectedExerciseIds: selectedExerciseIds,
      groupId: groupId,
    );
    final exercises = service.applySettings(
      exercises: linked,
      groupId: groupId,
      settings: settings,
      newId: _newId,
    );
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  /// Sets the rest on every set of one exercise.
  Future<void> setRestForAllSets(String exerciseDraftId, int? seconds) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercises = current.draft.exercises.map((e) {
      if (e.id != exerciseDraftId) return e;
      return e.copyWith(
        sets: [
          for (final s in e.sets)
            seconds == null ? s.clearRest() : s.copyWith(restSeconds: seconds),
        ],
      );
    }).toList();
    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> removeExerciseFromSuperset(String exerciseDraftId) async {
    final current = state.asData?.value;
    if (current == null) return;

    final service = ref.read(
      AppProviders.workoutBuilderSupersetServiceProvider,
    );
    final exercises = service.removeExerciseFromSuperset(
      exercises: current.draft.exercises,
      exerciseId: exerciseDraftId,
    );

    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> deleteSupersetGroup(String groupId) async {
    final current = state.asData?.value;
    if (current == null) return;

    final service = ref.read(
      AppProviders.workoutBuilderSupersetServiceProvider,
    );
    final exercises = service.deleteSupersetGroup(
      exercises: current.draft.exercises,
      groupId: groupId,
    );

    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  Future<void> reorderWithinSuperset({
    required String exerciseDraftId,
    required int newOrder,
  }) async {
    final current = state.asData?.value;
    if (current == null) return;
    final exercise = current.draft.exercises.firstWhere(
      (e) => e.id == exerciseDraftId,
      orElse: () => current.draft.exercises.first,
    );
    final groupId = exercise.supersetGroupId;
    if (groupId == null) return;

    final service = ref.read(
      AppProviders.workoutBuilderSupersetServiceProvider,
    );
    final exercises = service.reorderWithinSuperset(
      exercises: current.draft.exercises,
      groupId: groupId,
      exerciseId: exerciseDraftId,
      newOrder: newOrder,
    );

    state = AsyncData(
      current.copyWith(
        draft: current.draft.copyWith(exercises: exercises),
        validationErrors: [],
      ),
    );
  }

  /// Starts a new workout named [name], empty or as an unsaved copy of
  /// the saved workout [copyOfId]. The copy gets new ids throughout, so
  /// saving it never touches the original. Leaving an empty, named start
  /// asks nothing; leaving a copy asks to discard it.
  Future<void> startNew({required String name, String? copyOfId}) async {
    if (mode != WorkoutBuilderMode.create) return;
    final loadUseCase = ref.read(AppProviders.loadWorkoutDraftUseCaseProvider);
    final empty = (await loadUseCase.createEmptyDraft()).copyWith(name: name);
    var draft = empty;
    if (copyOfId != null) {
      final source = await loadUseCase.loadForEdit(copyOfId);
      draft = copyOf(source, id: empty.id, name: name);
    }
    final current = state.asData?.value ?? await future;
    state = AsyncData(
      current.copyWith(
        draft: draft,
        originalDraft: empty,
        validationErrors: [],
      ),
    );
  }

  /// [source] with new ids for the workout, its exercises, sets and
  /// superset groups; everything else is kept.
  static WorkoutBuilderDraft copyOf(
    WorkoutBuilderDraft source, {
    required String id,
    required String name,
  }) {
    const uuid = Uuid();
    final groups = <String, String>{};
    return source.copyWith(
      id: id,
      name: name,
      source: WorkoutSource.manual,
      creationMethod: CreationMethod.manual,
      status: SavedWorkoutStatus.active,
      exercises: [
        for (final exercise in source.exercises)
          exercise.copyWith(
            id: uuid.v4(),
            supersetGroupId: exercise.supersetGroupId == null
                ? null
                : groups.putIfAbsent(exercise.supersetGroupId!, uuid.v4),
            sets: [
              for (final set in exercise.sets) set.copyWith(id: uuid.v4()),
            ],
          ),
      ],
    );
  }

  Future<void> discardChanges() async {
    final current = state.asData?.value;
    if (current == null) return;
    final loadUseCase = ref.read(AppProviders.loadWorkoutDraftUseCaseProvider);
    if (mode != WorkoutBuilderMode.edit) {
      final draft = await loadUseCase.createEmptyDraft();
      state = AsyncData(
        current.copyWith(
          draft: draft,
          originalDraft: draft,
          validationErrors: [],
        ),
      );
    } else if (savedWorkoutId != null) {
      final draft = await loadUseCase.loadForEdit(savedWorkoutId!);
      state = AsyncData(
        current.copyWith(
          draft: draft,
          originalDraft: draft,
          validationErrors: [],
        ),
      );
    }
  }

  void clearValidationErrors() {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(validationErrors: []));
  }

  List<WorkoutBuilderExerciseDraft> _reindexExercises(
    List<WorkoutBuilderExerciseDraft> exercises,
  ) {
    return exercises.asMap().entries.map((entry) {
      return entry.value.copyWith(sortOrder: entry.key);
    }).toList();
  }

  List<SetPrescriptionDraft> _reindexSets(List<SetPrescriptionDraft> sets) {
    return sets.asMap().entries.map((entry) {
      return entry.value.copyWith(setIndex: entry.key);
    }).toList();
  }

  WorkoutBuilderDraft _normalizeDraftForSave(WorkoutBuilderDraft draft) {
    return draft.copyWith(
      exercises: draft.exercises.map(_normalizeExerciseForSave).toList(),
      estimatedDurationMinutes: draft.computeEstimatedDurationMinutes(),
    );
  }

  WorkoutBuilderExerciseDraft _normalizeExerciseForSave(
    WorkoutBuilderExerciseDraft exercise,
  ) {
    final warmups = <SetPrescriptionDraft>[];
    final nonWarmups = <SetPrescriptionDraft>[];

    for (final set in exercise.sets) {
      if (set.setType == SetType.warmup) {
        warmups.add(set);
      } else {
        nonWarmups.add(set);
      }
    }

    return exercise.copyWith(sets: _reindexSets([...warmups, ...nonWarmups]));
  }

  String _newId() => const Uuid().v4();
}
