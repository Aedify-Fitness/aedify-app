import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_source_label.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// True when the user's text size needs the Plan tab's stacked layouts.
abstract final class PlanLayout {
  static bool largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppPlanTokens.largeTextScale;
}

/// Flat v2 surface used across the Plan tab: surface fill, line border.
class PlanSurface extends StatelessWidget {
  const PlanSurface({
    super.key,
    required this.child,
    required this.radius,
    required this.padding,
    this.onTap,
    this.borderColor,
    this.borderWidth = AppSizing.divider,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, child: content);
    }
    return Material(
      color: context.colorScheme.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: borderColor ?? context.semanticColors.line,
          width: borderWidth,
        ),
      ),
      child: content,
    );
  }
}

/// Two-option pill segmented control (Programs / Saved workouts).
class PlanSegmentedTabs extends StatelessWidget {
  const PlanSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final stacked = PlanLayout.largeText(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          stacked ? AppPlanTokens.cardRadius : AppRadius.full,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppPlanTokens.segmentPadding),
        child: IntrinsicHeight(
          child: Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, label) in labels.indexed)
                Flexible(
                  fit: stacked ? FlexFit.loose : FlexFit.tight,
                  child: Semantics(
                    key: ValueKey('plan_tab_$index'),
                    selected: index == selectedIndex,
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    child: Material(
                      color: index == selectedIndex
                          ? cs.surfaceContainerLowest
                          : Colors.transparent,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSelected(index),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppPlanTokens.segmentHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            child: Center(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.labelMd.copyWith(
                                  fontSize: AppFontSizes.sm,
                                  color: index == selectedIndex
                                      ? cs.onSurface
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Actions a programme's options menu can take.
enum PlanProgramAction {
  edit,
  duplicate,
  toggleActive,
  complete,
  repeat,
  regenerate,
  generateFresh,
  archive,
  delete,
}

/// 44 px "…" button with a programme's edit / activate / archive / delete
/// actions. Drafts cannot be activated; completed programmes can only be
/// repeated. [filled] gives
/// it the round surface used in page headers.
class PlanProgramMenu extends ConsumerWidget {
  const PlanProgramMenu({
    super.key,
    required this.id,
    required this.active,
    required this.status,
    required this.onSelected,
    this.source,
    this.filled = false,
  });

  final String id;
  final bool active;
  final ProgramStatus status;
  final ValueChanged<PlanProgramAction> onSelected;

  /// Stored origin; only AI-generated programmes can be regenerated.
  final String? source;
  final bool filled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aiEnabled = ref.watch(AppProviders.featureFlagsProvider).aiEnabled;
    final cs = context.colorScheme;
    return SizedBox.square(
      dimension: AppSizing.minTouchTarget,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? context.semanticColors.surface2 : null,
        ),
        child: PopupMenuButton<PlanProgramAction>(
          key: ValueKey('plan_program_menu_$id'),
          tooltip: PlanStrings.programOptions,
          padding: EdgeInsets.zero,
          icon: SvgPicture.asset(
            OutlinedSvgAssets.ellipsisHorizontal,
            width: AppSizing.iconSm,
            height: AppSizing.iconSm,
            colorFilter: ColorFilter.mode(
              filled ? cs.onSurface : cs.onSurfaceVariant,
              BlendMode.srcIn,
            ),
          ),
          onSelected: onSelected,
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: PlanProgramAction.edit,
              child: Text(AppStrings.edit),
            ),
            const PopupMenuItem(
              value: PlanProgramAction.duplicate,
              child: Text(PlanStrings.duplicateProgram),
            ),
            if (status == ProgramStatus.completed) ...[
              const PopupMenuItem(
                value: PlanProgramAction.repeat,
                child: Text(PlanStrings.repeatProgram),
              ),
              if (aiEnabled && WorkoutSourceLabel.isAiGenerated(source))
                const PopupMenuItem(
                  value: PlanProgramAction.regenerate,
                  child: Text(AiGenerationStrings.regenerateWithMaxes),
                ),
              if (aiEnabled)
                const PopupMenuItem(
                  value: PlanProgramAction.generateFresh,
                  child: Text(AiGenerationStrings.generateFresh),
                ),
            ] else if (status != ProgramStatus.draft) ...[
              PopupMenuItem(
                value: PlanProgramAction.toggleActive,
                child: Text(
                  active
                      ? PlanStrings.deactivateProgram
                      : AppStrings.activateProgramme,
                ),
              ),
              const PopupMenuItem(
                value: PlanProgramAction.complete,
                child: Text(PlanStrings.markCompleted),
              ),
            ],
            const PopupMenuItem(
              value: PlanProgramAction.archive,
              child: Text(AppStrings.archiveProgramme),
            ),
            const PopupMenuItem(
              value: PlanProgramAction.delete,
              child: Text(AppStrings.deleteProgramme),
            ),
          ],
        ),
      ),
    );
  }
}

/// One non-active programme: name, status and length, options menu.
class PlanProgramRow extends StatelessWidget {
  const PlanProgramRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.menu,
  });

  final ProgrammeListItem item;
  final VoidCallback onTap;
  final Widget menu;

  String get _status => switch (item.status) {
    ProgramStatus.draft => AppStrings.programmeDraft,
    ProgramStatus.completed => AppStrings.completed,
    _ => AppStrings.programmeInactive,
  };

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final meta = PlanStrings.joined([
      WorkoutSourceLabel.of(item.source),
      _status,
      if (item.weeksTotal case final weeks?) PlanStrings.weeksLong(weeks),
      if (item.daysPerWeek case final days?) PlanStrings.daysAWeek(days),
    ]);
    return PlanSurface(
      key: ValueKey('plan_program_${item.id}'),
      radius: AppPlanTokens.dayRadius,
      padding: const EdgeInsets.only(
        left: AppPlanTokens.dayPadding,
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        right: AppSpacing.xs,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.compact),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: AppTextStyles.labelMd.copyWith(color: cs.onSurface),
                  ),
                  AppWhiteSpace.hXxs,
                  Text(
                    meta,
                    style: AppTextStyles.labelSm.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
          menu,
        ],
      ),
    );
  }
}
