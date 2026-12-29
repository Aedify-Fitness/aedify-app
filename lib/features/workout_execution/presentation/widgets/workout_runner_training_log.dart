import 'dart:math' as math;

import 'package:aedify/features/workout_execution/domain/workout_runner_block.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/exercise_options_sheet.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_policy.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_runner_style.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/distance_formatter.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/domain/set_effort.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The current exercise card: title, target, options, the set grid with
/// per-row completion, an optional weight suggestion and "Add set".
class WorkoutRunnerTrainingLog extends StatefulWidget {
  const WorkoutRunnerTrainingLog({
    super.key,
    required this.block,
    required this.activeSet,
    required this.enabled,
    required this.canLogSet,
    required this.onUpdateSet,
    required this.onToggleCompleted,
    required this.onLogSet,
    required this.onAddSet,
    required this.onAddNote,
    required this.onShowExercise,
    this.title,
    this.onToggleSkipped,
    this.onSubstitute,
    this.onReorder,
    this.onExerciseNote,
    this.onRest,
    this.onRemove,
    this.swapSuggestions = const [],
    this.exerciseNote,
    this.workoutNote,
    this.suggestion,
    this.unit = PreferredUnit.metric,
  });

  final WorkoutRunnerBlock block;
  final WorkoutRunnerSetItem? activeSet;
  final bool enabled;
  final bool canLogSet;
  final void Function(String, WorkoutRunnerSetItem) onUpdateSet;
  final void Function(String, WorkoutRunnerSetItem, bool) onToggleCompleted;
  final Future<void> Function() onLogSet;
  final VoidCallback onAddSet;
  final void Function(String, WorkoutRunnerSetItem) onAddNote;
  final ValueChanged<int> onShowExercise;
  final void Function(String, WorkoutRunnerSetItem, bool)? onToggleSkipped;

  /// Card title; defaults to the block's exercise names.
  final String? title;

  /// Offered in the options sheet for single-exercise blocks.
  final VoidCallback? onSubstitute;

  /// Options-sheet actions; each row shows only when its callback is set.
  final VoidCallback? onReorder;
  final ValueChanged<WorkoutRunnerExerciseItem>? onExerciseNote;
  final ValueChanged<WorkoutRunnerExerciseItem>? onRest;
  final ValueChanged<WorkoutRunnerExerciseItem>? onRemove;

  /// Similar exercises named under "Swap exercise".
  final List<String> swapSuggestions;

  /// The person's own note on the exercise whose turn it is, shown under
  /// the title.
  final String? exerciseNote;

  /// The workout builder's note on the exercise whose turn it is.
  final String? workoutNote;

  /// Shown under the set grid (the weight-suggestion hint).
  final Widget? suggestion;

  /// Units weights and distances are typed and shown in.
  final PreferredUnit unit;

  @override
  State<WorkoutRunnerTrainingLog> createState() =>
      _WorkoutRunnerTrainingLogState();
}

class _WorkoutRunnerTrainingLogState extends State<WorkoutRunnerTrainingLog> {
  static const _resolver = WorkoutRunnerBlockResolver();
  bool _logging = false;
  final _tableScrollController = ScrollController();

  @override
  void dispose() {
    _tableScrollController.dispose();
    super.dispose();
  }

  bool get _enabled => widget.enabled && !_logging;

  Future<void> _logSet() async {
    if (!_enabled || !widget.canLogSet) return;
    setState(() => _logging = true);
    try {
      await widget.onLogSet();
    } finally {
      if (mounted) setState(() => _logging = false);
    }
  }

  Future<void> _showOptions(WorkoutRunnerBlockSet? activeRow) async {
    final exercise = activeRow?.exercise ?? widget.block.members.first;
    final set = activeRow?.set;
    final chosen = await ExerciseOptionsSheet.show(
      context,
      ExerciseOptionsSheet(
        exercise: exercise,
        activeSet: set,
        swapSuggestions: widget.swapSuggestions,
        hasExerciseNote: widget.exerciseNote?.trim().isNotEmpty ?? false,
        canSwap: !widget.block.isSuperset && widget.onSubstitute != null,
        canReorder: widget.onReorder != null,
        canSkip: widget.onToggleSkipped != null,
        canRemove: widget.onRemove != null,
      ),
    );
    if (!mounted || chosen == null || !_enabled) return;
    switch (chosen) {
      case ExerciseOptionAction.swap:
        widget.onSubstitute?.call();
      case ExerciseOptionAction.reorder:
        widget.onReorder?.call();
      case ExerciseOptionAction.exerciseNote:
        widget.onExerciseNote?.call(exercise);
      case ExerciseOptionAction.setNote:
        if (set != null) widget.onAddNote(exercise.id, set);
      case ExerciseOptionAction.rest:
        widget.onRest?.call(exercise);
      case ExerciseOptionAction.guide:
        widget.onShowExercise(exercise.exerciseId);
      case ExerciseOptionAction.skipSet:
        if (set != null) widget.onToggleSkipped?.call(exercise.id, set, true);
      case ExerciseOptionAction.remove:
        widget.onRemove?.call(exercise);
    }
  }

  @override
  Widget build(BuildContext context) => _RunnerUnitScope(
    unit: widget.unit,
    child: Builder(builder: _buildLog),
  );

