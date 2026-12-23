import 'package:aedify/features/workout_execution/domain/weight_suggestion.dart';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_execution/application/workout_runner_controller.dart';
import 'package:aedify/features/workout_execution/application/workout_runner_phase.dart';
import 'package:aedify/features/workout_execution/application/start_workout_session_use_case.dart';
import 'package:aedify/features/workout_execution/application/load_active_workout_session_use_case.dart';
import 'package:aedify/features/workout_execution/application/save_workout_session_progress_use_case.dart';
import 'package:aedify/features/workout_execution/application/complete_workout_session_use_case.dart';
import 'package:aedify/features/workout_execution/application/abandon_workout_session_use_case.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_completion_draft.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_mode.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_resume_decision.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:aedify/shared/domain/set_type.dart';

WorkoutRunnerSessionViewData _sampleSession() {
  final now = DateTime(2025, 6, 1, 10, 0, 0);
  return WorkoutRunnerSessionViewData(
    sessionId: 'session-1',
    name: 'Morning Push',
    source: SessionSource.savedWorkout,
    status: WorkoutSessionStatus.inProgress,
    startedAt: now,
    exercises: [
      WorkoutRunnerExerciseItem(
        id: 'ex-1',
        exerciseId: 1,
        exerciseName: 'Bench Press',
        sortOrder: 0,
        sets: [
          WorkoutRunnerSetItem(
            id: 'set-1',
            exerciseId: 1,
            setIndex: 0,
            setType: SetType.working,
            performedAt: now,
            completed: false,
            skipped: false,
            prescribedRepsMin: 8,
            prescribedRepsMax: 12,
            prescribedWeightKg: 60.0,
          ),
          WorkoutRunnerSetItem(
            id: 'set-2',
            exerciseId: 1,
            setIndex: 1,
            setType: SetType.working,
            performedAt: now,
            completed: false,
            skipped: false,
            prescribedRepsMin: 8,
            prescribedRepsMax: 12,
            prescribedWeightKg: 60.0,
          ),
        ],
      ),
      WorkoutRunnerExerciseItem(
        id: 'ex-2',
        exerciseId: 2,
        exerciseName: 'Overhead Press',
        sortOrder: 1,
        sets: [
          WorkoutRunnerSetItem(
            id: 'set-3',
            exerciseId: 2,
            setIndex: 0,
            setType: SetType.working,
            performedAt: now,
            completed: false,
            skipped: false,
          ),
        ],
      ),
    ],
  );
}

class _FakeStartUseCase implements StartWorkoutSessionUseCase {
  bool shouldThrow = false;

  /// Started in place of the sample session when set.
  WorkoutRunnerSessionViewData? session;

  @override
  Future<WorkoutRunnerSessionViewData> startStandalone() =>
      startFromSavedWorkout('standalone');

  @override
  Future<WorkoutRunnerSessionViewData> repeatCompleted(String sessionId) =>
      startFromSavedWorkout(sessionId);

  @override
  Future<WorkoutRunnerSessionViewData> startFromSavedWorkout(
    String savedWorkoutId,
  ) async {
    if (shouldThrow) throw Exception('start failed');
    return session ?? _sampleSession();
  }

  @override
  Future<WorkoutRunnerSessionViewData> startFromProgramWorkout({
    required String programId,
    required String programWorkoutId,
  }) async {
    if (shouldThrow) throw Exception('start failed');
    return _sampleSession();
  }
}

class _FakeLoadUseCase implements LoadActiveWorkoutSessionUseCase {
  WorkoutRunnerSessionViewData? sessionToReturn;

  @override
  Future<WorkoutRunnerSessionViewData?> load() async {
    return sessionToReturn;
  }
}

class _FakeSaveUseCase implements SaveWorkoutSessionProgressUseCase {
  bool shouldThrow = false;
  int saveCallCount = 0;
  WorkoutRunnerSessionViewData? lastSavedSession;
  Completer<void>? pendingSave;
  final snapshots = <WorkoutRunnerSessionViewData>[];

  @override
  Future<void> save(WorkoutRunnerSessionViewData session) async {
    saveCallCount++;
    snapshots.add(session);
    lastSavedSession = session;
    final pending = pendingSave;
    if (pending != null) await pending.future;
    if (shouldThrow) throw Exception('save failed');
  }
}

class _FakeCompleteUseCase implements CompleteWorkoutSessionUseCase {
  bool shouldThrow = false;
  int calls = 0;
  WorkoutRunnerCompletionDraft? lastDraft;
  Completer<void>? pending;

  @override
  Future<void> complete(WorkoutRunnerCompletionDraft draft) async {
    calls++;
    lastDraft = draft;
    if (pending != null) await pending!.future;
    if (shouldThrow) throw Exception('complete failed');
  }
}

class _FakeAbandonUseCase implements AbandonWorkoutSessionUseCase {
  bool shouldThrow = false;
  String? lastAbandonedId;
  int calls = 0;
  Completer<void>? pending;

  @override
  Future<void> abandon(String sessionId) async {
    calls++;
    if (pending != null) await pending!.future;
    if (shouldThrow) throw Exception('abandon failed');
    lastAbandonedId = sessionId;
  }
}

class _CompletionSetup {
  _CompletionSetup._();

  static Future<void> recordFirstSet(WorkoutRunnerController controller) async {
    await controller.updateSet(
      exerciseId: 'ex-1',
      setId: 'set-1',
      updatedSet: _sampleSession().exercises.first.sets.first.copyWith(
        actualReps: 10,
        actualWeightKg: 60,
      ),
    );
    await controller.toggleSetCompleted(
      exerciseId: 'ex-1',
      setId: 'set-1',
      completed: true,
    );
  }
}

