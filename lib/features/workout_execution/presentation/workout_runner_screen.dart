import 'dart:async';

import 'package:aedify/core/device/screen_awake.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_policy.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart';
import 'package:aedify/features/workout_execution/application/workout_runner_controller.dart';
import 'package:aedify/features/workout_execution/application/workout_runner_phase.dart';
import 'package:aedify/features/workout_execution/application/workout_runner_state.dart';
import 'package:aedify/features/workout_execution/domain/workout_duration_resolver.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_block.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_mode.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_launch_strings.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_completion_draft.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/cancel_workout_dialog.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/finish_workout_sheet.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_active_view.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_error_banner.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_resume_banner.dart';
import 'package:aedify/features/workout_execution/application/runner_exercise_notes_provider.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/exercise_options_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/reorder_exercises_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/rest_timer_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/swap_exercise_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_note_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_style.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/rest_resolver.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_button_styles.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class WorkoutRunnerScreen extends ConsumerStatefulWidget {
  const WorkoutRunnerScreen.resume({
    super.key,
    this.launchedSessionId,
    this.finishDurationSeconds,
  }) : mode = WorkoutRunnerMode.resume,
       savedWorkoutId = null,
       programId = null,
       programWorkoutId = null;

  const WorkoutRunnerScreen.savedWorkout({
    super.key,
    required this.savedWorkoutId,
  }) : mode = WorkoutRunnerMode.savedWorkout,
       launchedSessionId = null,
       finishDurationSeconds = null,
       programId = null,
       programWorkoutId = null;

  const WorkoutRunnerScreen.programWorkout({
    super.key,
    required this.programId,
    required this.programWorkoutId,
  }) : mode = WorkoutRunnerMode.programWorkout,
       launchedSessionId = null,
       finishDurationSeconds = null,
       savedWorkoutId = null;

  final WorkoutRunnerMode mode;
  final String? savedWorkoutId;
  final String? programId;
  final String? programWorkoutId;
  final String? launchedSessionId;

  /// When set, the launched session is resumed and immediately finished with
  /// this duration (the recovery prompt's "Finish and save it").
  final int? finishDurationSeconds;

  @override
  ConsumerState<WorkoutRunnerScreen> createState() =>
      _WorkoutRunnerScreenState();
}

class _WorkoutRunnerScreenState extends ConsumerState<WorkoutRunnerScreen> {
  /// The screen stays on for as long as the workout screen is open, paused
  /// or not. Leaving it (finish, cancel, back) lets the phone sleep again.
  late final ScreenAwake _screenAwake;
  bool _showRestTimer = false;
  int _restSeconds = 90;
  int _restTimerSerial = 0;
  bool _hasNavigatedToCompletion = false;
  bool _exitSheetOpen = false;
  bool _hasResumedLaunch = false;

  @override
  void initState() {
    super.initState();
    _screenAwake = ref.read(AppProviders.screenAwakeProvider);
    unawaited(_screenAwake.enable());
  }

  @override
  void dispose() {
    unawaited(_screenAwake.disable());
    super.dispose();
  }

  ({
    WorkoutRunnerMode mode,
    String? savedWorkoutId,
    String? programId,
    String? programWorkoutId,
  })
  get _argument => (
    mode: widget.mode,
    savedWorkoutId: widget.savedWorkoutId,
    programId: widget.programId,
    programWorkoutId: widget.programWorkoutId,
  );

  bool get _isFinalizing {
    final state = ref
        .read(AppProviders.workoutRunnerControllerProvider(_argument))
        .asData
        ?.value;
    return state?.isChangingPauseState == true ||
        state?.phase == WorkoutRunnerPhase.completing ||
        state?.phase == WorkoutRunnerPhase.cancelling;
  }

  void _resetTransientUi() {
    if (!mounted) return;
    setState(() {
      _showRestTimer = false;
      _restSeconds = 90;
      _restTimerSerial++;
    });
  }

