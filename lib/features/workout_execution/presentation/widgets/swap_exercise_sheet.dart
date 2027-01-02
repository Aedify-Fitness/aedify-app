import 'package:aedify/features/exercise_library/application/similar_exercises_provider.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// The swap sheet's answer: a similar exercise, or a request to search the
/// whole library.
sealed class SwapChoice {
  const SwapChoice();
}

class SwapToExercise extends SwapChoice {
  const SwapToExercise(this.exercise);
  final ExerciseListItem exercise;
}

class SwapSearchAll extends SwapChoice {
  const SwapSearchAll();
}

/// "Swap exercise": local exercises like this one first, then a way into
/// the full picker.
class SwapExerciseSheet extends ConsumerWidget {
  const SwapExerciseSheet({
    super.key,
    required this.exerciseId,
    required this.excludedExerciseIds,
    this.choices,
  });

  /// How many similar exercises the sheet lists.
  static const shown = 6;

  final int exerciseId;
  final Set<int> excludedExerciseIds;

  /// Where suggestions come from. Defaults to all similar exercises.
  final FutureProvider<List<ExerciseListItem>>? choices;

  static Future<SwapChoice?> show(
    BuildContext context, {
    required int exerciseId,
    required Set<int> excludedExerciseIds,
    FutureProvider<List<ExerciseListItem>>? choices,
  }) => AppSheetPanel.show<SwapChoice>(
    context,
    SwapExerciseSheet(
      exerciseId: exerciseId,
      excludedExerciseIds: excludedExerciseIds,
      choices: choices,
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similar = ref.watch(choices ?? SimilarExercises.provider(exerciseId));
    final items = (similar.asData?.value ?? const <ExerciseListItem>[])
        .where((item) => !excludedExerciseIds.contains(item.id))
        .take(shown)
        .toList();
    final cs = context.colorScheme;
    return AppSheetPanel(
      title: WorkoutSheetStrings.swapTitle,
      subtitle: WorkoutSheetStrings.swapSubtitle,
      children: [
        if (similar.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              WorkoutSheetStrings.noSimilar,
              style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in items)
                _SwapRow(
                  key: ValueKey('workout_runner_swap_${item.id}'),
                  item: item,
                  onTap: () => context.pop<SwapChoice>(SwapToExercise(item)),
                ),
            ],
          ),
        TextButton.icon(
          key: const ValueKey('workout_runner_swap_search'),
          onPressed: () => context.pop<SwapChoice>(const SwapSearchAll()),
          style: TextButton.styleFrom(
            foregroundColor: context.semanticColors.blueText,
            minimumSize: const Size.fromHeight(AppSizing.minTouchTarget),
            textStyle: AppTextStyles.labelMd,
          ),
          icon: SvgPicture.asset(
            OutlinedSvgAssets.magnifyingGlass,
            width: AppSizing.iconSm,
            height: AppSizing.iconSm,
            colorFilter: ColorFilter.mode(
              context.semanticColors.blueText,
              BlendMode.srcIn,
            ),
          ),
          label: const Text(WorkoutSheetStrings.searchAll),
        ),
      ],
    );
  }
}

class _SwapRow extends StatelessWidget {
  const _SwapRow({super.key, required this.item, required this.onTap});
  final ExerciseListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final meta = [
      for (final bucket in item.muscleGroups) bucket.label,
    ].join(', ');
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizing.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppWorkoutSheetTokens.optionHorizontal,
          vertical: AppWorkoutSheetTokens.optionVertical,
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: context.semanticColors.line),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: AppTextStyles.labelMd.copyWith(
                fontSize: AppFontSizes.body,
                color: cs.onSurface,
              ),
            ),
            if (meta.isNotEmpty) ...[
              AppWhiteSpace.hXxs,
              Text(
                meta,
                style: AppTextStyles.bodySm.copyWith(
                  fontSize: AppFontSizes.label,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