  Widget _buildLog(BuildContext context) {
    final rows = _resolver.orderedSets(widget.block);
    final activeRow = rows
        .where((row) => row.set.id == widget.activeSet?.id)
        .firstOrNull;
    final colors = context.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = math.max(
          1.0,
          MediaQuery.textScalerOf(context).scale(AppFontSizes.md) /
              AppFontSizes.md,
        );
        final innerWidth = math.max(
          0.0,
          constraints.maxWidth - AppSpacing.md * 2 - AppSizing.divider * 2,
        );
        final tableWidth = rows.fold<double>(
          innerWidth,
          (width, row) => math.max(
            width,
            _RunnerTableLayout.minimumWidth(
              _RunnerTableLayout.loggingType(row),
              textScale,
            ),
          ),
        );
        // When the grid scrolls sideways (narrow phones, large text) the row
        // check can sit off-screen, so logging moves to a full-width button.
        final overflowing = tableWidth > innerWidth + AppSizing.divider;
        return Container(
          key: const Key('workout_runner_training_log'),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppWorkoutRunnerTokens.cardVerticalPadding,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(
              AppWorkoutRunnerTokens.cardRadius,
            ),
            border: Border.all(
              color: context.semanticColors.line,
              width: AppSizing.divider,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CardHeading(
                title:
                    widget.title ??
                    widget.block.members
                        .map((member) => member.exerciseName)
                        .join(' + '),
                meta: _RunnerSetFormatting.cardMeta(
                  widget.block,
                  unit: widget.unit,
                ),
                note: widget.exerciseNote,
                workoutNote: widget.workoutNote,
                onOptions: _enabled ? () => _showOptions(activeRow) : null,
              ),
              AppWhiteSpace.hRoomy,
              MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: SingleChildScrollView(
                  key: const Key('workout_runner_table_scroll'),
                  controller: _tableScrollController,
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  child: SizedBox(
                    width: tableWidth,
                    child: _RunnerTableRows(
                      block: widget.block,
                      activeSet: widget.activeSet,
                      enabled: _enabled,
                      canLogSet: widget.canLogSet,
                      logging: _logging,
                      textScale: textScale,
                      keyActiveAction: !overflowing,
                      onUpdateSet: widget.onUpdateSet,
                      onToggleCompleted: widget.onToggleCompleted,
                      onToggleSkipped: widget.onToggleSkipped,
                      onLogSet: _logSet,
                    ),
                  ),
                ),
              ),
              if (overflowing && activeRow != null) ...[
                AppWhiteSpace.hSm,
                FilledButton(
                  key: const ValueKey<String>('workout_runner_log_set'),
                  onPressed: _enabled && widget.canLogSet ? _logSet : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      AppSizing.minTouchTarget,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppWorkoutRunnerTokens.gridRowRadius,
                      ),
                    ),
                    textStyle: AppTextStyles.labelMd,
                  ),
                  child: const Text(
                    AppStrings.logSet,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              if (rows.isEmpty)
                Text(
                  AppStrings.noSetsYet,
                  style: WorkoutRunnerStyle.body(context),
                ),
              if (widget.suggestion != null) ...[
                AppWhiteSpace.hRoomy,
                widget.suggestion!,
              ],
              AppWhiteSpace.hRoomy,
              _DashedAddButton(
                key: const Key('workout_runner_add_set'),
                label: widget.block.isSuperset
                    ? WorkoutRunnerStrings.addSuperset
                    : WorkoutRunnerStrings.addSet,
                onPressed: _enabled ? widget.onAddSet : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({
    super.key,
    required this.text,
    required this.asset,
    this.semanticsLabel,
  });

  final String text;
  final String asset;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: _RunnerIcon(
              asset: asset,
              color: context.semanticColors.iris,
              size: AppSizing.iconS,
            ),
          ),
          AppWhiteSpace.wXs,
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySm.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.title,
    required this.meta,
    required this.onOptions,
    this.note,
    this.workoutNote,
  });

  final String title;
  final String? meta;
  final String? note;

  /// The note written for this exercise in the workout builder.
  final String? workoutNote;
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.headlineMd.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              if (meta != null) ...[
                AppWhiteSpace.hXs,
                Text(
                  meta!,
                  style: AppTextStyles.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (workoutNote?.trim().isNotEmpty ?? false) ...[
                AppWhiteSpace.hXs,
                _NoteLine(
                  key: const Key('workout_runner_workout_note_text'),
                  text: workoutNote!.trim(),
                  asset: OutlinedSvgAssets.clipboard,
                  semanticsLabel: WorkoutRunnerStrings.workoutNote(
                    workoutNote!.trim(),
                  ),
                ),
              ],
              if (note?.trim().isNotEmpty ?? false) ...[
                AppWhiteSpace.hXs,
                _NoteLine(
                  key: const Key('workout_runner_exercise_note_text'),
                  text: note!.trim(),
                  asset: OutlinedSvgAssets.pencil,
                ),
              ],
            ],
          ),
        ),
        AppWhiteSpace.wControlGap,
        IconButton(
          key: const Key('workout_runner_exercise_options'),
          tooltip: WorkoutRunnerStrings.exerciseOptions,
          onPressed: onOptions,
          constraints: const BoxConstraints(
            minWidth: AppWorkoutRunnerTokens.headerControlSize,
            minHeight: AppWorkoutRunnerTokens.headerControlSize,
          ),
          style: IconButton.styleFrom(
            backgroundColor: context.semanticColors.surface2,
            disabledBackgroundColor: context.semanticColors.surface2,
            shape: const CircleBorder(),
          ),
          icon: _RunnerIcon(
            asset: OutlinedSvgAssets.ellipsisHorizontal,
            color: onOptions == null
                ? colors.onSurfaceVariant
                : colors.onSurface,
          ),
        ),
      ],
    );
  }
}