  void _startRestTimer(int seconds) {
    if (!mounted) return;
    setState(() {
      _restSeconds = seconds;
      _showRestTimer = true;
      _restTimerSerial++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final argument = _argument;
    final stateAsync = ref.watch(
      AppProviders.workoutRunnerControllerProvider(argument),
    );
    final currentState = stateAsync.asData?.value;

    if (!_hasResumedLaunch &&
        widget.launchedSessionId != null &&
        currentState?.hasRecoveredSession == true &&
        currentState?.session?.sessionId == widget.launchedSessionId) {
      _hasResumedLaunch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final controller = ref.read(
          AppProviders.workoutRunnerControllerProvider(argument).notifier,
        );
        await controller.resumeRecoveredSession();
        final duration = widget.finishDurationSeconds;
        if (duration == null || !mounted) return;
        await controller.completeWorkout(
          WorkoutRunnerCompletionDraft(
            sessionId: widget.launchedSessionId!,
            completedAt: DateTime.now(),
            durationSeconds: duration,
            notes: currentState?.session?.notes,
            energyLevel: currentState?.session?.energyLevel,
            perceivedDifficulty: currentState?.session?.perceivedDifficulty,
          ),
        );
      });
    }

    if (currentState?.phase == WorkoutRunnerPhase.completed &&
        currentState?.session?.status == WorkoutSessionStatus.completed &&
        currentState?.session != null &&
        !_hasNavigatedToCompletion) {
      _hasNavigatedToCompletion = true;
      final session = currentState!.session!;
      final allSetsResolved = session.exercises.every(
        (exercise) =>
            exercise.sets.every((set) => set.completed || set.skipped),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.pushReplacementNamed(
          allSetsResolved
              ? AppRoutes.sessionComplete().name
              : AppRoutes.finishEarlySummary().name,
          extra: session,
        );
      });
    }

    final hasActiveSession =
        currentState?.session != null &&
        !(currentState?.hasRecoveredSession ?? false) &&
        (currentState?.phase == WorkoutRunnerPhase.ready ||
            currentState?.phase == WorkoutRunnerPhase.paused ||
            currentState?.phase == WorkoutRunnerPhase.saving ||
            currentState?.phase == WorkoutRunnerPhase.completing ||
            currentState?.phase == WorkoutRunnerPhase.cancelling ||
            currentState?.phase == WorkoutRunnerPhase.failure);
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;

