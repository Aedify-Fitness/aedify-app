import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/presentation/generation_labels.dart';
import 'package:aedify/features/programmes/domain/saved_workout_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_widgets.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_source_label.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/constants/svg_assets_solid.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Actions offered from a saved workout card's options menu.
enum SavedWorkoutCardAction {
  favourite,
  edit,
  duplicate,
  archive,
  restore,
  delete,
}

/// v2 saved workout card: name, focus tag, meta line and muscle chips.
///
/// The whole card opens the workout; secondary actions live in the menu.
class SavedWorkoutListTile extends StatelessWidget {
  const SavedWorkoutListTile({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAction,
    this.now,
  });

  final SavedWorkoutListItem item;
  final VoidCallback onTap;
  final ValueChanged<SavedWorkoutCardAction> onAction;

  /// Reference time for the "last run" label; defaults to now.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final meta = PlanStrings.savedWorkoutMeta(
      exercises: item.exerciseCount,
      supersets: item.supersetCount,
      minutes: item.estimatedDurationMinutes,
      lastRun: item.lastRunAt == null
          ? null
          : PlanStrings.lastRunDay(item.lastRunAt!, now ?? DateTime.now()),
    );
    final focus = item.focus.trim();
    return Semantics(
      button: true,
      child: PlanSurface(
        key: ValueKey('saved_workout_card_${item.id}'),
        radius: AppPlanTokens.savedCardRadius,
        padding: const EdgeInsets.symmetric(
          horizontal: AppPlanTokens.savedCardPadding,
          vertical: AppPlanTokens.savedCardPadding,
        ),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: AppPlanTokens.savedTitleTop,
                    ),
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.name,
                          style: AppTextStyles.titleMd.copyWith(
                            fontSize: AppFontSizes.md,
                            color: cs.onSurface,
                          ),
                        ),
                        if (item.isFavorite)
                          Semantics(
                            label: PlanStrings.favourite,
                            child: SvgPicture.asset(
                              SolidSvgAssets.star,
                              key: ValueKey('saved_workout_star_${item.id}'),
                              width: AppSizing.iconXs,
                              height: AppSizing.iconXs,
                              colorFilter: ColorFilter.mode(
                                context.semanticColors.ember,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (focus.isNotEmpty || item.isArchived) ...[
                  AppWhiteSpace.wSm,
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppPlanTokens.savedTitleTop,
                    ),
                    child: _Tag(
                      label: item.isArchived ? PlanStrings.archived : focus,
                      quiet: item.isArchived,
                    ),
                  ),
                ],
                _CardMenu(item: item, onSelected: onAction),
              ],
            ),
            AppWhiteSpace.hSm,
            Text(
              meta,
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w400,
                color: cs.onSurfaceVariant,
              ),
            ),
            if (item.muscleGroups.isNotEmpty || item.source != null) ...[
              const SizedBox(height: AppPlanTokens.savedCardGap),
              Wrap(
                spacing: AppSpacing.snug,
                runSpacing: AppSpacing.snug,
                children: [
                  if (item.source case final source?)
                    AppValueBadge(
                      label: WorkoutSourceLabel.of(source),
                      tone: WorkoutSourceLabel.isCustom(source)
                          ? AppRowValueTone.plain
                          : AppRowValueTone.on,
                    ),
                  if (GeneratedTrainingStyle.fromCode(item.trainingStyle)
                      case final style?)
                    AppValueBadge(
                      label: GenerationLabels.style(style),
                      tone: AppRowValueTone.on,
                    ),
                  for (final muscle in item.muscleGroups)
                    AppQuietChip(label: muscle),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.quiet});

  final String label;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppPlanTokens.badgeHorizontal,
        vertical: AppPlanTokens.badgeVertical,
      ),
      decoration: BoxDecoration(
        color: quiet ? semantic.surface2 : semantic.irisSoft,
        borderRadius: BorderRadius.circular(AppPlanTokens.badgeRadius),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSm.copyWith(
          fontSize: AppFontSizes.xs,
          fontWeight: FontWeight.w600,
          color: quiet ? context.colorScheme.onSurfaceVariant : semantic.iris,
        ),
      ),
    );
  }
}

class _CardMenu extends StatelessWidget {
  const _CardMenu({required this.item, required this.onSelected});

  final SavedWorkoutListItem item;
  final ValueChanged<SavedWorkoutCardAction> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizing.minTouchTarget,
    child: PopupMenuButton<SavedWorkoutCardAction>(
      key: ValueKey('saved_workout_menu_${item.id}'),
      tooltip: AppStrings.workoutOptions,
      padding: EdgeInsets.zero,
      popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      icon: SvgPicture.asset(
        OutlinedSvgAssets.ellipsisHorizontal,
        width: AppSizing.iconSm,
        height: AppSizing.iconSm,
        colorFilter: ColorFilter.mode(
          context.colorScheme.onSurfaceVariant,
          BlendMode.srcIn,
        ),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        if (!item.isArchived)
          PopupMenuItem(
            value: SavedWorkoutCardAction.favourite,
            child: Text(
              item.isFavorite
                  ? PlanStrings.removeFromFavourites
                  : PlanStrings.addToFavourites,
            ),
          ),
        const PopupMenuItem(
          value: SavedWorkoutCardAction.edit,
          child: Text(AppStrings.editWorkout),
        ),
        const PopupMenuItem(
          value: SavedWorkoutCardAction.duplicate,
          child: Text(PlanStrings.duplicateWorkout),
        ),
        if (item.isArchived)
          const PopupMenuItem(
            value: SavedWorkoutCardAction.restore,
            child: Text(PlanStrings.restoreWorkout),
          )
        else
          const PopupMenuItem(
            value: SavedWorkoutCardAction.archive,
            child: Text(AppStrings.archiveWorkout),
          ),
        PopupMenuItem(
          value: SavedWorkoutCardAction.delete,
          child: Text(
            AppStrings.deleteWorkout,
            style: AppTextStyles.bodyMd.copyWith(
              color: context.colorScheme.error,
            ),
          ),
        ),
      ],
    ),
  );
}
