import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/workout_execution/application/weight_suggestion_providers.dart';
import 'package:aedify/features/workout_execution/domain/weight_suggestion.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_weight_suggestion.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_block.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/rest_timer_widget.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_error_banner.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_header.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_style.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_training_log.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_strings.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/features/workout_execution/application/rest_timer_preferences.dart';
import 'package:aedify/features/workout_execution/application/runner_exercise_notes_provider.dart';
import 'package:aedify/features/exercise_library/application/similar_exercises_provider.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the current exercise, set logging and rest controls within reach.
class WorkoutRunnerActiveView extends ConsumerStatefulWidget {
  const WorkoutRunnerActiveView({
    super.key,
    required this.session,
    required this.block,
    required this.activeExercise,
    required this.activeSet,
    required this.blockTitle,
    required this.showRestTimer,
    required this.restSeconds,
    required this.restTimerSerial,
    required this.isPaused,
    required this.canLogSet,
    required this.onClose,
    required this.onContinue,
    required this.onSubstitute,
    required this.onDismissRestTimer,
    required this.onUpdateSet,
    required this.onToggleCompleted,
    required this.onLogSet,
    required this.onAddSet,
    required this.onAddNote,
    required this.onShowExercise,
    required this.onFinish,
    this.onToggleSkipped,
    this.onUseSuggestedWeight,
    this.onAddExercise,
    this.onReorder,
    this.onExerciseNote,
    this.onRest,
    this.onRemove,
    this.errorMessage,
    this.onRetry,
  });

  /// Options-sheet actions; see [WorkoutRunnerTrainingLog].
  final VoidCallback? onReorder;
  final ValueChanged<WorkoutRunnerExerciseItem>? onExerciseNote;
  final ValueChanged<WorkoutRunnerExerciseItem>? onRest;
  final ValueChanged<WorkoutRunnerExerciseItem>? onRemove;

  final ValueChanged<WeightSuggestion>? onUseSuggestedWeight;
  final WorkoutRunnerSessionViewData session;
  final WorkoutRunnerBlock block;
  final WorkoutRunnerExerciseItem activeExercise;
  final WorkoutRunnerSetItem? activeSet;
  final String blockTitle;
  final bool showRestTimer;
  final int restSeconds;
  final int restTimerSerial;
  final bool isPaused;
  final bool canLogSet;
  final VoidCallback onClose;
  final VoidCallback onContinue;
  final VoidCallback onSubstitute;
  final VoidCallback onDismissRestTimer;
  final void Function(String exerciseId, WorkoutRunnerSetItem set) onUpdateSet;
  final void Function(
    String exerciseId,
    WorkoutRunnerSetItem set,
    bool completed,
  )
  onToggleCompleted;
  final void Function(
    String exerciseId,
    WorkoutRunnerSetItem set,
    bool skipped,
  )?
  onToggleSkipped;
  final Future<void> Function() onLogSet;
  final VoidCallback onAddSet;
  final VoidCallback? onAddExercise;
  final void Function(String exerciseId, WorkoutRunnerSetItem set) onAddNote;
  final ValueChanged<int> onShowExercise;
  final VoidCallback onFinish;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  ConsumerState<WorkoutRunnerActiveView> createState() =>
      _WorkoutRunnerActiveViewState();
}

