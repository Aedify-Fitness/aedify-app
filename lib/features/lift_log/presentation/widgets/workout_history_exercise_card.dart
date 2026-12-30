import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/history_visuals.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_set_row.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// v2 exercise card: name with an optional PR badge, then one row per set.
class WorkoutHistoryExerciseCard extends StatelessWidget {
  const WorkoutHistoryExerciseCard({
    super.key,
    required this.item,
    this.isInSuperset = false,
    this.positionLabel,
    this.onEditSet,
    this.onTap,
    this.hasRecord = false,
    this.unit = PreferredUnit.metric,
  });
  final WorkoutHistoryExerciseItem item;
  final bool isInSuperset;
  final String? positionLabel;
  final ValueChanged<WorkoutHistorySetItem>? onEditSet;
  final VoidCallback? onTap;

  /// Whether this exercise set a new personal record in the session.
  final bool hasRecord;
  final PreferredUnit unit;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: isInSuperset ? AppSpacing.zero : AppSpacing.md,
      ),
      child: Material(
        color: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppWorkoutHistoryTokens.cardRadius,
          ),
          side: BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('history_exercise_${item.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppWorkoutHistoryTokens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (positionLabel != null) ...[
                  Text(
                    positionLabel!,
                    style: AppTextStyles.labelSm.copyWith(
                      color: context.semanticColors.blueText,
                    ),
                  ),
                  AppWhiteSpace.hXs,
                ],
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.exerciseName,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.md,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    if (hasRecord) ...[
                      AppWhiteSpace.wSm,
                      const HistoryRecordBadge(),
                    ],
                    if (onTap != null) ...[
                      AppWhiteSpace.wSm,
                      const HistoryIcon(asset: OutlinedSvgAssets.chevronRight),
                    ],
                  ],
                ),
                if (item.notes?.trim().isNotEmpty ?? false) ...[
                  AppWhiteSpace.hXs,
                  Text(
                    item.notes!,
                    style: AppTextStyles.bodySm.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppWorkoutHistoryTokens.cardGap),
                if (item.sets.isEmpty)
                  Text(
                    AppStrings.noSetsYet,
                    style: AppTextStyles.bodySm.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  )
                else
                  for (final (set, number) in _numbered(item.sets))
                    WorkoutHistorySetRow(
                      item: set,
                      number: number,
                      unit: unit,
                      onEdit: set.hasCompletedLog && onEditSet != null
                          ? () => onEditSet!(set)
                          : null,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Working sets numbered 1, 2, 3… in order; warm-ups are not counted.
  static List<(WorkoutHistorySetItem, int)> _numbered(
    List<WorkoutHistorySetItem> sets,
  ) {
    var working = 0;
    return [
      for (final set in sets)
        (set, set.setType == SetType.warmup ? 0 : ++working),
    ];
  }
}
