import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/history_visuals.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_exercise_card.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/superset_group_summary.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Superset members grouped on a `surface2` tray under a "Superset" label.
class WorkoutHistorySupersetGroupCard extends StatelessWidget {
  const WorkoutHistorySupersetGroupCard({
    super.key,
    required this.group,
    required this.exercises,
    this.onEditSet,
    this.recordExerciseIds = const {},
    this.unit = PreferredUnit.metric,
  });
  final SupersetGroupSummary group;
  final List<WorkoutHistoryExerciseItem> exercises;
  final ValueChanged<WorkoutHistorySetItem>? onEditSet;
  final Set<int> recordExerciseIds;
  final PreferredUnit unit;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Container(
      key: ValueKey('history_superset_${group.groupId}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          AppWorkoutHistoryTokens.supersetRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                HistoryIcon(
                  asset: OutlinedSvgAssets.link,
                  color: context.semanticColors.blueText,
                ),
                AppWhiteSpace.wSm,
                Expanded(
                  child: Text(
                    AppStrings.supersetHistoryLabel,
                    style: AppTextStyles.labelMd.copyWith(color: cs.onSurface),
                  ),
                ),
                AppWhiteSpace.wSm,
                Flexible(
                  child: Text(
                    WorkoutHistoryStrings.exerciseCount(group.memberCount),
                    textAlign: TextAlign.end,
                    style: AppTextStyles.labelSm.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final (index, exercise) in exercises.indexed) ...[
            if (index > 0) AppWhiteSpace.hSm,
            WorkoutHistoryExerciseCard(
              item: exercise,
              isInSuperset: true,
              positionLabel: AppStrings.exerciseNumberLabel(index + 1),
              onEditSet: onEditSet,
              hasRecord: recordExerciseIds.contains(exercise.exerciseId),
              unit: unit,
            ),
          ],
        ],
      ),
    );
  }
}