    Widget body = PopScope(
      canPop: !hasActiveSession && !_isFinalizing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !hasActiveSession) return;
        if (_isFinalizing) return;
        final session = currentState!.session!;
        final controller = ref.read(
          AppProviders.workoutRunnerControllerProvider(argument).notifier,
        );
        _showExitWorkoutSheet(context, session, controller);
      },
      child: Scaffold(
        backgroundColor: context.colorScheme.surface,
        body: stateAsync.when(
          loading: () => const _RunnerStatePage(child: _LoadingView()),
          error: (_, _) => _RunnerStatePage(
            child: _ProviderErrorView(
              onRetry: () => ref.invalidate(
                AppProviders.workoutRunnerControllerProvider(argument),
              ),
            ),
          ),
          data: (state) => _WorkoutRunnerBody(
            state: state,
            mode: widget.mode,
            savedWorkoutId: widget.savedWorkoutId,
            programId: widget.programId,
            programWorkoutId: widget.programWorkoutId,
            restSeconds: _restSeconds,
            restTimerSerial: _restTimerSerial,
            showRestTimer: _showRestTimer,
            onResetTransientUi: _resetTransientUi,
            onSetLogged: _startRestTimer,
            onDismissRestTimer: () => setState(() => _showRestTimer = false),
            onExitRequested: (session, controller) =>
                _showExitWorkoutSheet(context, session, controller),
            onFinishRequested: (session, controller) => _showExitWorkoutSheet(
              context,
              session,
              controller,
              withPause: false,
            ),
          ),
        ),
      ),
    );

    if (isIOS && hasActiveSession) {
      body = Stack(
        children: [
          body,
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: AppWorkoutRunnerTokens.edgeSwipeWidth,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity == null ||
                    details.primaryVelocity! <=
                        AppWorkoutRunnerTokens.edgeSwipeMinimumVelocity) {
                  return;
                }
                final session = currentState!.session!;
                final controller = ref.read(
                  AppProviders.workoutRunnerControllerProvider(
                    argument,
                  ).notifier,
                );
                _showExitWorkoutSheet(context, session, controller);
              },
            ),
          ),
        ],
      );
    }

    return body;
  }

  /// The Finish early sheet. From back / swipe ([withPause]) it also offers
  /// "Pause and leave".
  Future<void> _showExitWorkoutSheet(
    BuildContext context,
    WorkoutRunnerSessionViewData session,
    WorkoutRunnerController controller, {
    bool withPause = true,
  }) async {
    if (_exitSheetOpen || _isFinalizing) return;
    _exitSheetOpen = true;
    final elapsed = WorkoutDurationResolver.elapsedSeconds(
      startedAt: session.startedAt,
      accumulatedSeconds: session.durationSeconds,
    );
    final sessionWithDuration = session.copyWith(durationSeconds: elapsed);
    final unit =
        ref
            .read(AppProviders.profileControllerProvider)
            .asData
            ?.value
            .profile
            ?.preferredUnits ??
        PreferredUnit.metric;

    WorkoutRunnerPhase? phase() => ref
        .read(AppProviders.workoutRunnerControllerProvider(_argument))
        .asData
        ?.value
        .phase;

    try {
      await AppSheetPanel.show<void>(
        context,
        FinishWorkoutSheet(
          session: sessionWithDuration,
          unit: unit,
          onFinish: (reason) async {
            context.pop();
            _resetTransientUi();
            final completedAt = DateTime.now();
            await controller.completeWorkout(
              WorkoutRunnerCompletionDraft(
                sessionId: session.sessionId,
                completedAt: completedAt,
                durationSeconds: WorkoutDurationResolver.elapsedSeconds(
                  startedAt: session.startedAt,
                  accumulatedSeconds: session.durationSeconds,
                  now: completedAt,
                ),
                notes: reason,
                energyLevel: session.energyLevel,
                perceivedDifficulty: session.perceivedDifficulty,
              ),
            );
          },
          onKeepTraining: () => context.pop(),
          onPause: withPause
              ? () async {
                  context.pop();
                  await controller.pauseWorkout();
                  if (context.mounted && phase() == WorkoutRunnerPhase.paused) {
                    _RunnerNavigation.exit(context);
                  }
                }
              : null,
          onDiscard: () {
            context.pop();
            showDialog<void>(
              context: context,
              builder: (_) => CancelWorkoutDialog(
                onConfirm: () async {
                  _resetTransientUi();
                  await controller.cancelWorkout();
                  if (context.mounted &&
                      ref
                              .read(
                                AppProviders.workoutRunnerControllerProvider(
                                  _argument,
                                ),
                              )
                              .asData
                              ?.value
                              .session
                              ?.status ==
                          WorkoutSessionStatus.abandoned) {
                    _RunnerNavigation.exit(context);
                  }
                },
              ),
            );
          },
        ),
      );
    } finally {
      _exitSheetOpen = false;
    }
  }
}

class _WorkoutRunnerBody extends ConsumerWidget {
  const _WorkoutRunnerBody({
    required this.state,
    required this.mode,
    required this.savedWorkoutId,
    required this.programId,
    required this.programWorkoutId,
    required this.restSeconds,
    required this.restTimerSerial,
    required this.showRestTimer,
    required this.onResetTransientUi,
    required this.onSetLogged,
    required this.onDismissRestTimer,
    required this.onExitRequested,
    required this.onFinishRequested,
  });