class _WorkoutRunnerActiveViewState
    extends ConsumerState<WorkoutRunnerActiveView> {
  bool _logging = false;

  Future<void> _logSet() async {
    if (_logging || widget.isPaused || !widget.canLogSet) return;
    setState(() => _logging = true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      if (widget.showRestTimer) widget.onDismissRestTimer();
      await widget.onLogSet();
      if (mounted) HapticFeedback.lightImpact();
    } finally {
      if (mounted) setState(() => _logging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep chosen standalone estimate targets for the lifetime of this runner,
    // including while another exercise in a superset becomes active.
    if (widget.onUseSuggestedWeight != null) {
      ref.watch(
        WeightSuggestionProviders.targetsProvider(widget.session.sessionId),
      );
    }
    final enabled = !widget.isPaused && !_logging;
    final exerciseId = widget.activeExercise.exerciseId;
    final note = ref
        .watch(RunnerExerciseNotes.provider(exerciseId))
        .asData
        ?.value;
    final swapSuggestions = widget.block.isSuperset
        ? const <String>[]
        : [
            for (final item
                in ref
                        .watch(SimilarExercises.provider(exerciseId))
                        .asData
                        ?.value ??
                    const <ExerciseListItem>[])
              if (!widget.session.exercises.any(
                (member) => member.exerciseId == item.id,
              ))
                item.name,
          ];
    final upcoming = _UpNext.find(widget.session, widget.block);
    final activeSet = widget.activeSet;
    return _RunnerLayout(
      header: WorkoutRunnerHeader(
        workoutTitle: widget.session.name,
        workoutStartedAt: widget.session.startedAt,
        pausedDurationSeconds: widget.session.durationSeconds,
        isPaused: widget.isPaused,
        onClose: widget.onClose,
        onFinish: _logging ? null : widget.onFinish,
        progress: _UpNext.progress(widget.session, widget.block),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.errorMessage != null) ...[
            WorkoutRunnerErrorBanner(
              message: widget.errorMessage!,
              onRetry: widget.onRetry,
            ),
            AppWhiteSpace.hRoomy,
          ],
          if (widget.isPaused) ...[
            _PausedBanner(onContinue: widget.onContinue),
            AppWhiteSpace.hRoomy,
          ],
          if (widget.showRestTimer) ...[
            RestTimerWidget(
              key: ValueKey<String>(
                'workout_runner_rest_timer_${widget.restTimerSerial}',
              ),
              seconds: widget.restSeconds,
              onDismiss: widget.onDismissRestTimer,
              vibrate:
                  ref
                      .watch(RestTimerPreferences.vibrateProvider)
                      .asData
                      ?.value ??
                  true,
              sound:
                  ref.watch(RestTimerPreferences.soundProvider).asData?.value ??
                  true,
              alerts: ref.watch(RestTimerPreferences.alertsProvider),
            ),
            AppWhiteSpace.hRoomy,
          ],
          KeyedSubtree(
            key: const ValueKey<String>('workout_runner_current_exercise'),
            child: WorkoutRunnerTrainingLog(
              unit:
                  ref
                      .watch(AnalyticsViewProviders.unitsProvider)
                      .asData
                      ?.value ??
                  PreferredUnit.metric,
              block: widget.block,
              title: widget.blockTitle,
              activeSet: activeSet,
              enabled: enabled,
              canLogSet: widget.canLogSet && enabled,
              onUpdateSet: widget.onUpdateSet,
              onToggleCompleted: widget.onToggleCompleted,
              onToggleSkipped: widget.onToggleSkipped,
              onLogSet: _logSet,
              onAddSet: widget.onAddSet,
              onAddNote: widget.onAddNote,
              onShowExercise: widget.onShowExercise,
              onSubstitute: widget.block.isSuperset
                  ? null
                  : widget.onSubstitute,
              onReorder: widget.session.exercises.length > 1
                  ? widget.onReorder
                  : null,
              onExerciseNote: widget.onExerciseNote,
              onRest: widget.onRest,
              onRemove: widget.onRemove,
              swapSuggestions: swapSuggestions,
              exerciseNote: note,
              workoutNote: widget.activeExercise.notes,
              suggestion:
                  activeSet != null && widget.onUseSuggestedWeight != null
                  ? WorkoutRunnerWeightSuggestion(
                      key: ValueKey(
                        'weight_suggestion_${widget.session.sessionId}_${activeSet.id}',
                      ),
                      session: widget.session,
                      exercise: widget.activeExercise,
                      set: activeSet,
                      enabled: enabled,
                      onUse: widget.onUseSuggestedWeight!,
                    )
                  : null,
            ),
          ),
          if (widget.onAddExercise != null) ...[
            AppWhiteSpace.hSm,
            TextButton(
              key: const Key('workout_runner_add_exercise'),
              onPressed: enabled ? widget.onAddExercise : null,
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
                foregroundColor: context.semanticColors.blueText,
                textStyle: AppTextStyles.labelMd,
              ),
              child: const Text(AppStrings.addExercise),
            ),
          ],
          if (upcoming.isNotEmpty) ...[
            AppWhiteSpace.hRoomy,
            _UpNextList(
              entries: upcoming,
              onShowExercise: widget.onShowExercise,
            ),
          ],
        ],
      ),
    );
  }
}