class _DashedAddButton extends StatelessWidget {
  const _DashedAddButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: context.semanticColors.line,
        strokeWidth: AppSizing.divider,
        dashWidth: AppSizing.homeDashLength,
        gapWidth: AppSizing.homeDashGap,
        borderRadius: AppWorkoutRunnerTokens.gridRowRadius,
      ),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: colors.onSurface,
          disabledForegroundColor: colors.onSurfaceVariant,
          minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppWorkoutRunnerTokens.gridRowRadius,
            ),
          ),
          textStyle: AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.sm),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

enum _RunnerColumn { set, target, weight, reps, duration, distance, rpe, log }

abstract final class _RunnerTableLayout {
  static ExerciseLoggingType loggingType(WorkoutRunnerBlockSet row) =>
      WorkoutRunnerSetPolicy.loggingType(
        row.set,
        snapshot: row.set.exerciseId == row.exercise.exerciseId
            ? row.exercise.loggingType
            : null,
      );

  static List<_RunnerColumn> columns(ExerciseLoggingType type) => [
    _RunnerColumn.set,
    _RunnerColumn.target,
    ...switch (type) {
      ExerciseLoggingType.repsWeight => [
        _RunnerColumn.weight,
        _RunnerColumn.reps,
      ],
      ExerciseLoggingType.repsOnly => [_RunnerColumn.reps],
      ExerciseLoggingType.duration => [
        _RunnerColumn.duration,
        _RunnerColumn.distance,
      ],
      ExerciseLoggingType.distance => [
        _RunnerColumn.distance,
        _RunnerColumn.duration,
      ],
      ExerciseLoggingType.durationWeight => [
        _RunnerColumn.weight,
        _RunnerColumn.duration,
      ],
    },
    _RunnerColumn.rpe,
    _RunnerColumn.log,
  ];

  static double width(_RunnerColumn column) => switch (column) {
    _RunnerColumn.set => AppWorkoutRunnerTokens.gridSetWidth,
    _RunnerColumn.target => AppWorkoutRunnerTokens.gridMinTargetWidth,
    _RunnerColumn.weight => AppWorkoutRunnerTokens.gridWeightWidth,
    _RunnerColumn.reps => AppWorkoutRunnerTokens.gridRepsWidth,
    _RunnerColumn.duration => AppWorkoutRunnerTokens.gridDurationWidth,
    _RunnerColumn.distance => AppWorkoutRunnerTokens.gridDistanceWidth,
    _RunnerColumn.rpe => AppWorkoutRunnerTokens.gridRpeWidth,
    _RunnerColumn.log => AppWorkoutRunnerTokens.gridCheckWidth,
  };

  /// Touch targets keep their size; only text-bearing columns scale.
  static double scaledWidth(_RunnerColumn column, double scale) =>
      column == _RunnerColumn.log ? width(column) : width(column) * scale;

  static double minimumWidth(ExerciseLoggingType type, double scale) {
    final schema = columns(type);
    return schema.fold<double>(
          0,
          (total, column) => total + scaledWidth(column, scale),
        ) +
        AppWorkoutRunnerTokens.gridGap * (schema.length - 1) +
        AppWorkoutRunnerTokens.gridRowHorizontalPadding * 2;
  }

  /// The input the design highlights on the active row.
  static _RunnerColumn primaryInput(ExerciseLoggingType type) => switch (type) {
    ExerciseLoggingType.repsWeight => _RunnerColumn.weight,
    ExerciseLoggingType.repsOnly => _RunnerColumn.reps,
    ExerciseLoggingType.duration => _RunnerColumn.duration,
    ExerciseLoggingType.distance => _RunnerColumn.distance,
    ExerciseLoggingType.durationWeight => _RunnerColumn.weight,
  };

  static String heading(_RunnerColumn column, PreferredUnit unit) =>
      switch (column) {
        _RunnerColumn.set => WorkoutRunnerStrings.setColumn,
        _RunnerColumn.target => WorkoutRunnerStrings.targetColumn,
        _RunnerColumn.weight => unit.weightUnit,
        _RunnerColumn.reps => WorkoutRunnerStrings.repsColumn,
        _RunnerColumn.duration => WorkoutRunnerStrings.durationColumn,
        _RunnerColumn.distance => unit.distanceUnit,
        _RunnerColumn.rpe => WorkoutRunnerStrings.rpeColumn,
        _RunnerColumn.log => '',
      };
}

class _RunnerTableRows extends StatelessWidget {
  const _RunnerTableRows({
    required this.block,
    required this.activeSet,
    required this.enabled,
    required this.canLogSet,
    required this.logging,
    required this.textScale,
    required this.keyActiveAction,
    required this.onUpdateSet,
    required this.onToggleCompleted,
    required this.onToggleSkipped,
    required this.onLogSet,
  });
  final WorkoutRunnerBlock block;
  final WorkoutRunnerSetItem? activeSet;
  final bool enabled;
  final bool canLogSet;
  final bool logging;
  final double textScale;
  final bool keyActiveAction;
  final void Function(String, WorkoutRunnerSetItem) onUpdateSet;
  final void Function(String, WorkoutRunnerSetItem, bool) onToggleCompleted;
  final void Function(String, WorkoutRunnerSetItem, bool)? onToggleSkipped;
  final Future<void> Function() onLogSet;