  final WorkoutRunnerState state;
  final WorkoutRunnerMode mode;
  final String? savedWorkoutId;
  final String? programId;
  final String? programWorkoutId;
  final int restSeconds;
  final int restTimerSerial;
  final bool showRestTimer;
  final VoidCallback onResetTransientUi;
  final ValueChanged<int> onSetLogged;
  final VoidCallback onDismissRestTimer;
  final void Function(
    WorkoutRunnerSessionViewData session,
    WorkoutRunnerController controller,
  )
  onExitRequested;
  final void Function(
    WorkoutRunnerSessionViewData session,
    WorkoutRunnerController controller,
  )
  onFinishRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.isLoading ||
        state.isChangingPauseState ||
        state.phase == WorkoutRunnerPhase.cancelling ||
        state.phase == WorkoutRunnerPhase.completing) {
      return const _RunnerStatePage(allowExit: false, child: _LoadingView());
    }
    if (state.phase == WorkoutRunnerPhase.failure && state.session == null) {
      return _RunnerStatePage(
        child: WorkoutRunnerErrorBanner(
          message: state.errorMessage ?? AppStrings.workoutRunnerLoadFailed,
          onRetry: () => ref.invalidate(
            AppProviders.workoutRunnerControllerProvider((
              mode: mode,
              savedWorkoutId: savedWorkoutId,
              programId: programId,
              programWorkoutId: programWorkoutId,
            )),
          ),
        ),
      );
    }
    if (state.phase == WorkoutRunnerPhase.blocked) {
      return _RunnerStatePage(
        child: WorkoutRunnerErrorBanner(
          message: state.errorMessage ?? AppStrings.noActiveWorkout,
        ),
      );
    }
    if (state.phase == WorkoutRunnerPhase.completed) {
      return const SizedBox.shrink();
    }

    final argument = (
      mode: mode,
      savedWorkoutId: savedWorkoutId,
      programId: programId,
      programWorkoutId: programWorkoutId,
    );
    final controller = ref.read(
      AppProviders.workoutRunnerControllerProvider(argument).notifier,
    );

    Future<void> retryOperation() async {
      await controller.retryFailedOperation();
      if (!context.mounted) return;
      final after = ref
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .asData
          ?.value;
      if (after?.session?.status == WorkoutSessionStatus.abandoned ||
          after?.phase == WorkoutRunnerPhase.paused ||
          (state.hasRecoveredSession &&
              after?.session == null &&
              after?.phase == WorkoutRunnerPhase.ready)) {
        _RunnerNavigation.exit(context);
      }
    }

    if (state.hasRecoveredSession) {
      return SafeArea(
        child: WorkoutRunnerResumeBanner(
          session: state.session!,
          onResume: controller.resumeRecoveredSession,
          errorMessage: state.phase == WorkoutRunnerPhase.failure
              ? state.errorMessage
              : null,
          onRetry: retryOperation,
          onDiscard: () async {
            await controller.discardRecoveredSession();
            if (context.mounted &&
                ref
                        .read(
                          AppProviders.workoutRunnerControllerProvider(
                            argument,
                          ),
                        )
                        .asData
                        ?.value
                        .session ==
                    null) {
              _RunnerNavigation.exit(context);
            }
          },
        ),
      );
    }

    final session = state.session;
    if (session == null) {
      return const _RunnerStatePage(child: _NoActiveWorkoutView());
    }

    if (session.exercises.isEmpty) {
      return _EmptyWorkoutView(
        errorMessage: state.errorMessage,
        onAdd: () => _showAddExercisePicker(context, ref, controller, session),
        onClose: () => onExitRequested(session, controller),
      );
    }

    const blockResolver = WorkoutRunnerBlockResolver();
    final leadExercise =
        blockResolver.firstIncompleteExercise(session.exercises) ??
        session.exercises
            .where(
              (exercise) => exercise.sets.any(
                (set) =>
                    set.completed &&
                    !set.skipped &&
                    !WorkoutRunnerSetPolicy.canComplete(
                      set,
                      loggingType: exercise.loggingType,
                      currentExerciseId: exercise.exerciseId,
                    ),
              ),
            )
            .firstOrNull ??
        (session.source == SessionSource.standalone ||
                !session.exercises.any(
                  (exercise) =>
                      exercise.sets.any((set) => set.completed && !set.skipped),
                )
            ? session.exercises.lastOrNull
            : null);
    if (leadExercise == null) {
      if (state.phase == WorkoutRunnerPhase.failure) {
        return _RunnerStatePage(
          child: WorkoutRunnerErrorBanner(
            message:
                state.errorMessage ?? AppStrings.workoutRunnerCompleteFailed,
            onRetry: retryOperation,
          ),
        );
      }
      return _AutoCompleteWorkoutGuard(
        mode: mode,
        savedWorkoutId: savedWorkoutId,
        programId: programId,
        programWorkoutId: programWorkoutId,
        onResetTransientUi: onResetTransientUi,
      );
    }

    final block = blockResolver.blockFor(session.exercises, leadExercise);
    final activeSelection = blockResolver.firstIncompleteSet(block);
    final activeExercise = activeSelection?.exercise ?? leadExercise;
    final activeSet = activeSelection?.set;
    final canLogSet =
        activeSet != null &&
        WorkoutRunnerSetPolicy.canComplete(
          WorkoutRunnerSetPolicy.withTargets(activeSet),
          loggingType: activeExercise.loggingType,
        );

    Future<void> logActiveSet() async {
      final set = activeSet;
      if (set == null || !canLogSet) return;
      final setToComplete = set;
      await controller.toggleSetCompleted(
        exerciseId: activeExercise.id,
        setId: setToComplete.id,
        completed: true,
      );
      if (!context.mounted) return;
      final latestSession = ref
          .read(AppProviders.workoutRunnerControllerProvider(argument))
          .asData
          ?.value
          .session;
      if (latestSession == null ||
          !latestSession.exercises.any(
            (exercise) =>
                exercise.sets.any((set) => !set.completed && !set.skipped),
          )) {
        return;
      }
      if (!blockResolver.restAfterLog(block, activeExercise, setToComplete)) {
        return;
      }
      final effectiveRest = RestResolver.effectiveRest(
        setRest: setToComplete.restSeconds,
        exerciseRest: activeExercise.restBetweenExercisesSeconds,
      );
      onSetLogged(effectiveRest);
    }

    final blockTitle = block.isSuperset
        ? AppStrings.supersetBlockTitle(
            blockResolver.blockNumber(session.exercises, block),
          )
        : activeExercise.exerciseName;

    return WorkoutRunnerActiveView(
      session: session,
      block: block,
      activeExercise: activeExercise,
      activeSet: activeSet,
      blockTitle: blockTitle,
      showRestTimer: showRestTimer,
      restSeconds: restSeconds,
      restTimerSerial: restTimerSerial,
      isPaused: state.phase == WorkoutRunnerPhase.paused,
      errorMessage: state.errorMessage,
      onRetry: retryOperation,
      canLogSet: canLogSet,
      onClose: () => onExitRequested(session, controller),
      onContinue: controller.continueWorkout,
      onDismissRestTimer: onDismissRestTimer,
      onUpdateSet: (exerciseId, updatedSet) => controller.updateSet(
        exerciseId: exerciseId,
        setId: updatedSet.id,
        updatedSet: updatedSet,
      ),
      onToggleCompleted: (exerciseId, set, completed) =>
          controller.toggleSetCompleted(
            exerciseId: exerciseId,
            setId: set.id,
            completed: completed,
          ),
      onToggleSkipped: (exerciseId, set, skipped) =>
          controller.toggleSetSkipped(
            exerciseId: exerciseId,
            setId: set.id,
            skipped: skipped,
          ),
      onLogSet: logActiveSet,
      onUseSuggestedWeight: controller.useWeightSuggestion,
      onSubstitute: () =>
          _swapExercise(context, ref, controller, activeExercise, session),
      onReorder: () => _reorderExercises(context, controller, session),
      onExerciseNote: (exercise) => _editExerciseNote(context, ref, exercise),
      onRest: (exercise) => _chooseRest(context, controller, block, exercise),
      onRemove: (exercise) => _removeExercise(context, controller, exercise),
      onAddSet: () => block.isSuperset
          ? controller.addSetToExercises(
              exerciseIds: block.members.map((member) => member.id).toList(),
            )
          : controller.addSet(exerciseId: activeExercise.id),
      onAddNote: (exerciseId, set) {
        final exercise = block.members.firstWhere(
          (member) => member.id == exerciseId,
          orElse: () => activeExercise,
        );
        _showSetNoteSheet(context, controller, exercise, set);
      },
      onAddExercise: () =>
          _showAddExercisePicker(context, ref, controller, session),
      onShowExercise: (exerciseId) => context.pushNamed(
        AppRoutes.exerciseDetail().name,
        pathParameters: {'id': exerciseId.toString()},
      ),
      onFinish: () => onFinishRequested(session, controller),
    );
  }

  void _showAddExercisePicker(
    BuildContext context,
    WidgetRef ref,
    WorkoutRunnerController controller,
    WorkoutRunnerSessionViewData session,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddExerciseBottomSheet(
        excludedExerciseIds: session.exercises.map((e) => e.exerciseId),
        onSelectExercises: controller.addExercises,
      ),
    );
  }

  void _showSubstitutePicker(
    BuildContext context,
    WidgetRef ref,
    WorkoutRunnerController controller,
    WorkoutRunnerExerciseItem exercise,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => AddExerciseBottomSheet(
        excludedExerciseIds: [exercise.exerciseId],
        onSelectExercises: (selections) {
          if (selections.isEmpty) return;
          final replacement = selections.first;
          controller.substituteExercise(
            sessionExerciseId: exercise.id,
            replacementExerciseId: replacement.exerciseId,
            replacementExerciseName: replacement.name,
            replacementLoggingType: ExerciseLoggingType.fromDbWithDefault(
              replacement.loggingType,
            ),
          );
        },
      ),
    );
  }

  void _showSetNoteSheet(
    BuildContext context,
    WorkoutRunnerController controller,
    WorkoutRunnerExerciseItem exercise,
    WorkoutRunnerSetItem set,
  ) {
    WorkoutNoteSheet.show(
      context,
      WorkoutNoteSheet(
        title: WorkoutSheetStrings.setNote,
        subtitle: ExerciseOptionsSheet.subtitle(exercise, set),
        label: AppStrings.setNotes,
        initialNote: set.notes,
        onSave: (note) async {
          await controller.updateSet(
            exerciseId: exercise.id,
            setId: set.id,
            updatedSet: _WorkoutRunnerSetMutations.copyWithNote(set, note),
          );
          return true;
        },
      ),
    );
  }

  /// Similar exercises first; "Search all exercises" opens the picker.
  Future<void> _swapExercise(
    BuildContext context,
    WidgetRef ref,
    WorkoutRunnerController controller,
    WorkoutRunnerExerciseItem exercise,
    WorkoutRunnerSessionViewData session,
  ) async {
    final choice = await SwapExerciseSheet.show(
      context,
      exerciseId: exercise.exerciseId,
      excludedExerciseIds: {
        for (final member in session.exercises) member.exerciseId,
      },
    );
    if (!context.mounted) return;
    switch (choice) {
      case SwapToExercise(exercise: final replacement):
        await controller.substituteExercise(
          sessionExerciseId: exercise.id,
          replacementExerciseId: replacement.id,
          replacementExerciseName: replacement.name,
          replacementLoggingType: replacement.loggingType,
        );
      case SwapSearchAll():
        _showSubstitutePicker(context, ref, controller, exercise);
      case null:
        break;
    }
  }

  Future<void> _reorderExercises(
    BuildContext context,
    WorkoutRunnerController controller,
    WorkoutRunnerSessionViewData session,
  ) async {
    final order = await ReorderExercisesSheet.show(context, session.exercises);
    if (order != null) await controller.reorderExercises(order);
  }

  /// The exercise's own note: saved on the exercise and shown in the
  /// workout screen and on Exercise detail.
  Future<void> _editExerciseNote(
    BuildContext context,
    WidgetRef ref,
    WorkoutRunnerExerciseItem exercise,
  ) async {
    final provider = RunnerExerciseNotes.provider(exercise.exerciseId);
    String? initial;
    try {
      initial = await ref.read(provider.future);
    } on Object {
      initial = null;
    }
    if (!context.mounted) return;
    await WorkoutNoteSheet.show(
      context,
      WorkoutNoteSheet(
        title: WorkoutSheetStrings.noteTitle,
        subtitle: exercise.exerciseName,
        initialNote: initial,
        onSave: (note) async {
          try {
            await ref
                .read(AppProviders.exerciseNotesRepositoryProvider)
                .saveNotes(exerciseId: exercise.exerciseId, notes: note ?? '');
          } on Object {
            return false;
          }
          ref.invalidate(provider);
          ref.invalidate(
            AppProviders.exerciseDetailControllerProvider(exercise.exerciseId),
          );
          return true;
        },
      ),
    );
  }

  Future<void> _chooseRest(
    BuildContext context,
    WorkoutRunnerController controller,
    WorkoutRunnerBlock block,
    WorkoutRunnerExerciseItem exercise,
  ) async {
    final next = exercise.sets
        .where((set) => !set.completed && !set.skipped)
        .firstOrNull;
    final choice = await RestTimerSheet.show(
      context,
      currentSeconds: RestResolver.effectiveRest(
        setRest: next?.restSeconds,
        exerciseRest: exercise.restBetweenExercisesSeconds,
      ),
      inSuperset: block.isSuperset,
    );
    if (choice == null) return;
    await controller.setRest(
      exerciseId: exercise.id,
      seconds: choice.seconds,
      allRemaining: choice.allRemaining,
    );
  }

  /// Asks first only when sets were logged; they stay in the workout.
  Future<void> _removeExercise(
    BuildContext context,
    WorkoutRunnerController controller,
    WorkoutRunnerExerciseItem exercise,
  ) async {
    final logged = exercise.sets.where((set) => set.completed).length;
    if (logged > 0) {
      final confirmed = await AppDialog.confirm(
        context,
        icon: OutlinedSvgAssets.trash,
        tone: AppDialogTone.ember,
        destructive: true,
        title: WorkoutSheetStrings.removeTitle(exercise.exerciseName),
        message: WorkoutSheetStrings.removeBody(logged),
        confirmLabel: WorkoutSheetStrings.removeConfirm,
        cancelLabel: WorkoutSheetStrings.keepExercise,
        confirmKey: const Key('workout_runner_remove_confirm'),
      );
      if (!confirmed) return;
    }
    await controller.removeExercise(exercise.id);
  }
}

