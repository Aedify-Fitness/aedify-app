import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/application/bodymap_results_providers.dart';
import 'package:aedify/features/bodymap/bodymap_strings.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/exercise_library/exercise_filter_strings.dart';
import 'package:aedify/shared/components/app_page_parts.dart';
import 'package:aedify/shared/components/app_segmented_tabs.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// "Browse by muscle" (designs `Bodymap` and `BodymapBack`): pick muscles on
/// either side of the body, by tapping the figure or the chips, then show
/// the exercises that work any of them in the Library.
class BodymapScreen extends ConsumerWidget {
  const BodymapScreen({super.key});

  /// Chips per side, in the design's order. Shoulders, forearms and calves
  /// show on both sides.
  static const chips = {
    BodymapViewSide.front: [
      BodymapBucket.chest,
      BodymapBucket.shoulders,
      BodymapBucket.biceps,
      BodymapBucket.core,
      BodymapBucket.quads,
      BodymapBucket.forearms,
      BodymapBucket.adductors,
      BodymapBucket.calves,
      BodymapBucket.neck,
      BodymapBucket.feet,
    ],
    BodymapViewSide.back: [
      BodymapBucket.shoulders,
      BodymapBucket.back,
      BodymapBucket.triceps,
      BodymapBucket.glutes,
      BodymapBucket.hamstrings,
      BodymapBucket.calves,
      BodymapBucket.forearms,
      BodymapBucket.neck,
      BodymapBucket.feet,
    ],
  };

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.exercises().name);
    }
  }

  /// Selected muscles in enum order, so the summary reads the same however
  /// they were picked.
  static List<BodymapBucket> _ordered(Set<BodymapBucket> selected) => [
    for (final bucket in BodymapBucket.values)
      if (selected.contains(bucket)) bucket,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = AppProviders.bodymapSelectionControllerProvider;
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final bits = BodymapResultsProviders.mask(state.selected);
    final count = ref
        .watch(BodymapResultsProviders.countProvider(bits))
        .asData
        ?.value;
    final alsoWorked = state.selected.isEmpty
        ? const <BodymapBucket>{}
        : ref
                  .watch(BodymapResultsProviders.alsoWorkedProvider(bits))
                  .asData
                  ?.value ??
              const <BodymapBucket>{};
    final labels = [for (final b in _ordered(state.selected)) b.label];

    void apply() {
      final search = ref.read(AppProviders.exerciseSearchControllerProvider);
      ref
          .read(AppProviders.exerciseSearchControllerProvider.notifier)
          .updateFilters(
            search.filters.copyWith(
              muscles: state.selected,
              clearMuscleGroup: state.selected.isNotEmpty,
              clearModality: state.selected.isNotEmpty,
            ),
          );
      _back(context);
    }

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLibraryTokens.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.only(
                left: AppSpacing.marginMobile,
                right: AppSpacing.marginMobile,
                top: AppSpacing.sm,
                bottom: AppSpacing.lg,
              ),
              children: [
                AppPageHeader(
                  title: BodymapStrings.title,
                  onBack: () => _back(context),
                ),
                AppWhiteSpace.hMd,
                AppSegmentedTabs(
                  keyPrefix: 'bodymap_side',
                  labels: [
                    for (final side in BodymapViewSide.values)
                      BodymapStrings.side(side),
                  ],
                  selectedIndex: state.side.index,
                  onSelected: (index) =>
                      controller.setSide(BodymapViewSide.values[index]),
                ),
                AppWhiteSpace.hMd,
                _FigureCard(
                  side: state.side,
                  selected: state.selected,
                  alsoWorked: alsoWorked,
                  semanticLabel: BodymapStrings.figure(state.side, labels),
                  onTap: controller.toggle,
                  onFlip: controller.flip,
                ),
                AppWhiteSpace.hMd,
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          labels.isEmpty
                              ? BodymapStrings.noneSelected
                              : BodymapStrings.selected(labels),
                          key: const ValueKey('bodymap_selected'),
                          style: AppTextStyles.labelMd.copyWith(
                            fontSize: AppFontSizes.body,
                            color: labels.isEmpty
                                ? context.colorScheme.onSurfaceVariant
                                : context.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (labels.isNotEmpty)
                      TextButton(
                        key: const ValueKey('bodymap_clear'),
                        onPressed: controller.clear,
                        style: TextButton.styleFrom(
                          foregroundColor: context.semanticColors.blueText,
                          textStyle: AppTextStyles.labelMd.copyWith(
                            fontSize: AppFontSizes.sm,
                          ),
                          minimumSize: const Size(
                            AppSizing.minTouchTarget,
                            AppSizing.minTouchTarget,
                          ),
                        ),
                        child: const Text(BodymapStrings.clear),
                      ),
                  ],
                ),
                AppWhiteSpace.hSm,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final bucket in chips[state.side]!)
                      _MuscleChip(
                        key: ValueKey('bodymap_chip_${bucket.name}'),
                        label: bucket.label,
                        selected: state.selected.contains(bucket),
                        onTap: () => controller.toggle(bucket),
                      ),
                  ],
                ),
                AppWhiteSpace.hLg,
                FilledButton(
                  key: const ValueKey('bodymap_show'),
                  style: AppPillButtons.primary(context).copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size.fromHeight(AppBodymapTokens.showHeight),
                    ),
                    textStyle: WidgetStatePropertyAll(
                      AppTextStyles.labelMd.copyWith(fontSize: AppFontSizes.md),
                    ),
                  ),
                  onPressed: count == null ? null : apply,
                  child: Text(
                    count == null
                        ? BodymapStrings.counting
                        : ExerciseFilterStrings.showCount(count),
                    textAlign: TextAlign.center,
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

/// White card holding the figure, the Flip button and the legend.
class _FigureCard extends StatelessWidget {
  const _FigureCard({
    required this.side,
    required this.selected,
    required this.alsoWorked,
    required this.semanticLabel,
    required this.onTap,
    required this.onFlip,
  });

  final BodymapViewSide side;
  final Set<BodymapBucket> selected;
  final Set<BodymapBucket> alsoWorked;
  final String semanticLabel;
  final ValueChanged<BodymapBucket> onTap;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final palette = BodymapFigurePalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppBodymapTokens.cardRadius),
        border: Border.all(color: context.semanticColors.line),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(
              top: AppBodymapTokens.cardTop,
              bottom: AppBodymapTokens.cardBottom,
              left: AppSpacing.controlGap,
              right: AppSpacing.controlGap,
            ),
            child: Column(
              children: [
                Consumer(
                  builder: (context, ref, _) => BodymapFigure(
                    key: ValueKey('bodymap_figure_${side.name}'),
                    body: ref.watch(BodymapBodyProvider.body),
                    side: side,
                    primary: selected,
                    secondary: alsoWorked.difference(selected),
                    width: AppBodymapTokens.figureWidth,
                    height: AppBodymapTokens.figureHeight,
                    semanticLabel: semanticLabel,
                    onTap: onTap,
                  ),
                ),
                AppWhiteSpace.hSm,
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppBodymapTokens.legendGap,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _Legend(
                      label: BodymapStrings.selectedLegend,
                      fill: palette.primaryFill,
                    ),
                    _Legend(
                      label: BodymapStrings.alsoWorked,
                      fill: palette.secondaryFill,
                      stroke: palette.secondaryStroke,
                    ),
                    _Legend(
                      label: BodymapStrings.tapToAdd,
                      fill: palette.idleFill,
                      stroke: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: AppBodymapTokens.flipInset,
            right: AppBodymapTokens.flipInset,
            child: Tooltip(
              message: BodymapStrings.flipTooltip,
              child: FilledButton.icon(
                key: const ValueKey('bodymap_flip'),
                onPressed: onFlip,
                style: AppPillButtons.secondary(context).copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size(AppSizing.minTouchTarget, AppBodymapTokens.flipHeight),
                  ),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: AppSpacing.controlGap),
                  ),
                  textStyle: WidgetStatePropertyAll(
                    AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.label,
                    ),
                  ),
                ),
                icon: SvgPicture.asset(
                  OutlinedSvgAssets.arrowPath,
                  width: AppBodymapTokens.flipIcon,
                  height: AppBodymapTokens.flipIcon,
                  colorFilter: ColorFilter.mode(cs.onSurface, BlendMode.srcIn),
                ),
                label: const Text(BodymapStrings.flip),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.fill, this.stroke});
  final String label;
  final Color fill;
  final Color? stroke;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: AppBodymapTokens.legendSwatch,
        height: AppBodymapTokens.legendSwatch,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(
            AppBodymapTokens.legendSwatchRadius,
          ),
          border: stroke == null ? null : Border.all(color: stroke!),
        ),
      ),
      AppWhiteSpace.wXs,
      Text(
        label,
        style: AppTextStyles.labelXs.copyWith(
          fontSize: AppFontSizes.xs,
          fontWeight: FontWeight.w600,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

/// Toggle chip: filled when chosen, outlined otherwise.
class _MuscleChip extends StatelessWidget {
  const _MuscleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: selected ? cs.primary : cs.surfaceContainerLowest,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppLibraryTokens.chipHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLibraryTokens.chipHorizontal,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                label,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
