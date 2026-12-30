import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/rest_resolver.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// What was picked in the exercise options sheet.
enum ExerciseOptionAction {
  swap,
  reorder,
  exerciseNote,
  setNote,
  rest,
  guide,
  skipSet,
  remove,
}

/// "Exercise options" (design `ShExerciseOptions`) for the exercise whose
/// turn it is. Returns the chosen [ExerciseOptionAction]; the caller acts.
class ExerciseOptionsSheet extends StatelessWidget {
  const ExerciseOptionsSheet({
    super.key,
    required this.exercise,
    required this.activeSet,
    required this.swapSuggestions,
    required this.hasExerciseNote,
    required this.canSwap,
    required this.canReorder,
    required this.canSkip,
    required this.canRemove,
  });

  final WorkoutRunnerExerciseItem exercise;

  /// The set to do next, if this exercise has one.
  final WorkoutRunnerSetItem? activeSet;
  final List<String> swapSuggestions;
  final bool hasExerciseNote;
  final bool canSwap;
  final bool canReorder;
  final bool canSkip;
  final bool canRemove;

  static Future<ExerciseOptionAction?> show(
    BuildContext context,
    ExerciseOptionsSheet sheet,
  ) => AppSheetPanel.show<ExerciseOptionAction>(context, sheet);

  /// "Set 3 of 4 · target 6–8 at RPE 8".
  static String? subtitle(
    WorkoutRunnerExerciseItem exercise,
    WorkoutRunnerSetItem? set,
  ) {
    if (set == null) return null;
    final index = exercise.sets.indexWhere((item) => item.id == set.id);
    if (index < 0) return null;
    final reps = _reps(set);
    final rpe = set.prescribedRpeMin ?? set.prescribedRpeMax;
    return WorkoutSheetStrings.setProgress(
      index + 1,
      exercise.sets.length,
      reps == null
          ? null
          : WorkoutSheetStrings.repsTarget(
              reps,
              rpe == null ? null : _number(rpe),
            ),
    );
  }

  /// "2:30 after each set", or "… after the next set" when the sets still
  /// to do rest differently.
  static String? restSummary(WorkoutRunnerExerciseItem exercise) {
    final rests = [
      for (final set in exercise.sets)
        if (!set.completed && !set.skipped)
          RestResolver.effectiveRest(
            setRest: set.restSeconds,
            exerciseRest: exercise.restBetweenExercisesSeconds,
          ),
    ];
    if (rests.isEmpty) return null;
    return rests.every((rest) => rest == rests.first)
        ? WorkoutSheetStrings.restAfter(rests.first)
        : WorkoutSheetStrings.restNext(rests.first);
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

  @override
  Widget build(BuildContext context) {
    final rest = restSummary(exercise);
    final set = activeSet;
    void choose(ExerciseOptionAction action) => context.pop(action);
    return AppSheetPanel(
      title: exercise.exerciseName,
      subtitle: subtitle(exercise, set),
      children: [
        if (canSwap)
          _OptionRow(
            key: const Key('workout_runner_substitute'),
            asset: OutlinedSvgAssets.materialSwapHoriz,
            title: WorkoutSheetStrings.swap,
            subtitle: swapSuggestions.isEmpty
                ? null
                : WorkoutSheetStrings.suggested(swapSuggestions.take(2)),
            onTap: () => choose(ExerciseOptionAction.swap),
          ),
        if (canReorder)
          _OptionRow(
            key: const Key('workout_runner_reorder'),
            asset: OutlinedSvgAssets.bars3BottomLeft,
            title: WorkoutSheetStrings.reorder,
            onTap: () => choose(ExerciseOptionAction.reorder),
          ),
        _OptionRow(
          key: const Key('workout_runner_exercise_note'),
          asset: OutlinedSvgAssets.pencil,
          title: hasExerciseNote
              ? WorkoutSheetStrings.editNote
              : WorkoutSheetStrings.addNote,
          subtitle: WorkoutSheetStrings.noteHint,
          onTap: () => choose(ExerciseOptionAction.exerciseNote),
        ),
        if (set != null)
          _OptionRow(
            key: const Key('workout_runner_add_note'),
            asset: OutlinedSvgAssets.chatBubbleBottomCenterText,
            title: WorkoutSheetStrings.setNote,
            subtitle: subtitle(exercise, set)?.split(' · ').first,
            onTap: () => choose(ExerciseOptionAction.setNote),
          ),
        if (rest != null)
          _OptionRow(
            key: const Key('workout_runner_rest'),
            asset: OutlinedSvgAssets.clock,
            title: WorkoutSheetStrings.restTimer,
            subtitle: rest,
            onTap: () => choose(ExerciseOptionAction.rest),
          ),
        _OptionRow(
          key: const Key('workout_runner_log_exercise_guide'),
          asset: OutlinedSvgAssets.bookOpen,
          title: WorkoutSheetStrings.guide,
          subtitle: WorkoutSheetStrings.guideHint,
          onTap: () => choose(ExerciseOptionAction.guide),
        ),
        if (set != null && canSkip)
          _OptionRow(
            key: Key('workout_runner_skip_set_${set.id}'),
            asset: OutlinedSvgAssets.forward,
            title: WorkoutSheetStrings.skipSet,
            onTap: () => choose(ExerciseOptionAction.skipSet),
          ),
        if (canRemove)
          _OptionRow(
            key: const Key('workout_runner_remove'),
            asset: OutlinedSvgAssets.trash,
            title: WorkoutSheetStrings.remove,
            subtitle: WorkoutSheetStrings.removeHint,
            destructive: true,
            onTap: () => choose(ExerciseOptionAction.remove),
          ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.asset,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final String asset;
  final String title;
  final String? subtitle;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final foreground = destructive ? semantic.ember : cs.onSurface;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppWorkoutSheetTokens.optionHorizontal,
              vertical: AppWorkoutSheetTokens.optionVertical,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: semantic.line)),
            ),
            child: Row(
              children: [
                Container(
                  width: AppWorkoutSheetTokens.optionIconTile,
                  height: AppWorkoutSheetTokens.optionIconTile,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: destructive ? semantic.emberSoft : semantic.surface2,
                    borderRadius: BorderRadius.circular(
                      AppWorkoutSheetTokens.optionIconRadius,
                    ),
                  ),
                  child: SvgPicture.asset(
                    asset,
                    width: AppWorkoutSheetTokens.optionIcon,
                    height: AppWorkoutSheetTokens.optionIcon,
                    colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
                  ),
                ),
                const SizedBox(width: AppWorkoutSheetTokens.optionGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.body,
                          color: foreground,
                        ),
                      ),
                      if (subtitle != null) ...[
                        AppWhiteSpace.hXxs,
                        Text(
                          subtitle!,
                          style: AppTextStyles.bodySm.copyWith(
                            fontSize: AppFontSizes.label,
                            color: cs.onSurfaceVariant,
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
    );
  }
}