void main() {
  late _FakeStartUseCase fakeStart;
  late _FakeLoadUseCase fakeLoad;
  late _FakeSaveUseCase fakeSave;
  late _FakeCompleteUseCase fakeComplete;
  late _FakeAbandonUseCase fakeAbandon;

  ProviderContainer createContainer() {
    return ProviderContainer(
      overrides: [
        AppProviders.startWorkoutSessionUseCaseProvider.overrideWithValue(
          fakeStart,
        ),
        AppProviders.loadActiveWorkoutSessionUseCaseProvider.overrideWithValue(
          fakeLoad,
        ),
        AppProviders.saveWorkoutSessionProgressUseCaseProvider
            .overrideWithValue(fakeSave),
        AppProviders.completeWorkoutSessionUseCaseProvider.overrideWithValue(
          fakeComplete,
        ),
        AppProviders.abandonWorkoutSessionUseCaseProvider.overrideWithValue(
          fakeAbandon,
        ),
      ],
    );
  }

  setUp(() {
    fakeStart = _FakeStartUseCase();
    fakeLoad = _FakeLoadUseCase();
    fakeSave = _FakeSaveUseCase();
    fakeComplete = _FakeCompleteUseCase();
    fakeAbandon = _FakeAbandonUseCase();
  });

  group('weight suggestion application', () {
    WeightSuggestion proposal({
      String setId = 'set-1',
      String sessionId = 'session-1',
    }) => WeightSuggestion(
      sessionId: sessionId,
      setId: setId,
      exerciseId: 1,
      target: const WeightSuggestionTarget(5, 8),
      weightKg: 95,
      reference: LoadReference(
        id: 'source',
        exerciseId: 1,
        weightKg: 100,
        reps: 5,
        rpe: 9,
        performedAt: DateTime.now(),
        source: LoadReferenceSource.history,
      ),
      referenceCount: 1,
    );
    test(
      'fills only active actual weight, preserving targets and completion state',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        ));
        final before = await container.read(provider.future);
        await container.read(provider.notifier).useWeightSuggestion(proposal());
        final session = container.read(provider).requireValue.session!;
        final set = session.exercises.first.sets.first;
        expect(set.actualWeightKg, 95);
        expect(set.actualReps, isNull);
        expect(set.actualRpe, isNull);
        expect(set.completed, isFalse);
        expect(set.skipped, isFalse);
        expect(
          set.prescribedWeightKg,
          before.session!.exercises.first.sets.first.prescribedWeightKg,
        );
        expect(set.prescribedRepsMin, 8);
        expect(set.prescribedRepsMax, 12);
        expect(
          session.exercises.last.sets.single,
          same(before.session!.exercises.last.sets.single),
        );
        await container.read(provider.notifier).useWeightSuggestion(proposal());
        expect(
          container
              .read(provider)
              .requireValue
              .session!
              .exercises
              .first
              .sets
              .first
              .actualWeightKg,
          95,
        );
      },
    );
    test('foreign sessions, inactive sets and paused sessions are protected; '
        'an entered weight is replaced', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final provider = AppProviders.workoutRunnerControllerProvider((
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      ));
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      await controller.useWeightSuggestion(proposal(sessionId: 'foreign'));
      await controller.useWeightSuggestion(proposal(setId: 'set-2'));
      await controller.pauseWorkout();
      await controller.useWeightSuggestion(proposal());
      expect(
        container
            .read(provider)
            .requireValue
            .session!
            .exercises
            .first
            .sets
            .first
            .actualWeightKg,
        isNull,
      );
      await controller.continueWorkout();
      final set = container
          .read(provider)
          .requireValue
          .session!
          .exercises
          .first
          .sets
          .first;
      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: set.copyWith(actualWeightKg: 42),
      );
      await controller.useWeightSuggestion(proposal());
      expect(
        container
            .read(provider)
            .requireValue
            .session!
            .exercises
            .first
            .sets
            .first
            .actualWeightKg,
        95,
      );
    });
  });

  group('build (resume mode)', () {
    test(
      'returns ready with recovered session when active session exists',
      () async {
        fakeLoad.sessionToReturn = _sampleSession();
        final container = createContainer();
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.resume,
            savedWorkoutId: null,
            programId: null,
            programWorkoutId: null,
          )).notifier,
        );
        final state = await controller.future;

        expect(state.phase, WorkoutRunnerPhase.ready);
        expect(state.mode, WorkoutRunnerMode.resume);
        expect(state.hasRecoveredSession, isTrue);
        expect(state.session, isNotNull);
      },
    );

    test(
      'returns ready without recovered session when no active session',
      () async {
        final container = createContainer();
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.resume,
            savedWorkoutId: null,
            programId: null,
            programWorkoutId: null,
          )).notifier,
        );
        final state = await controller.future;

        expect(state.phase, WorkoutRunnerPhase.ready);
        expect(state.mode, WorkoutRunnerMode.resume);
        expect(state.hasRecoveredSession, isFalse);
        expect(state.session, isNull);
      },
    );
  });

  group('build (saved workout mode)', () {
    test('returns ready with session when start succeeds', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.mode, WorkoutRunnerMode.savedWorkout);
      expect(state.session, isNotNull);
    });

    test('returns blocked state when savedWorkoutId is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.blocked);
    });

    test('returns failure state when start throws', () async {
      fakeStart.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.failure);
    });
  });

  group('build (program workout mode)', () {
    test('returns ready with session when start succeeds', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.programWorkout,
          savedWorkoutId: null,
          programId: 'prog-1',
          programWorkoutId: 'pw-1',
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.mode, WorkoutRunnerMode.programWorkout);
      expect(state.session, isNotNull);
    });

    test('returns blocked state when programId is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.programWorkout,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: 'pw-1',
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.blocked);
    });

    test('returns blocked state when programWorkoutId is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.programWorkout,
          savedWorkoutId: null,
          programId: 'prog-1',
          programWorkoutId: null,
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.blocked);
    });

    test('returns failure state when start throws', () async {
      fakeStart.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.programWorkout,
          savedWorkoutId: null,
          programId: 'prog-1',
          programWorkoutId: 'pw-1',
        )).notifier,
      );
      final state = await controller.future;

      expect(state.phase, WorkoutRunnerPhase.failure);
    });
  });

  group('resumeRecoveredSession', () {
    test('transitions to ready with resume decision', () async {
      fakeLoad.sessionToReturn = _sampleSession().copyWith(
        durationSeconds: 120,
      );
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.resumeRecoveredSession();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.resumeDecision, WorkoutRunnerResumeDecision.resume);
      expect(state.session!.durationSeconds, isNull);
      expect(fakeSave.saveCallCount, 1);
      expect(fakeSave.lastSavedSession!.durationSeconds, isNull);
    });

    test('does nothing when no recovered session', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.resumeRecoveredSession();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.resumeDecision, isNull);
    });
  });

  group('discardRecoveredSession', () {
    test('abandons session and transitions to ready', () async {
      fakeLoad.sessionToReturn = _sampleSession();
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.discardRecoveredSession();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.resumeDecision, WorkoutRunnerResumeDecision.discard);
      expect(state.session, isNull);
      expect(fakeAbandon.lastAbandonedId, 'session-1');
    });

    test('does nothing when no recovered session', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.discardRecoveredSession();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.resumeDecision, isNull);
      expect(fakeAbandon.lastAbandonedId, isNull);
    });
  });

  group('updateSet', () {
    test('updates a specific set in the session', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: _sampleSession().exercises[0].sets[0].copyWith(
          actualReps: 10,
          actualWeightKg: 65.0,
        ),
      );

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      final updatedSet = state.session!.exercises[0].sets[0];
      expect(updatedSet.actualReps, 10);
      expect(updatedSet.actualWeightKg, 65.0);
    });

    test('does nothing when session is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: _sampleSession().exercises[0].sets[0],
      );

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.session, isNull);
    });
  });

  group('addSet', () {
    test('appends an incomplete set from the final prescription', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final argument = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider(argument).notifier,
      );
      await controller.future;

      await controller.addSet(exerciseId: 'ex-1');

      final sets = container
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .requireValue
          .session!
          .exercises
          .first
          .sets;
      expect(sets, hasLength(3));
      expect(sets.last.id, isNot(sets[1].id));
      expect(sets.last.setIndex, 2);
      expect(sets.last.setType, sets[1].setType);
      expect(sets.last.prescribedWeightKg, sets[1].prescribedWeightKg);
      expect(sets.last.prescribedRepsMin, sets[1].prescribedRepsMin);
      expect(sets.last.prescribedRepsMax, sets[1].prescribedRepsMax);
      expect(sets.last.actualWeightKg, isNull);
      expect(sets.last.actualReps, isNull);
      expect(sets.last.completed, isFalse);
      expect(sets.last.skipped, isFalse);
    });

    test('appends one incomplete set to each selected exercise', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final argument = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider(argument).notifier,
      );
      await controller.future;

      await controller.addSetToExercises(exerciseIds: ['ex-1', 'ex-2']);

      final exercises = container
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .requireValue
          .session!
          .exercises;

      expect(exercises[0].sets, hasLength(3));
      expect(exercises[0].sets.last.setIndex, 2);
      expect(exercises[0].sets.last.prescribedWeightKg, 60);
      expect(exercises[0].sets.last.prescribedRepsMin, 8);
      expect(exercises[0].sets.last.prescribedRepsMax, 12);
      expect(exercises[0].sets.last.completed, isFalse);

      expect(exercises[1].sets, hasLength(2));
      expect(exercises[1].sets.last.setIndex, 1);
      expect(exercises[1].sets.last.exerciseId, 2);
      expect(exercises[1].sets.last.completed, isFalse);
    });
  });

  group('substituteExercise', () {
    test(
      'swaps identity, keeps completed set attribution, resets pending sets',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final argument = (
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        );
        final subscription = container.listen(
          AppProviders.workoutRunnerControllerProvider(argument),
          (_, _) {},
        );
        addTearDown(subscription.close);
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider(argument).notifier,
        );
        await controller.future;

        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises.first.sets.first.copyWith(
            actualReps: 10,
            actualWeightKg: 60,
          ),
        );
        await controller.toggleSetCompleted(
          exerciseId: 'ex-1',
          setId: 'set-1',
          completed: true,
        );
        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-2',
          updatedSet: _sampleSession().exercises[0].sets[1].copyWith(
            actualReps: 9,
            actualWeightKg: 61,
          ),
        );

        await controller.substituteExercise(
          sessionExerciseId: 'ex-1',
          replacementExerciseId: 99,
          replacementExerciseName: 'Dumbbell Bench Press',
        );

        final session = container
            .read(AppProviders.workoutRunnerControllerProvider(argument))
            .requireValue
            .session!;
        final swapped = session.exercises.first;
        expect(swapped.id, 'ex-1');
        expect(swapped.exerciseId, 99);
        expect(swapped.exerciseName, 'Dumbbell Bench Press');

        final completedSet = swapped.sets[0];
        expect(completedSet.id, 'set-1');
        expect(completedSet.completed, isTrue);
        expect(completedSet.exerciseId, 1);

        final pendingSet = swapped.sets[1];
        expect(pendingSet.id, 'set-2');
        expect(pendingSet.exerciseId, 99);
        expect(pendingSet.completed, isFalse);
        expect(pendingSet.skipped, isFalse);
        expect(pendingSet.actualReps, isNull);
        expect(pendingSet.actualWeightKg, isNull);
        expect(pendingSet.prescribedWeightKg, 60.0);
        expect(pendingSet.prescribedRepsMin, 8);
        expect(pendingSet.prescribedRepsMax, 12);
        expect(pendingSet.setIndex, 1);

        final untouched = session.exercises[1];
        expect(untouched.exerciseId, 2);
        expect(untouched.exerciseName, 'Overhead Press');
        expect(untouched.sets.single.exerciseId, 2);
      },
    );

    for (final addRound in [false, true]) {
      test(
        '${addRound ? 'adding a round' : 'adding a set'} after a completed-exercise swap attributes new work to the replacement',
        () async {
          final container = createContainer();
          addTearDown(container.dispose);
          const argument = (
            mode: WorkoutRunnerMode.savedWorkout,
            savedWorkoutId: 'sw-1',
            programId: null,
            programWorkoutId: null,
          );
          final provider = AppProviders.workoutRunnerControllerProvider(
            argument,
          );
          container.listen(provider, (_, _) {});
          final controller = container.read(provider.notifier);
          await controller.future;
          for (final set in _sampleSession().exercises.first.sets) {
            await controller.updateSet(
              exerciseId: 'ex-1',
              setId: set.id,
              updatedSet: set.copyWith(actualReps: 8, actualWeightKg: 60),
            );
            await controller.toggleSetCompleted(
              exerciseId: 'ex-1',
              setId: set.id,
              completed: true,
            );
          }
          final original = container
              .read(provider)
              .requireValue
              .session!
              .exercises
              .first
              .sets;

          await controller.substituteExercise(
            sessionExerciseId: 'ex-1',
            replacementExerciseId: 99,
            replacementExerciseName: 'Dumbbell Bench Press',
          );
          if (addRound) {
            await controller.addSetToExercises(exerciseIds: ['ex-1']);
          } else {
            await controller.addSet(exerciseId: 'ex-1');
          }

          final exercise = container
              .read(provider)
              .requireValue
              .session!
              .exercises
              .first;
          expect(exercise.exerciseId, 99);
          expect(exercise.sets, hasLength(3));
          expect(exercise.sets.take(2), original);
          expect(
            original.every((set) => set.completed && set.exerciseId == 1),
            isTrue,
          );
          final added = exercise.sets.last;
          expect(added.exerciseId, 99);
          expect(added.completed, isFalse);
          expect(added.skipped, isFalse);
          expect(added.actualReps, isNull);
          expect(added.actualWeightKg, isNull);
          expect(added.setIndex, 2);
        },
      );
    }

    test('does nothing for the same exercise or a paused session', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final argument = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider(argument).notifier,
      );
      await controller.future;

      await controller.substituteExercise(
        sessionExerciseId: 'ex-1',
        replacementExerciseId: 1,
        replacementExerciseName: 'Ignored',
      );

      var exercise = container
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .requireValue
          .session!
          .exercises
          .first;
      expect(exercise.exerciseId, 1);
      expect(exercise.exerciseName, 'Bench Press');

      await controller.pauseWorkout();
      await controller.substituteExercise(
        sessionExerciseId: 'ex-1',
        replacementExerciseId: 99,
        replacementExerciseName: 'Dumbbell Bench Press',
      );

      final state = container
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.paused);
      exercise = state.session!.exercises.first;
      expect(exercise.exerciseId, 1);
      expect(exercise.exerciseName, 'Bench Press');
    });
  });

  group('toggleSetCompleted', () {
    test('marks a set completed and clears skipped', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: _sampleSession().exercises.first.sets.first.copyWith(
          actualReps: 10,
          actualWeightKg: 60,
        ),
      );
      await controller.toggleSetCompleted(
        exerciseId: 'ex-1',
        setId: 'set-1',
        completed: true,
      );

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      final updatedSet = state.session!.exercises[0].sets[0];
      expect(updatedSet.completed, isTrue);
      expect(updatedSet.skipped, isFalse);
    });
  });

  group('toggleSetSkipped', () {
    test('marks a set skipped and clears completed', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.toggleSetSkipped(
        exerciseId: 'ex-1',
        setId: 'set-1',
        skipped: true,
      );

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      final updatedSet = state.session!.exercises[0].sets[0];
      expect(updatedSet.skipped, isTrue);
      expect(updatedSet.completed, isFalse);
    });
  });

  group('pause and continue', () {
    test('pauseWorkout sets phase to paused', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.pauseWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.paused);
      expect(state.session!.durationSeconds, isNotNull);
      expect(state.session!.durationSeconds, greaterThanOrEqualTo(0));
    });

    test('continueWorkout sets phase to ready', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.pauseWorkout();
      await controller.continueWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.session!.durationSeconds, isNull);
      expect(fakeSave.saveCallCount, 2);
      expect(fakeSave.lastSavedSession!.durationSeconds, isNull);
    });
  });

  group('saveProgress', () {
    test(
      'preserves and persists a set edit made while save is pending',
      () async {
        final pendingSave = Completer<void>();
        fakeSave.pendingSave = pendingSave;
        final container = createContainer();
        addTearDown(container.dispose);
        final argument = (
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        );
        final subscription = container.listen(
          AppProviders.workoutRunnerControllerProvider(argument),
          (_, _) {},
        );
        addTearDown(subscription.close);
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider(argument).notifier,
        );
        await controller.future;

        final saveFuture = controller.saveProgress();
        await Future<void>.delayed(Duration.zero);
        final set = container
            .read(AppProviders.workoutRunnerControllerProvider(argument))
            .requireValue
            .session!
            .exercises
            .first
            .sets
            .first;
        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: set.id,
          updatedSet: set.copyWith(actualReps: 11),
        );
        pendingSave.complete();
        await saveFuture;

        final state = container
            .read(AppProviders.workoutRunnerControllerProvider(argument))
            .requireValue;
        expect(state.phase, WorkoutRunnerPhase.ready);
        expect(state.session!.exercises.first.sets.first.actualReps, 11);

        await Future<void>.delayed(const Duration(seconds: 3));

        expect(fakeSave.saveCallCount, 2);
        expect(
          fakeSave.lastSavedSession!.exercises.first.sets.first.actualReps,
          11,
        );
      },
      timeout: const Timeout(Duration(seconds: 10)),
    );

    test('saves and returns to ready', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.saveProgress();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.ready);
    });

    test('sets failure when save throws', () async {
      fakeSave.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.saveProgress();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.failure);
    });

    test('does nothing when session is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.saveProgress();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.ready);
    });
  });

  group('auto-save', () {
    test(
      'triggers save after debounce when set is updated',
      () async {
        fakeSave.saveCallCount = 0;
        final container = createContainer();
        final subscription = container.listen(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.savedWorkout,
            savedWorkoutId: 'sw-1',
            programId: null,
            programWorkoutId: null,
          )),
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.savedWorkout,
            savedWorkoutId: 'sw-1',
            programId: null,
            programWorkoutId: null,
          )).notifier,
        );
        await controller.future;

        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises[0].sets[0].copyWith(
            actualReps: 10,
          ),
        );

        expect(fakeSave.saveCallCount, 0);

        await Future.delayed(const Duration(seconds: 3));

        expect(fakeSave.saveCallCount, 1);
        expect(fakeSave.lastSavedSession, isNotNull);
      },
      timeout: const Timeout(Duration(seconds: 10)),
    );

    test(
      'rapid edits only trigger one save',
      () async {
        fakeSave.saveCallCount = 0;
        final container = createContainer();
        final subscription = container.listen(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.savedWorkout,
            savedWorkoutId: 'sw-1',
            programId: null,
            programWorkoutId: null,
          )),
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);
        final controller = container.read(
          AppProviders.workoutRunnerControllerProvider((
            mode: WorkoutRunnerMode.savedWorkout,
            savedWorkoutId: 'sw-1',
            programId: null,
            programWorkoutId: null,
          )).notifier,
        );
        await controller.future;

        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises[0].sets[0].copyWith(
            actualReps: 10,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));

        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises[0].sets[0].copyWith(
            actualReps: 12,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));

        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises[0].sets[0].copyWith(
            actualReps: 8,
          ),
        );

        await Future.delayed(const Duration(seconds: 3));

        expect(fakeSave.saveCallCount, 1);
      },
      timeout: const Timeout(Duration(seconds: 10)),
    );
  });

  group('completeWorkout', () {
    test('untouched session cannot be saved as a completed workout', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      const args = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final provider = AppProviders.workoutRunnerControllerProvider(args);
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);
      await controller.future;

      await controller.completeWorkout();

      final state = container.read(provider).requireValue;
      expect(state.errorCode, 'invalid_completed_sets');
      expect(state.phase, WorkoutRunnerPhase.ready);
      expect(state.session!.status, WorkoutSessionStatus.inProgress);
      expect(state.session!.completedAt, isNull);
      expect(fakeSave.saveCallCount, 0);
      expect(fakeComplete.calls, 0);
      expect(fakeAbandon.calls, 0);
    });

    test(
      'completed flag with missing actuals blocks persistence until corrected',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        const args = (
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        );
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: 'set-1',
          updatedSet: _sampleSession().exercises.first.sets.first.copyWith(
            completed: true,
            actualReps: 10,
          ),
        );

        await controller.completeWorkout();

        final blocked = container.read(provider).requireValue;
        expect(blocked.errorCode, 'invalid_completed_sets');
        expect(blocked.session!.status, WorkoutSessionStatus.inProgress);
        expect(blocked.session!.completedAt, isNull);
        expect(fakeSave.saveCallCount, 0);
        expect(fakeComplete.calls, 0);
        expect(fakeAbandon.calls, 0);

        await _CompletionSetup.recordFirstSet(controller);
        await controller.completeWorkout();

        expect(fakeComplete.calls, 1);
        expect(
          container.read(provider).requireValue.session!.status,
          WorkoutSessionStatus.completed,
        );
        expect(
          fakeSave.lastSavedSession!.exercises.first.sets.first.actualWeightKg,
          60,
        );
      },
    );

    test('completes session and sets phase to completed', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;
      await _CompletionSetup.recordFirstSet(controller);

      await controller.completeWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(fakeComplete.calls, 1);
      expect(state.phase, WorkoutRunnerPhase.completed);
      expect(state.session!.status, WorkoutSessionStatus.completed);
      expect(state.session!.completedAt, isNotNull);
      expect(state.session!.durationSeconds, greaterThan(0));
    });

    test('sets failure when complete throws', () async {
      fakeComplete.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;
      await _CompletionSetup.recordFirstSet(controller);

      await controller.completeWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(fakeComplete.calls, 1);
      expect(state.phase, WorkoutRunnerPhase.failure);
    });

    test('completion failure leaves session recoverable', () async {
      fakeComplete.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;
      await _CompletionSetup.recordFirstSet(controller);

      await controller.completeWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(fakeComplete.calls, 1);
      expect(state.phase, WorkoutRunnerPhase.failure);
      expect(state.session!.status, WorkoutSessionStatus.inProgress);
    });
  });

  group('cancelWorkout', () {
    test('abandons session and sets phase to completed', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.cancelWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.completed);
      expect(fakeAbandon.lastAbandonedId, 'session-1');
    });

    test('sets failure when abandon throws', () async {
      fakeAbandon.shouldThrow = true;
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.cancelWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.phase, WorkoutRunnerPhase.failure);
    });

    test('does nothing when session is null', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.cancelWorkout();

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.resume,
              savedWorkoutId: null,
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.session, isNull);
      expect(fakeAbandon.lastAbandonedId, isNull);
    });
  });

  group('persistence ordering and recovery', () {
    const args = (
      mode: WorkoutRunnerMode.savedWorkout,
      savedWorkoutId: 'sw-1',
      programId: null,
      programWorkoutId: null,
    );

    test(
      'completeWorkout waits for pending progress and saves latest edits once',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        await _CompletionSetup.recordFirstSet(controller);
        final pending = Completer<void>();
        fakeSave.pendingSave = pending;
        final firstSave = controller.saveProgress();
        final set = container
            .read(provider)
            .requireValue
            .session!
            .exercises
            .first
            .sets
            .first;
        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: set.id,
          updatedSet: set.copyWith(actualReps: 11),
        );
        final completing = controller.completeWorkout();
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.completing,
        );
        expect(fakeSave.saveCallCount, 1);
        expect(fakeComplete.calls, 0);
        await controller.completeWorkout();
        await controller.cancelWorkout();
        await controller.updateSet(
          exerciseId: 'ex-1',
          setId: set.id,
          updatedSet: set.copyWith(actualReps: 999),
        );
        pending.complete();
        await firstSave;
        await completing;
        expect(fakeSave.saveCallCount, 2);
        expect(
          fakeSave.lastSavedSession!.exercises.first.sets.first.actualReps,
          11,
        );
        expect(fakeComplete.calls, 1);
        expect(fakeAbandon.calls, 0);
        expect(
          container.read(provider).requireValue.session!.status,
          WorkoutSessionStatus.completed,
        );
      },
    );

    test('concurrent progress saves write snapshots in order', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final provider = AppProviders.workoutRunnerControllerProvider(args);
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);
      await controller.future;
      final pending = Completer<void>();
      fakeSave.pendingSave = pending;
      final first = controller.saveProgress();
      final set = _sampleSession().exercises.first.sets.first;
      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: set.id,
        updatedSet: set.copyWith(actualReps: 12),
      );
      final second = controller.saveProgress();
      expect(fakeSave.saveCallCount, 1);
      pending.complete();
      await Future.wait([first, second]);
      expect(fakeSave.snapshots.length, 2);
      expect(
        fakeSave.snapshots.first.exercises.first.sets.first.actualReps,
        isNull,
      );
      expect(fakeSave.snapshots.last.exercises.first.sets.first.actualReps, 12);
    });

    test(
      'failed final progress save prevents completion and retries the same metadata',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        await _CompletionSetup.recordFirstSet(controller);
        final draft = WorkoutRunnerCompletionDraft(
          sessionId: 'session-1',
          completedAt: DateTime(2026, 10, 24),
          durationSeconds: 300,
          notes: 'Controlled tempo',
          energyLevel: 4,
          perceivedDifficulty: 3,
        );
        fakeSave.shouldThrow = true;
        await controller.completeWorkout(draft);
        expect(fakeComplete.calls, 0);
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.failure,
        );
        fakeSave.shouldThrow = false;
        await controller.retryFailedOperation();
        expect(fakeComplete.calls, 1);
        expect(fakeComplete.lastDraft, same(draft));
        expect(fakeSave.lastSavedSession!.notes, 'Controlled tempo');
        expect(fakeSave.lastSavedSession!.energyLevel, 4);
        expect(fakeSave.lastSavedSession!.perceivedDifficulty, 3);
        expect(container.read(provider).requireValue.errorMessage, isNull);
      },
    );

    test(
      'pending completion rejects edits and duplicate or cross-operation persistence',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        await _CompletionSetup.recordFirstSet(controller);
        final pending = Completer<void>();
        fakeComplete.pending = pending;
        final completing = controller.completeWorkout();
        await Future<void>.delayed(Duration.zero);
        await controller.completeWorkout();
        await controller.cancelWorkout();
        await controller.pauseWorkout();
        await controller.addSet(exerciseId: 'ex-1');
        expect(fakeComplete.calls, 1);
        expect(fakeAbandon.calls, 0);
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.completing,
        );
        expect(
          container
              .read(provider)
              .requireValue
              .session!
              .exercises
              .first
              .sets
              .length,
          2,
        );
        pending.complete();
        await completing;
        await controller.completeWorkout();
        await controller.cancelWorkout();
        expect(fakeComplete.calls, 1);
        expect(fakeAbandon.calls, 0);
      },
    );

    test(
      'abandon waits for a pending save and cannot race completion',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        final pending = Completer<void>();
        fakeSave.pendingSave = pending;
        final saving = controller.saveProgress();
        final cancelling = controller.cancelWorkout();
        await controller.completeWorkout();
        expect(fakeAbandon.calls, 0);
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.cancelling,
        );
        pending.complete();
        await saving;
        await cancelling;
        expect(fakeAbandon.calls, 1);
        expect(fakeComplete.calls, 0);
        expect(
          container.read(provider).requireValue.session!.status,
          WorkoutSessionStatus.abandoned,
        );
      },
    );

    test(
      'failed completion retries completion and retains its draft',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        await _CompletionSetup.recordFirstSet(controller);
        fakeComplete.shouldThrow = true;
        final draft = WorkoutRunnerCompletionDraft(
          sessionId: 'session-1',
          completedAt: DateTime(2026, 10, 24),
          durationSeconds: 120,
          notes: 'Retained note',
        );
        await controller.completeWorkout(draft);
        expect(
          container.read(provider).requireValue.errorCode,
          'complete_failed',
        );
        fakeComplete.shouldThrow = false;
        await controller.retryFailedOperation();
        expect(fakeComplete.calls, 2);
        expect(fakeComplete.lastDraft, same(draft));
        expect(fakeAbandon.calls, 0);
        expect(
          container.read(provider).requireValue.session!.notes,
          'Retained note',
        );
      },
    );

    test(
      'failed abandon retries abandon without completing the session',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        fakeAbandon.shouldThrow = true;
        await controller.cancelWorkout();
        fakeAbandon.shouldThrow = false;
        await controller.retryFailedOperation();
        expect(fakeAbandon.calls, 2);
        expect(fakeComplete.calls, 0);
        expect(container.read(provider).requireValue.errorMessage, isNull);
      },
    );

    test(
      'pause save failure stays recoverable and preserves frozen duration',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        fakeSave.shouldThrow = true;
        await controller.pauseWorkout();
        final frozen = container
            .read(provider)
            .requireValue
            .session!
            .durationSeconds;
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.failure,
        );
        fakeSave.shouldThrow = false;
        await controller.retryFailedOperation();
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.paused,
        );
        expect(
          container.read(provider).requireValue.session!.durationSeconds,
          frozen,
        );
      },
    );

    for (final completing in [false, true]) {
      for (final fails in [false, true]) {
        test(
          '${completing ? 'complete' : 'abandon'} ${fails ? 'failure' : 'success'} settles after disposal',
          () async {
            final container = createContainer();
            final provider = AppProviders.workoutRunnerControllerProvider(args);
            container.listen(provider, (_, _) {});
            final controller = container.read(provider.notifier);
            await controller.future;
            if (completing) await _CompletionSetup.recordFirstSet(controller);
            final pending = Completer<void>();
            if (completing) {
              fakeComplete.pending = pending;
              fakeComplete.shouldThrow = fails;
            } else {
              fakeAbandon.pending = pending;
              fakeAbandon.shouldThrow = fails;
            }
            final operation = completing
                ? controller.completeWorkout()
                : controller.cancelWorkout();
            await Future<void>.delayed(Duration.zero);
            container.dispose();
            pending.complete();
            await expectLater(operation, completes);
          },
        );
      }
    }
  });

  group('pause transition and recovered discard', () {
    test('explicit pause blocks edits and finalization while saving', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      const args = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final provider = AppProviders.workoutRunnerControllerProvider(args);
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);
      await controller.future;
      final pending = Completer<void>();
      fakeSave.pendingSave = pending;
      final pausing = controller.pauseWorkout();
      expect(
        container.read(provider).requireValue.isChangingPauseState,
        isTrue,
      );
      await controller.addSet(exerciseId: 'ex-1');
      await controller.completeWorkout();
      await controller.cancelWorkout();
      expect(
        container
            .read(provider)
            .requireValue
            .session!
            .exercises
            .first
            .sets
            .length,
        2,
      );
      expect(fakeComplete.calls, 0);
      expect(fakeAbandon.calls, 0);
      pending.complete();
      await pausing;
      expect(
        container.read(provider).requireValue.phase,
        WorkoutRunnerPhase.paused,
      );
      expect(
        container.read(provider).requireValue.isChangingPauseState,
        isFalse,
      );
    });

    test('failed pause clears its busy flag before retry', () async {
      final container = createContainer();
      addTearDown(container.dispose);
      const args = (
        mode: WorkoutRunnerMode.savedWorkout,
        savedWorkoutId: 'sw-1',
        programId: null,
        programWorkoutId: null,
      );
      final provider = AppProviders.workoutRunnerControllerProvider(args);
      container.listen(provider, (_, _) {});
      final controller = container.read(provider.notifier);
      await controller.future;
      fakeSave.shouldThrow = true;
      await controller.pauseWorkout();
      expect(
        container.read(provider).requireValue.isChangingPauseState,
        isFalse,
      );
      fakeSave.shouldThrow = false;
      await controller.retryFailedOperation();
      expect(
        container.read(provider).requireValue.phase,
        WorkoutRunnerPhase.paused,
      );
    });

    test(
      'recovered discard failure retains recovery and retries abandonment',
      () async {
        fakeLoad.sessionToReturn = _sampleSession();
        final container = createContainer();
        addTearDown(container.dispose);
        const args = (
          mode: WorkoutRunnerMode.resume,
          savedWorkoutId: null,
          programId: null,
          programWorkoutId: null,
        );
        final provider = AppProviders.workoutRunnerControllerProvider(args);
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        await controller.future;
        fakeAbandon.shouldThrow = true;
        await controller.discardRecoveredSession();
        expect(
          container.read(provider).requireValue.hasRecoveredSession,
          isTrue,
        );
        expect(
          container.read(provider).requireValue.phase,
          WorkoutRunnerPhase.failure,
        );
        fakeAbandon.shouldThrow = false;
        await controller.retryFailedOperation();
        expect(fakeAbandon.calls, 2);
        expect(fakeComplete.calls, 0);
        expect(container.read(provider).requireValue.session, isNull);
        expect(
          container.read(provider).requireValue.resumeDecision,
          WorkoutRunnerResumeDecision.discard,
        );
      },
    );
  });

  group('updateSessionNotes', () {
    test('updates session notes', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updateSessionNotes('Great session');

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.session!.notes, 'Great session');
    });
  });

  group('updateEnergyLevel', () {
    test('updates energy level', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updateEnergyLevel(7);

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.session!.energyLevel, 7);
    });
  });

  group('updatePerceivedDifficulty', () {
    test('updates perceived difficulty', () async {
      final container = createContainer();
      final controller = container.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: WorkoutRunnerMode.savedWorkout,
          savedWorkoutId: 'sw-1',
          programId: null,
          programWorkoutId: null,
        )).notifier,
      );
      await controller.future;

      await controller.updatePerceivedDifficulty(6);

      final state = container
          .read(
            AppProviders.workoutRunnerControllerProvider((
              mode: WorkoutRunnerMode.savedWorkout,
              savedWorkoutId: 'sw-1',
              programId: null,
              programWorkoutId: null,
            )),
          )
          .requireValue;
      expect(state.session!.perceivedDifficulty, 6);
    });
  });

  group('exercise options', () {
    const argument = (
      mode: WorkoutRunnerMode.savedWorkout,
      savedWorkoutId: 'sw-1',
      programId: null,
      programWorkoutId: null,
    );
    final provider = AppProviders.workoutRunnerControllerProvider(argument);

    Future<(ProviderContainer, WorkoutRunnerController)> start() async {
      final container = createContainer();
      addTearDown(container.dispose);
      final sub = container.listen(provider, (_, _) {});
      addTearDown(sub.close);
      await container.read(provider.future);
      return (container, container.read(provider.notifier));
    }

    List<WorkoutRunnerExerciseItem> exercises(ProviderContainer c) =>
        c.read(provider).requireValue.session!.exercises;

    WorkoutRunnerSessionViewData superset() {
      final sample = _sampleSession();
      final third = sample.exercises.last.copyWith(
        id: 'ex-3',
        exerciseId: 3,
        exerciseName: 'Dip',
        sortOrder: 2,
        sets: [
          sample.exercises.last.sets.single.copyWith(
            id: 'set-4',
            exerciseId: 3,
          ),
        ],
      );
      return sample.copyWith(
        exercises: [
          sample.exercises[0].copyWith(supersetGroupId: 'g', supersetOrder: 0),
          sample.exercises[1].copyWith(supersetGroupId: 'g', supersetOrder: 1),
          third,
        ],
      );
    }

    test('remove with nothing logged drops the exercise', () async {
      final (container, controller) = await start();
      await controller.removeExercise('ex-1');

      final left = exercises(container);
      expect(left.map((e) => e.id), ['ex-2']);
      expect(left.single.sortOrder, 0);
      expect(fakeSave.lastSavedSession!.exercises, hasLength(1));
    });

    test('remove keeps logged sets and drops the rest', () async {
      final (container, controller) = await start();
      final first = exercises(container).first.sets.first;
      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: first.copyWith(actualReps: 8, actualWeightKg: 60),
      );
      await controller.toggleSetCompleted(
        exerciseId: 'ex-1',
        setId: 'set-1',
        completed: true,
      );
      await controller.removeExercise('ex-1');

      final kept = exercises(container).first;
      expect(kept.id, 'ex-1');
      expect(kept.sets.map((set) => set.id), ['set-1']);
      expect(kept.sets.single.completed, isTrue);
    });

    test('removing from a pair turns the partner into a single', () async {
      fakeStart.session = superset();
      final (container, controller) = await start();
      await controller.removeExercise('ex-1');

      final left = exercises(container);
      expect(left.map((e) => e.id), ['ex-2', 'ex-3']);
      expect(left.first.supersetGroupId, isNull);
      expect(left.first.supersetOrder, isNull);
    });

    test('reorder follows the given ids and ignores bad lists', () async {
      fakeStart.session = superset();
      final (container, controller) = await start();
      await controller.reorderExercises(['ex-3', 'ex-1', 'ex-2']);
      expect(exercises(container).map((e) => (e.id, e.sortOrder)), [
        ('ex-3', 0),
        ('ex-1', 1),
        ('ex-2', 2),
      ]);
      expect(exercises(container)[1].supersetGroupId, 'g');

      await controller.reorderExercises(['ex-1', 'ex-2']);
      await controller.reorderExercises(['ex-1', 'ex-1', 'ex-2']);
      expect(exercises(container).first.id, 'ex-3');
    });

    test('rest applies to sets still to do, or only the next one', () async {
      final (container, controller) = await start();
      final first = exercises(container).first.sets.first;
      await controller.updateSet(
        exerciseId: 'ex-1',
        setId: 'set-1',
        updatedSet: first.copyWith(actualReps: 8, actualWeightKg: 60),
      );
      await controller.toggleSetCompleted(
        exerciseId: 'ex-1',
        setId: 'set-1',
        completed: true,
      );
      await controller.addSet(exerciseId: 'ex-1');

      await controller.setRest(
        exerciseId: 'ex-1',
        seconds: 150,
        allRemaining: false,
      );
      expect(exercises(container).first.sets.map((s) => s.restSeconds), [
        null,
        150,
        null,
      ]);

      await controller.setRest(
        exerciseId: 'ex-1',
        seconds: 90,
        allRemaining: true,
      );
      expect(exercises(container).first.sets.map((s) => s.restSeconds), [
        null,
        90,
        90,
      ]);
      expect(exercises(container).last.sets.single.restSeconds, isNull);
    });
  });
}