  @override
  Widget build(BuildContext context) {
    const resolver = WorkoutRunnerBlockResolver();
    final rows = resolver.orderedSets(block);
    return Column(
      key: block.isSuperset ? const Key('workout_runner_superset_block') : null,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in rows.indexed) ...[
          if (block.isSuperset &&
              (entry.$1 == 0 ||
                  rows[entry.$1 - 1].set.setType != entry.$2.set.setType ||
                  resolver.roundIndex(
                        rows[entry.$1 - 1].exercise,
                        rows[entry.$1 - 1].set,
                      ) !=
                      resolver.roundIndex(entry.$2.exercise, entry.$2.set)))
            Padding(
              key: ValueKey(
                'workout_runner_superset_round_${entry.$2.set.setType.name}_${resolver.roundIndex(entry.$2.exercise, entry.$2.set)}',
              ),
              padding: EdgeInsets.only(
                top: entry.$1 == 0 ? AppSpacing.zero : AppSpacing.controlGap,
                bottom: AppSpacing.xs,
                left: AppWorkoutRunnerTokens.gridRowHorizontalPadding,
              ),
              child: Text(
                AppStrings.runnerRound(
                  resolver.roundIndex(entry.$2.exercise, entry.$2.set) + 1,
                  entry.$2.set.setType == SetType.warmup
                      ? AppStrings.warmupSet
                      : AppStrings.workingSet,
                ),
                style: AppTextStyles.labelXs.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (entry.$1 == 0 ||
              _RunnerTableLayout.loggingType(rows[entry.$1 - 1]) !=
                  _RunnerTableLayout.loggingType(entry.$2))
            _TableHeader(
              loggingType: _RunnerTableLayout.loggingType(entry.$2),
              textScale: textScale,
            ),
          _RunnerSetRow(
            key: ValueKey('workout_runner_set_row_${entry.$2.set.id}'),
            row: entry.$2,
            label: _RunnerSetFormatting.setNumber(
              entry.$2.set,
              resolver.roundIndex(entry.$2.exercise, entry.$2.set),
            ),
            semanticLabel: block.isSuperset
                ? resolver.setLabel(block, entry.$2.exercise, entry.$2.set)
                : resolver.shortSetLabel(entry.$2.exercise, entry.$2.set),
            exerciseLabel: block.isSuperset
                ? '${resolver.memberLetter(block, entry.$2.exercise)} · '
                      '${entry.$2.exercise.exerciseName}'
                : null,
            active: entry.$2.set.id == activeSet?.id,
            enabled: enabled,
            canLogSet: canLogSet,
            logging: logging && entry.$2.set.id == activeSet?.id,
            textScale: textScale,
            keyActiveAction: keyActiveAction,
            onUpdate: (set) => onUpdateSet(entry.$2.exercise.id, set),
            onCompleted: (value) =>
                onToggleCompleted(entry.$2.exercise.id, entry.$2.set, value),
            onLog: onLogSet,
            onRestore: onToggleSkipped == null
                ? null
                : () => onToggleSkipped!(
                    entry.$2.exercise.id,
                    entry.$2.set,
                    false,
                  ),
          ),
        ],
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.loggingType, required this.textScale});
  final ExerciseLoggingType loggingType;
  final double textScale;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('workout_runner_table_columns'),
    padding: const EdgeInsets.symmetric(
      horizontal: AppWorkoutRunnerTokens.gridRowHorizontalPadding,
      vertical: AppSpacing.xs,
    ),
    child: _SetTableGrid(
      loggingType: loggingType,
      textScale: textScale,
      cells: [
        for (final column in _RunnerTableLayout.columns(loggingType))
          Text(
            _RunnerTableLayout.heading(column, _RunnerUnitScope.of(context)),
            textAlign:
                column == _RunnerColumn.target || column == _RunnerColumn.set
                ? TextAlign.start
                : TextAlign.center,
            style: AppTextStyles.labelXs.copyWith(
              color: context.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    ),
  );
}

class _SetTableGrid extends StatelessWidget {
  const _SetTableGrid({
    required this.loggingType,
    required this.textScale,
    required this.cells,
  });
  final ExerciseLoggingType loggingType;
  final double textScale;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    final schema = _RunnerTableLayout.columns(loggingType);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final entry in schema.indexed) ...[
          if (entry.$2 == _RunnerColumn.target)
            Expanded(child: cells[entry.$1])
          else
            SizedBox(
              width: _RunnerTableLayout.scaledWidth(entry.$2, textScale),
              child: cells[entry.$1],
            ),
          if (entry.$1 < schema.length - 1)
            const SizedBox(width: AppWorkoutRunnerTokens.gridGap),
        ],
      ],
    );
  }
}