class _RunnerLayout extends StatelessWidget {
  const _RunnerLayout({required this.header, required this.content});
  final Widget header;
  final Widget content;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scrollsHeader =
          constraints.maxHeight <
              AppWorkoutRunnerTokens.compactViewportHeight ||
          MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
              AppFontSizes.sm * AppWorkoutRunnerTokens.largeTextBreakpoint;
      return Column(
        children: [
          if (!scrollsHeader) header,
          Expanded(
            child: SingleChildScrollView(
              key: const ValueKey<String>('workout_runner_scroll_view'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  if (scrollsHeader) header,
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: AppWorkoutRunnerTokens.horizontalPadding,
                        right: AppWorkoutRunnerTokens.horizontalPadding,
                        top: AppSpacing.sm,
                        bottom: AppSpacing.lg,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth:
                                AppWorkoutRunnerTokens.innerMaxContentWidth,
                          ),
                          child: content,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner({required this.onContinue});
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.md,
    ),
    decoration: BoxDecoration(
      color: WorkoutRunnerStyle.selectedFill(context),
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.workoutInterrupted,
          style: WorkoutRunnerStyle.label(
            context,
          ).copyWith(color: WorkoutRunnerStyle.selectedForeground(context)),
        ),
        AppWhiteSpace.hSm,
        TextButton(
          onPressed: onContinue,
          style: TextButton.styleFrom(
            foregroundColor: WorkoutRunnerStyle.selectedForeground(context),
            minimumSize: const Size.fromHeight(
              AppWorkoutRunnerTokens.controlSize,
            ),
          ),
          child: const Text(AppStrings.continueWorkout),
        ),
      ],
    ),
  );
}

/// One upcoming exercise in the "Up next" list.
class _UpNextEntry {
  const _UpNextEntry({
    required this.exercise,
    required this.tag,
    required this.meta,
    required this.superset,
  });

  final WorkoutRunnerExerciseItem exercise;
  final String tag;
  final String? meta;
  final bool superset;
}

class _UpNextList extends StatelessWidget {
  const _UpNextList({required this.entries, required this.onShowExercise});