class _EmptyWorkoutView extends StatelessWidget {
  const _EmptyWorkoutView({
    required this.onAdd,
    required this.onClose,
    this.errorMessage,
  });
  final VoidCallback onAdd;
  final VoidCallback onClose;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onClose,
                tooltip: AppStrings.close,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(
                    AppWorkoutHistoryTokens.controlSize,
                  ),
                  backgroundColor: context.colorScheme.surfaceContainerLow,
                ),
                icon: SvgPicture.asset(
                  OutlinedSvgAssets.xMark,
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  colorFilter: ColorFilter.mode(
                    context.colorScheme.onSurface,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: Text(
                  WorkoutLaunchStrings.standaloneName,
                  style: AppTextStyles.labelMd.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppWorkoutHistoryTokens.maxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: AppWorkoutHistoryTokens.heroIconSize,
                        height: AppWorkoutHistoryTokens.heroIconSize,
                        decoration: BoxDecoration(
                          color: context.colorScheme.secondary.withValues(
                            alpha: AppWorkoutHistoryTokens.tintOpacity,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        alignment: Alignment.center,
                        child: SvgPicture.asset(
                          OutlinedSvgAssets.documentPlus,
                          width: AppSizing.iconLg,
                          height: AppSizing.iconLg,
                          colorFilter: ColorFilter.mode(
                            context.colorScheme.secondary,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    AppWhiteSpace.hLg,
                    Text(
                      WorkoutLaunchStrings.emptyTitle,
                      style: AppTextStyles.headlineLgMobile.copyWith(
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hSm,
                    Text(
                      WorkoutLaunchStrings.emptyMessage,
                      style: AppTextStyles.bodyMd.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    AppWhiteSpace.hXl,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.lg,
                      ),
                      decoration: BoxDecoration(
                        color: context.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: const Column(
                        children: [
                          _EmptyWorkoutStep(
                            asset: OutlinedSvgAssets.bookOpen,
                            title: WorkoutLaunchStrings.chooseExercises,
                            message: WorkoutLaunchStrings.chooseExercisesHint,
                          ),
                          AppWhiteSpace.hLg,
                          _EmptyWorkoutStep(
                            asset: OutlinedSvgAssets.pencilSquare,
                            title: WorkoutLaunchStrings.logAtYourPace,
                            message: WorkoutLaunchStrings.logAtYourPaceHint,
                          ),
                        ],
                      ),
                    ),
                    if (errorMessage != null) ...[
                      AppWhiteSpace.hLg,
                      WorkoutRunnerErrorBanner(message: errorMessage!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('empty_workout_add_exercises'),
              onPressed: onAdd,
              style: AppButtonStyles.primary(
                context,
                minimumHeight: AppSizing.homePrimaryActionHeight,
              ),
              icon: SvgPicture.asset(
                OutlinedSvgAssets.plus,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(
                  AppButtonStyles.primaryForeground(context),
                  BlendMode.srcIn,
                ),
              ),
              label: const Text(WorkoutLaunchStrings.addExercises),
            ),
          ),
        ),
      ],
    ),
  );
}

class _EmptyWorkoutStep extends StatelessWidget {
  const _EmptyWorkoutStep({
    required this.asset,
    required this.title,
    required this.message,
  });
  final String asset;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: AppWorkoutHistoryTokens.iconTileSize,
        height: AppWorkoutHistoryTokens.iconTileSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: SvgPicture.asset(
          asset,
          width: AppSizing.iconSm,
          height: AppSizing.iconSm,
          colorFilter: ColorFilter.mode(
            context.colorScheme.secondary,
            BlendMode.srcIn,
          ),
        ),
      ),
      AppWhiteSpace.wMd,
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.labelMd.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
            AppWhiteSpace.hXs,
            Text(
              message,
              style: AppTextStyles.bodySm.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _AutoCompleteWorkoutGuard extends ConsumerStatefulWidget {
  const _AutoCompleteWorkoutGuard({
    required this.mode,
    required this.savedWorkoutId,
    required this.programId,
    required this.programWorkoutId,
    required this.onResetTransientUi,
  });

  final WorkoutRunnerMode mode;
  final String? savedWorkoutId;
  final String? programId;
  final String? programWorkoutId;
  final VoidCallback onResetTransientUi;

  @override
  ConsumerState<_AutoCompleteWorkoutGuard> createState() =>
      _AutoCompleteWorkoutGuardState();
}

class _AutoCompleteWorkoutGuardState
    extends ConsumerState<_AutoCompleteWorkoutGuard> {
  bool _didStart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _didStart) return;
      _didStart = true;
      widget.onResetTransientUi();
      final controller = ref.read(
        AppProviders.workoutRunnerControllerProvider((
          mode: widget.mode,
          savedWorkoutId: widget.savedWorkoutId,
          programId: widget.programId,
          programWorkoutId: widget.programWorkoutId,
        )).notifier,
      );
      await controller.completeWorkout();
    });
  }

  @override
  Widget build(BuildContext context) => const _LoadingView();
}

class _ProviderErrorView extends StatelessWidget {
  const _ProviderErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.workoutRunnerLoadFailed,
                textAlign: TextAlign.center,
                style: WorkoutRunnerStyle.body(context),
              ),
              AppWhiteSpace.hMd,
              FilledButton(
                onPressed: onRetry,
                child: const Text(AppStrings.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoActiveWorkoutView extends StatelessWidget {
  const _NoActiveWorkoutView();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            AppStrings.noActiveWorkout,
            textAlign: TextAlign.center,
            style: WorkoutRunnerStyle.body(context),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Center(
        child: CircularProgressIndicator(semanticsLabel: AppStrings.loading),
      ),
    );
  }
}

class _WorkoutRunnerSetMutations {
  _WorkoutRunnerSetMutations._();

  static WorkoutRunnerSetItem copyWithNote(
    WorkoutRunnerSetItem set,
    String? note,
  ) {
    return WorkoutRunnerSetItem(
      id: set.id,
      exerciseId: set.exerciseId,
      setIndex: set.setIndex,
      setType: set.setType,
      performedAt: set.performedAt,
      completed: set.completed,
      skipped: set.skipped,
      setIntent: set.setIntent,
      prescribedRepsMin: set.prescribedRepsMin,
      prescribedRepsMax: set.prescribedRepsMax,
      prescribedRepsExact: set.prescribedRepsExact,
      prescribedWeightKg: set.prescribedWeightKg,
      prescribedRpeMin: set.prescribedRpeMin,
      prescribedRpeMax: set.prescribedRpeMax,
      prescribedRir: set.prescribedRir,
      prescribedDurationSeconds: set.prescribedDurationSeconds,
      prescribedDistanceMeters: set.prescribedDistanceMeters,
      actualReps: set.actualReps,
      actualWeightKg: set.actualWeightKg,
      actualDurationSeconds: set.actualDurationSeconds,
      actualDistanceMeters: set.actualDistanceMeters,
      actualRpe: set.actualRpe,
      actualRir: set.actualRir,
      restSeconds: set.restSeconds,
      notes: note,
    );
  }
}

class _RunnerStatePage extends StatelessWidget {
  const _RunnerStatePage({required this.child, this.allowExit = true});
  final Widget child;
  final bool allowExit;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppWorkoutRunnerTokens.horizontalPadding,
              vertical: AppSpacing.sm,
            ),
            child: IconButton(
              tooltip: AppStrings.exitWorkout,
              onPressed: allowExit
                  ? () => _RunnerNavigation.exit(context)
                  : null,
              constraints: const BoxConstraints(
                minWidth: AppWorkoutRunnerTokens.controlSize,
                minHeight: AppWorkoutRunnerTokens.controlSize,
              ),
              icon: SvgPicture.asset(
                OutlinedSvgAssets.arrowLeft,
                width: AppSizing.iconMd,
                height: AppSizing.iconMd,
                colorFilter: ColorFilter.mode(
                  allowExit
                      ? context.colorScheme.onSurface
                      : context.colorScheme.outline,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

abstract final class _RunnerNavigation {
  static void exit(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.programmes().name);
    }
  }
}