class _SetNumberButton extends StatelessWidget {
  const _SetNumberButton({
    required this.set,
    required this.label,
    required this.semanticLabel,
    required this.color,
    required this.onPressed,
  });
  final WorkoutRunnerSetItem set;
  final String label;
  final String semanticLabel;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    key: ValueKey('workout_runner_set_type_${set.id}'),
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      disabledForegroundColor: color,
      minimumSize: const Size(
        AppWorkoutRunnerTokens.gridSetWidth,
        AppWorkoutRunnerTokens.gridCellHeight,
      ),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          AppWorkoutRunnerTokens.gridCellRadius,
        ),
      ),
    ),
    child: Semantics(
      label: AppStrings.toggleSetTypeLabel(
        semanticLabel,
        set.setType == SetType.working
            ? AppStrings.warmupSet
            : AppStrings.workingSet,
      ),
      excludeSemantics: true,
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        style: AppTextStyles.labelMd.copyWith(
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

class _RunnerSetRow extends StatelessWidget {
  const _RunnerSetRow({
    super.key,
    required this.row,
    required this.label,
    required this.semanticLabel,
    required this.exerciseLabel,
    required this.active,
    required this.enabled,
    required this.canLogSet,
    required this.logging,
    required this.textScale,
    required this.keyActiveAction,
    required this.onUpdate,
    required this.onCompleted,
    required this.onLog,
    required this.onRestore,
  });
  final WorkoutRunnerBlockSet row;
  final String label;
  final String semanticLabel;
  final String? exerciseLabel;
  final bool active;
  final bool enabled;
  final bool canLogSet;
  final bool logging;
  final double textScale;
  final bool keyActiveAction;
  final ValueChanged<WorkoutRunnerSetItem> onUpdate;
  final ValueChanged<bool> onCompleted;
  final Future<void> Function() onLog;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final set = row.set;
    final colors = context.colorScheme;
    final type = _RunnerTableLayout.loggingType(row);
    final schema = _RunnerTableLayout.columns(type);
    final numberColor = set.completed
        ? context.semanticColors.blueText
        : active
        ? colors.onSurface
        : colors.onSurfaceVariant;
    Widget action = _SetCompletionAction(
      set: set,
      active: active,
      logging: logging,
      enabled:
          enabled &&
          (set.completed ||
              active && canLogSet ||
              set.skipped && onRestore != null),
      onPressed: active
          ? onLog
          : set.completed
          ? () => onCompleted(false)
          : set.skipped
          ? onRestore
          : null,
    );
    if (active && keyActiveAction) {
      action = KeyedSubtree(
        key: const ValueKey<String>('workout_runner_log_set'),
        child: action,
      );
    } else if (set.skipped) {
      action = SizedBox(
        key: ValueKey('workout_runner_skip_set_${set.id}'),
        child: action,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: DecoratedBox(
        // The active row's tinted band replaces the old accent rail.
        key: active ? ValueKey('workout_runner_active_rail_${set.id}') : null,
        decoration: BoxDecoration(
          color: active ? context.semanticColors.surface2 : null,
          borderRadius: BorderRadius.circular(
            AppWorkoutRunnerTokens.gridRowRadius,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppWorkoutRunnerTokens.gridRowHorizontalPadding,
            vertical: AppWorkoutRunnerTokens.gridRowVerticalPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (exerciseLabel != null)
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.xs,
                    top: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                  ),
                  child: Text(
                    exerciseLabel!,
                    style: AppTextStyles.labelSm.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              _SetTableGrid(
                loggingType: type,
                textScale: textScale,
                cells: [
                  for (final column in schema)
                    if (column == _RunnerColumn.set)
                      _SetNumberButton(
                        set: set,
                        label: label,
                        semanticLabel: semanticLabel,
                        color: numberColor,
                        onPressed: enabled
                            ? () => onUpdate(
                                set.copyWith(
                                  setType: set.setType == SetType.working
                                      ? SetType.warmup
                                      : SetType.working,
                                ),
                              )
                            : null,
                      )
                    else if (column == _RunnerColumn.target)
                      Text(
                        _RunnerSetFormatting.compactTarget(
                          set,
                          unit: _RunnerUnitScope.of(context),
                          distanceFirst: type == ExerciseLoggingType.distance,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      )
                    else if (column == _RunnerColumn.log)
                      action
                    else
                      _RunnerMetricCell(
                        column: column,
                        set: set,
                        editable: active,
                        enabled: enabled,
                        highlighted:
                            active &&
                            column == _RunnerTableLayout.primaryInput(type),
                        onUpdate: onUpdate,
                      ),
                ],
              ),
              if (active && !WorkoutRunnerSetPolicy.hasValidActuals(set)) ...[
                AppWhiteSpace.hXs,
                Text(
                  AppErrorStrings.workoutActualsInvalid,
                  style: WorkoutRunnerStyle.small(
                    context,
                  ).copyWith(color: colors.error),
                ),
              ],
              if (set.skipped) ...[
                AppWhiteSpace.hXs,
                Text(
                  AppStrings.skipped,
                  style: WorkoutRunnerStyle.caption(context),
                ),
              ],
              if (set.notes?.trim().isNotEmpty ?? false) ...[
                AppWhiteSpace.hXs,
                Text(set.notes!, style: WorkoutRunnerStyle.caption(context)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RunnerMetricCell extends StatelessWidget {
  const _RunnerMetricCell({
    required this.column,
    required this.set,
    required this.editable,
    required this.enabled,
    required this.highlighted,
    required this.onUpdate,
  });
  final _RunnerColumn column;
  final WorkoutRunnerSetItem set;
  final bool editable;
  final bool enabled;
  final bool highlighted;
  final ValueChanged<WorkoutRunnerSetItem> onUpdate;

  @override
  Widget build(BuildContext context) {
    final unit = _RunnerUnitScope.of(context);
    String show(num value) => switch (column) {
      _RunnerColumn.distance => DistanceFormatter.input(value.toDouble(), unit),
      _RunnerColumn.weight => WeightFormatter.input(value.toDouble(), unit),
      _ => _RunnerSetFormatting.number(value),
    };
    final actual = switch (column) {
      _RunnerColumn.weight => set.actualWeightKg,
      _RunnerColumn.reps => set.actualReps,
      _RunnerColumn.duration => set.actualDurationSeconds,
      _RunnerColumn.distance => set.actualDistanceMeters,
      _RunnerColumn.rpe => set.actualRpe,
      _ => null,
    };
    final secondary = column == _RunnerColumn.rpe;
    if (!editable) {
      return Container(
        height: AppWorkoutRunnerTokens.gridCellHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.semanticColors.surface2,
          borderRadius: BorderRadius.circular(
            AppWorkoutRunnerTokens.gridCellRadius,
          ),
        ),
        child: Text(
          actual == null ? AppStrings.unavailableValue : show(actual),
          textAlign: TextAlign.center,
          maxLines: 1,
          style: _RunnerSetFormatting.cellStyle(context, secondary: secondary),
        ),
      );
    }
    final fallback = switch (column) {
      _RunnerColumn.weight => set.prescribedWeightKg,
      _RunnerColumn.reps =>
        set.prescribedRepsExact ??
            set.prescribedRepsMin ??
            set.prescribedRepsMax,
      _RunnerColumn.duration => set.prescribedDurationSeconds,
      _RunnerColumn.distance => set.prescribedDistanceMeters,
      _RunnerColumn.rpe => set.prescribedRpeMin ?? set.prescribedRpeMax,
      _ => null,
    };
    final name = switch (column) {
      _RunnerColumn.weight => '${AppStrings.actualWeight} (${unit.weightUnit})',
      _RunnerColumn.reps => AppStrings.actualReps,
      _RunnerColumn.duration =>
        '${AppStrings.actualDuration} (${AppStrings.secondsUnitAbbreviation})',
      _RunnerColumn.distance =>
        '${AppStrings.actualDistance} (${unit.distanceUnit})',
      _RunnerColumn.rpe => AppStrings.actualRpe,
      _ => AppStrings.unavailableValue,
    };
    return _RunnerNumberInput(
      key: ValueKey('workout_runner_${column.name}_input_${set.id}'),
      fieldKey: Key('active_${column.name}_field'),
      label: name,
      actual: actual == null ? null : show(actual),
      fallback: fallback == null ? '' : show(fallback),
      enabled: enabled,
      decimal:
          column == _RunnerColumn.weight ||
          column == _RunnerColumn.distance ||
          column == _RunnerColumn.rpe,
      compact: true,
      highlighted: highlighted,
      secondary: secondary,
      onChanged: (value) => onUpdate(switch (column) {
        // Typed in kg or lb; stored in kg.
        _RunnerColumn.weight => _RunnerSetFormatting.withActuals(
          set,
          weight: WeightFormatter.parse(value, unit)?.toString() ?? '',
        ),
        _RunnerColumn.reps => _RunnerSetFormatting.withActuals(
          set,
          reps: value,
        ),
        _RunnerColumn.duration => _RunnerSetFormatting.withActuals(
          set,
          duration: value,
        ),
        // Typed in metres or yards; stored in metres. Blank or invalid
        // input clears the value.
        _RunnerColumn.distance => _RunnerSetFormatting.withActuals(
          set,
          distance: DistanceFormatter.parse(value, unit)?.toString() ?? '',
        ),
        _RunnerColumn.rpe => _RunnerSetFormatting.withActuals(set, rpe: value),
        _ => set,
      }),
    );
  }
}

class _SetCompletionAction extends StatelessWidget {
  const _SetCompletionAction({
    required this.set,
    required this.active,
    required this.logging,
    required this.enabled,
    required this.onPressed,
  });
  final WorkoutRunnerSetItem set;
  final bool active;
  final bool logging;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final semantic = context.semanticColors;
    final background = set.completed
        ? semantic.blueText
        : active
        ? colors.surfaceContainerLowest
        : semantic.surface2;
    final foreground = set.completed
        ? colors.surfaceContainerLowest
        : active && enabled
        ? colors.onSurface
        : colors.onSurfaceVariant;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(AppWorkoutRunnerTokens.gridCellRadius),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        key: ValueKey('workout_runner_set_hit_target_${set.id}'),
        checked: set.completed,
        child: IconButton(
          key: ValueKey('workout_runner_set_action_${set.id}'),
          tooltip: active
              ? AppStrings.logSet
              : set.completed
              ? AppStrings.runnerUndoSet
              : set.skipped
              ? AppStrings.runnerRestoreSet
              : WorkoutRunnerStrings.completeSet,
          onPressed: enabled ? onPressed : null,
          constraints: const BoxConstraints.tightFor(
            width: AppWorkoutRunnerTokens.gridCheckWidth,
            height: AppWorkoutRunnerTokens.gridCellHeight,
          ),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
            shape: shape,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: logging
              ? SizedBox(
                  width: AppSizing.iconSm,
                  height: AppSizing.iconSm,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSizing.strokeWidth,
                    color: colors.onSurfaceVariant,
                    semanticsLabel: AppStrings.loading,
                  ),
                )
              : _RunnerIcon(
                  asset: set.skipped
                      ? OutlinedSvgAssets.arrowUturnLeft
                      : OutlinedSvgAssets.check,
                  color: foreground,
                ),
        ),
      ),
    );
  }
}

class _RunnerNumberInput extends StatefulWidget {
  const _RunnerNumberInput({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.actual,
    required this.fallback,
    required this.enabled,
    required this.decimal,
    required this.onChanged,
    this.compact = false,
    this.highlighted = false,
    this.secondary = false,
  });

  final Key fieldKey;
  final String label;
  final String? actual;
  final String fallback;
  final bool enabled;
  final bool decimal;
  final ValueChanged<String> onChanged;
  final bool compact;
  final bool highlighted;
  final bool secondary;

  @override
  State<_RunnerNumberInput> createState() => _RunnerNumberInputState();
}

class _RunnerNumberInputState extends State<_RunnerNumberInput> {
  late final TextEditingController _controller;
  // Keep field scrolling independent of the table's horizontal position.
  final _scrollController = ScrollController(keepScrollOffset: false);
  String? _lastEdit;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.actual ?? '');
  }

  @override
  void didUpdateWidget(_RunnerNumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final edit = _lastEdit;
    if (edit != null &&
        (edit.isEmpty
            ? widget.actual == null
            : num.tryParse(edit) == num.tryParse(widget.actual ?? ''))) {
      return;
    }
    if (widget.actual == oldWidget.actual &&
        (widget.fallback == oldWidget.fallback || edit != null)) {
      return;
    }
    final text = widget.actual ?? '';
    if (text == _controller.text) return;
    final selection = _controller.selection;
    _controller.value = TextEditingValue(
      text: text,
      selection: selection.isValid
          ? TextSelection(
              baseOffset: selection.baseOffset.clamp(0, text.length),
              extentOffset: selection.extentOffset.clamp(0, text.length),
              affinity: selection.affinity,
              isDirectional: selection.isDirectional,
            )
          : TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(BuildContext context, bool emphasised) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          AppWorkoutRunnerTokens.gridCellRadius,
        ),
        borderSide: emphasised
            ? BorderSide(
                color: context.semanticColors.blueText,
                width: AppWorkoutRunnerTokens.activeCellBorderWidth,
              )
            : BorderSide.none,
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!widget.compact) ...[
        ExcludeSemantics(
          child: Text(widget.label, style: WorkoutRunnerStyle.label(context)),
        ),
        AppWhiteSpace.hSm,
      ],
      MergeSemantics(
        child: Semantics(
          label: widget.label,
          child: TextField(
            key: widget.fieldKey,
            controller: _controller,
            scrollController: _scrollController,
            enabled: widget.enabled,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.decimal,
            ),
            textInputAction: TextInputAction.done,
            textAlign: widget.compact ? TextAlign.center : TextAlign.start,
            inputFormatters: [
              if (widget.decimal)
                TextInputFormatter.withFunction(
                  _RunnerSetFormatting.weightInput,
                )
              else ...[
                FilteringTextInputFormatter.digitsOnly,
                TextInputFormatter.withFunction(
                  _RunnerSetFormatting.integerInput,
                ),
              ],
            ],
            onChanged: (value) {
              _lastEdit = value;
              widget.onChanged(value);
            },
            style: _RunnerSetFormatting.cellStyle(
              context,
              secondary: widget.secondary,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: widget.fallback.isEmpty
                  ? AppStrings.unavailableValue
                  : widget.fallback,
              hintStyle: _RunnerSetFormatting.cellStyle(
                context,
                secondary: true,
              ),
              filled: true,
              fillColor: context.colorScheme.surfaceContainerLowest,
              constraints: const BoxConstraints(
                minHeight: AppWorkoutRunnerTokens.gridCellHeight,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.controlGap,
              ),
              border: _border(context, widget.highlighted),
              enabledBorder: _border(context, widget.highlighted),
              disabledBorder: _border(context, false),
              focusedBorder: _border(context, true),
            ),
          ),
        ),
      ),
    ],
  );
}

class _RunnerIcon extends StatelessWidget {
  const _RunnerIcon({
    required this.asset,
    this.color,
    this.size = AppSizing.iconSm,
  });

  final String asset;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        color ?? context.colorScheme.onSurfaceVariant,
        BlendMode.srcIn,
      ),
    ),
  );
}