  final List<_UpNextEntry> entries;
  final ValueChanged<int> onShowExercise;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Column(
      key: const ValueKey<String>('workout_runner_next_exercise'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.xs,
            bottom: AppSpacing.xxs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              AppStrings.upNext,
              style: AppTextStyles.titleMd.copyWith(
                fontFamily: AppTextStyles.interTight,
                color: colors.onSurface,
              ),
            ),
          ),
        ),
        for (final entry in entries) ...[
          AppWhiteSpace.hSm,
          Material(
            color: colors.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppWorkoutRunnerTokens.upNextRadius,
              ),
              side: BorderSide(
                color: context.semanticColors.line,
                width: AppSizing.divider,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onShowExercise(entry.exercise.exerciseId),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.roomy,
                  vertical: AppSpacing.controlGap,
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppWorkoutRunnerTokens.upNextTagSize,
                      height: AppWorkoutRunnerTokens.upNextTagSize,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: entry.superset
                            ? context.semanticColors.irisSoft
                            : context.semanticColors.surface2,
                        borderRadius: BorderRadius.circular(
                          AppWorkoutRunnerTokens.upNextTagRadius,
                        ),
                      ),
                      child: Text(
                        entry.tag,
                        style: AppTextStyles.labelSm.copyWith(
                          fontFamily: AppTextStyles.interTight,
                          fontWeight: FontWeight.w600,
                          color: entry.superset
                              ? context.semanticColors.iris
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    AppWhiteSpace.wControlGap,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.exercise.exerciseName,
                            style: AppTextStyles.labelMd.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          if (entry.meta != null) ...[
                            AppWhiteSpace.hXxs,
                            Text(
                              entry.meta!,
                              style: AppTextStyles.labelSm.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

abstract final class _UpNext {
  static const _maxEntries = 3;
  static const _resolver = WorkoutRunnerBlockResolver();

  static bool _finished(WorkoutRunnerExerciseItem exercise) =>
      exercise.sets.isNotEmpty &&
      exercise.sets.every((set) => set.completed || set.skipped);

  static List<WorkoutRunnerProgressState> progress(
    WorkoutRunnerSessionViewData session,
    WorkoutRunnerBlock current,
  ) {
    final currentIds = current.members.map((member) => member.id).toSet();
    return [
      for (final exercise in session.exercises)
        if (currentIds.contains(exercise.id))
          WorkoutRunnerProgressState.current
        else if (_finished(exercise))
          WorkoutRunnerProgressState.done
        else
          WorkoutRunnerProgressState.todo,
    ];
  }

  static List<_UpNextEntry> find(
    WorkoutRunnerSessionViewData session,
    WorkoutRunnerBlock current,
  ) {
    final currentIds = current.members.map((member) => member.id).toSet();
    final entries = <_UpNextEntry>[];
    for (final indexed in session.exercises.indexed) {
      final exercise = indexed.$2;
      if (entries.length == _maxEntries) break;
      if (currentIds.contains(exercise.id)) continue;
      if (!exercise.sets.any((set) => !set.completed && !set.skipped)) {
        continue;
      }
      final block = _resolver.blockFor(session.exercises, exercise);
      final superset = block.isSuperset;
      final letter = superset ? _resolver.memberLetter(block, exercise) : null;
      final partner = superset
          ? block.members
                .where((member) => member.id != exercise.id)
                .map((member) => _resolver.memberLetter(block, member))
                .firstOrNull
          : null;
      entries.add(
        _UpNextEntry(
          exercise: exercise,
          tag: letter ?? '${indexed.$1 + 1}',
          superset: superset,
          meta: _meta(exercise, partner),
        ),
      );
    }
    return entries;
  }

  static String? _meta(WorkoutRunnerExerciseItem exercise, String? partner) {
    final working = exercise.sets
        .where((set) => set.setType == SetType.working)
        .toList();
    final reference = working.firstOrNull ?? exercise.sets.firstOrNull;
    if (reference == null) return null;
    final count = working.isEmpty ? exercise.sets.length : working.length;
    final reps = _reps(reference);
    final rpe = reference.prescribedRpeMin ?? reference.prescribedRpeMax;
    final parts = <String>[
      if (reps != null) WorkoutRunnerStrings.setsTarget(count, reps),
      if (partner != null)
        WorkoutRunnerStrings.supersetWith(partner)
      else if (rpe != null)
        '${AppStrings.rpe} ${_number(rpe)}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String? _reps(WorkoutRunnerSetItem set) {
    final exact = set.prescribedRepsExact;
    if (exact != null) return '$exact';
    final minimum = set.prescribedRepsMin;
    final maximum = set.prescribedRepsMax;
    if (minimum != null && maximum != null) {
      return minimum == maximum ? '$minimum' : '$minimum–$maximum';
    }
    if (minimum != null) return '$minimum+';
    if (maximum != null) return '≤$maximum';
    return null;
  }

  static String _number(num value) => value == value.truncateToDouble()
      ? value.toInt().toString()
      : value.toString();
}