abstract final class _RunnerSetFormatting {
  static String number(num value) => value == value.truncateToDouble()
      ? value.toInt().toString()
      : value.toString();

  static TextStyle cellStyle(BuildContext context, {required bool secondary}) =>
      (secondary ? AppTextStyles.bodyMd : AppTextStyles.titleMd).copyWith(
        color: secondary
            ? context.colorScheme.onSurfaceVariant
            : context.colorScheme.onSurface,
        fontWeight: secondary ? FontWeight.w500 : FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// "1", "2" for working sets; "W1" for warm-ups.
  static String setNumber(WorkoutRunnerSetItem set, int roundIndex) =>
      set.setType == SetType.warmup
      ? '${WorkoutRunnerStrings.warmupPrefix}${roundIndex + 1}'
      : '${roundIndex + 1}';

  /// Short per-row target such as "80 × 8", "8–10" or "45s".
  static String compactTarget(
    WorkoutRunnerSetItem set, {
    PreferredUnit unit = PreferredUnit.metric,
    bool distanceFirst = false,
  }) {
    final distance = set.prescribedDistanceMeters;
    if (distanceFirst && distance != null) {
      return DistanceFormatter.label(distance, unit);
    }
    final reps = _reps(set);
    final weight = set.prescribedWeightKg;
    if (weight != null && reps != null) {
      return '${WeightFormatter.input(weight, unit)} × $reps';
    }
    if (reps != null) return reps;
    final seconds = set.prescribedDurationSeconds;
    if (weight != null && seconds != null) {
      return '${WeightFormatter.input(weight, unit)} × '
          '$seconds${AppStrings.secondsUnitAbbreviation}';
    }
    if (weight != null) return WeightFormatter.label(weight, unit);
    if (set.prescribedDurationSeconds != null) {
      return '${set.prescribedDurationSeconds}${AppStrings.secondsUnitAbbreviation}';
    }
    if (distance != null) return DistanceFormatter.label(distance, unit);
    return AppStrings.unavailableValue;
  }

  static String _clock(int seconds) {
    final minutes = seconds ~/ Duration.secondsPerMinute;
    final rest = seconds.remainder(Duration.secondsPerMinute);
    return '$minutes:${rest.toString().padLeft(2, '0')}';
  }

  /// Card subtitle such as "Target 4 × 6–8 · RPE 8 · rest 2:30".
  static String? cardMeta(
    WorkoutRunnerBlock block, {
    PreferredUnit unit = PreferredUnit.metric,
  }) {
    if (block.members.isEmpty) return null;
    final sets = block.members.first.sets;
    final working = sets.where((set) => set.setType == SetType.working);
    final reference = working.firstOrNull ?? sets.firstOrNull;
    if (reference == null) return null;
    final count = working.isEmpty ? sets.length : working.length;
    final reps = _reps(reference);
    final rpeMin = reference.prescribedRpeMin;
    final rpeMax = reference.prescribedRpeMax;
    final single =
        rpeMin ?? rpeMax ?? SetEffort.rpeFromRir(reference.prescribedRir);
    final rpe = rpeMin != null && rpeMax != null && rpeMin != rpeMax
        ? '${number(rpeMin)}–${number(rpeMax)}'
        : single == null
        ? null
        : number(single);
    final distance = reference.prescribedDistanceMeters;
    final byDistance =
        block.members.first.loggingType == ExerciseLoggingType.distance;
    final volume = reps != null
        ? WorkoutRunnerStrings.setsTarget(count, reps)
        : byDistance && distance != null
        ? WorkoutRunnerStrings.setsTarget(
            count,
            DistanceFormatter.label(distance, unit),
          )
        : reference.prescribedDurationSeconds != null
        ? WorkoutRunnerStrings.setsTarget(
            count,
            '${reference.prescribedDurationSeconds}${AppStrings.secondsUnitAbbreviation}',
          )
        : null;
    final parts = <String>[
      if (volume != null) WorkoutRunnerStrings.targetSummary(volume),
      if (rpe != null) '${AppStrings.rpe} $rpe',
      if (reference.restSeconds != null)
        WorkoutRunnerStrings.restSummary(_clock(reference.restSeconds!)),
    ];
    if (block.isSuperset) parts.insert(0, AppStrings.superset);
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

  static TextEditingValue weightInput(
    TextEditingValue previous,
    TextEditingValue next,
  ) =>
      next.text.isEmpty ||
          RegExp(r'^\d+(?:\.\d{0,2})?$').hasMatch(next.text) &&
              (double.tryParse(next.text)?.isFinite ?? false)
      ? next
      : previous;

  static TextEditingValue integerInput(
    TextEditingValue previous,
    TextEditingValue next,
  ) => next.text.isEmpty || int.tryParse(next.text) != null ? next : previous;

  static WorkoutRunnerSetItem withActuals(
    WorkoutRunnerSetItem set, {
    String? weight,
    String? reps,
    String? duration,
    String? distance,
    String? rpe,
  }) => WorkoutRunnerSetItem(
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
    actualReps: reps == null ? set.actualReps : int.tryParse(reps),
    actualWeightKg: weight == null
        ? set.actualWeightKg
        : double.tryParse(weight),
    actualDurationSeconds: duration == null
        ? set.actualDurationSeconds
        : int.tryParse(duration),
    actualDistanceMeters: distance == null
        ? set.actualDistanceMeters
        : double.tryParse(distance),
    actualRpe: rpe == null ? set.actualRpe : double.tryParse(rpe),
    actualRir: rpe == null
        ? set.actualRir
        : SetEffort.rirFromRpe(double.tryParse(rpe)),
    restSeconds: set.restSeconds,
    notes: set.notes,
  );
}

/// Gives the training log's cells the units weights and distances use.
class _RunnerUnitScope extends InheritedWidget {
  const _RunnerUnitScope({required this.unit, required super.child});

  final PreferredUnit unit;

  static PreferredUnit of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RunnerUnitScope>()?.unit ??
      PreferredUnit.metric;

  @override
  bool updateShouldNotify(_RunnerUnitScope oldWidget) => unit != oldWidget.unit;
}
