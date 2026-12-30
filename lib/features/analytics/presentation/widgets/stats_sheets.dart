import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_insights_providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_csv.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// How long the best estimate has held: from the session it was first
/// reached to the latest session.
class StatsPlateauHold {
  const StatsPlateauHold({
    required this.bestKg,
    required this.firstBestIndex,
    required this.sessions,
    required this.weeks,
  });

  /// Null with no points.
  static StatsPlateauHold? from(List<AnalyticsChartPoint> points) {
    if (points.isEmpty) return null;
    var bestIndex = 0;
    for (var i = 1; i < points.length; i++) {
      if (points[i].value > points[bestIndex].value) bestIndex = i;
    }
    final days = points.last.date.difference(points[bestIndex].date).inDays;
    return StatsPlateauHold(
      bestKg: points[bestIndex].value,
      firstBestIndex: bestIndex,
      sessions: points.length - bestIndex,
      weeks: days <= 0 ? 1 : (days / DateTime.daysPerWeek).ceil(),
    );
  }

  final double bestKg;
  final int firstBestIndex;
  final int sessions;
  final int weeks;
}

/// Plateau evidence: per-session e1RM bars and how long the best has held.
/// Suggestions are left to the AI Trainer flow (PRD FR-7.1.5).
class PlateauEvidenceSheet extends ConsumerWidget {
  const PlateauEvidenceSheet({
    super.key,
    required this.exerciseId,
    required this.name,
    required this.onHistory,
  });
  final int exerciseId;
  final String name;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    // Plateau checks look back four weeks; show the same window.
    final view = ref
        .watch(
          AnalyticsViewProviders.dataProvider((
            range: AnalyticsRange.fourWeeks,
            exerciseId: exerciseId,
          )),
        )
        .asData
        ?.value;
    final unit =
        ref.watch(AnalyticsViewProviders.unitsProvider).asData?.value ??
        PreferredUnit.metric;
    final points = view?.strengthTrend ?? const <AnalyticsChartPoint>[];
    final hold = StatsPlateauHold.from(points);
    final body = AppTextStyles.bodyMd.copyWith(color: cs.onSurface);
    return AppSheetPanel(
      key: const ValueKey('plateau_sheet'),
      title: StatsStrings.reviewTitle(AnalyticsStrings.reviewPlateau, name),
      subtitle: StatsStrings.plateauSubtitle,
      children: [
        if (hold != null && points.length > 1) ...[
          Semantics(
            label: StatsStrings.plateauBarsSemantics(
              points.length,
              AnalyticsFormat.weight(hold.bestKg, unit),
            ),
            child: ExcludeSemantics(
              child: _EvidenceBars(points: points, hold: hold),
            ),
          ),
          Text.rich(
            TextSpan(
              style: body,
              children: [
                const TextSpan(text: StatsStrings.heldPrefix),
                TextSpan(
                  text: AnalyticsFormat.weight(hold.bestKg, unit),
                  style: body.copyWith(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: StatsStrings.heldSuffix(hold.weeks, hold.sessions),
                ),
              ],
            ),
          ),
        ] else
          Text(AnalyticsStrings.plateauHint, style: body),
        FilledButton(
          key: const ValueKey('plateau_sheet_history'),
          style: AppPillButtons.primary(context),
          onPressed: () {
            context.pop();
            onHistory();
          },
          child: const Text(StatsStrings.seeFullHistory),
        ),
      ],
    );
  }
}

class _EvidenceBars extends StatelessWidget {
  const _EvidenceBars({required this.points, required this.hold});
  final List<AnalyticsChartPoint> points;
  final StatsPlateauHold hold;

  @override
  Widget build(BuildContext context) {
    final low = points
        .map((point) => point.value)
        .reduce((a, b) => a < b ? a : b);
    final span = hold.bestKg - low;
    const floor = AppStatsTokens.evidenceBarFloor;
    return Container(
      height: AppStatsTokens.evidenceHeight,
      padding: const EdgeInsets.all(AppStatsTokens.evidencePadding),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppStatsTokens.evidenceRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, point) in points.indexed) ...[
            if (index > 0) const SizedBox(width: AppStatsTokens.evidenceBarGap),
            Expanded(
              child: FractionallySizedBox(
                heightFactor: span <= 0
                    ? 1
                    : floor + (1 - floor) * (point.value - low) / span,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: index >= hold.firstBestIndex
                        ? context.semanticColors.ember
                        : context.semanticColors.blueText,
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.evidenceBarRadius,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Export review: pick a range, see what is included, then save.
/// Returns the chosen range on Save, or null on Cancel/close.
class AnalyticsExportSheet extends ConsumerStatefulWidget {
  const AnalyticsExportSheet({super.key, required this.initialRange});
  final AnalyticsRange initialRange;

  @override
  ConsumerState<AnalyticsExportSheet> createState() =>
      _AnalyticsExportSheetState();
}

class _AnalyticsExportSheetState extends ConsumerState<AnalyticsExportSheet> {
  late AnalyticsRange _range = widget.initialRange;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sets = ref
        .watch(
          AnalyticsViewProviders.dataProvider((
            range: _range,
            exerciseId: null,
          )),
        )
        .asData
        ?.value
        .workingSets;
    final insights = ref
        .watch(AnalyticsInsightsProviders.data(_range))
        .asData
        ?.value;
    final heading = AppTextStyles.labelSm.copyWith(
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
    );
    final text = AppTextStyles.bodySm.copyWith(height: 21 / 14);
    return AppSheetPanel(
      key: const ValueKey('analytics_export_sheet'),
      title: AnalyticsStrings.exportCsv,
      subtitle: StatsStrings.exportSubtitle,
      children: [
        AnalyticsRangePicker(
          range: _range,
          keyPrefix: 'analytics_export_range',
          onChanged: (range) => setState(() => _range = range),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(AppStatsTokens.boxRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppStatsTokens.boxPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(StatsStrings.exportIncludedTitle, style: heading),
                AppWhiteSpace.hSm,
                Text(
                  StatsStrings.exportIncluded,
                  style: text.copyWith(color: cs.onSurface),
                ),
                AppWhiteSpace.hMd,
                Text(StatsStrings.exportLeftOutTitle, style: heading),
                AppWhiteSpace.hSm,
                Text(
                  StatsStrings.exportLeftOut,
                  style: text.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppStatsTokens.statTileRadius),
            border: Border.all(color: context.semanticColors.line),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppStatsTokens.rowHorizontal,
              vertical: AppStatsTokens.rowVertical,
            ),
            child: Row(
              children: [
                Container(
                  width: AppStatsTokens.fileIconSize,
                  height: AppStatsTokens.fileIconSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.semanticColors.irisSoft,
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.fileIconRadius,
                    ),
                  ),
                  child: Text(
                    StatsStrings.csvBadge,
                    style: AppTextStyles.labelXs.copyWith(
                      fontFamily: AppTextStyles.interTight,
                      fontSize: AppFontSizes.tag,
                      fontWeight: FontWeight.w700,
                      color: context.semanticColors.iris,
                    ),
                  ),
                ),
                AppWhiteSpace.wMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AnalyticsCsv.filename,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.sm,
                          fontFamily: AppTextStyles.interTight,
                          color: cs.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      AnalyticsCaption(
                        sets == null || insights == null
                            ? AppStrings.loading
                            : StatsStrings.exportCounts(
                                sets,
                                insights.measurements.length,
                                insights.adherence.fold(
                                  0,
                                  (total, programme) => total + programme.due,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _ExportActions(onSave: () => context.pop(_range)),
      ],
    );
  }
}

class _ExportActions extends StatelessWidget {
  const _ExportActions({required this.onSave});
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    const height = WidgetStatePropertyAll(
      Size(AppSizing.minTouchTarget, AppStatsTokens.primaryButtonHeight),
    );
    final cancel = FilledButton(
      key: const ValueKey('analytics_export_cancel'),
      style: AppPillButtons.secondary(context).copyWith(minimumSize: height),
      onPressed: () => context.pop(),
      child: const Text(AppStrings.cancel),
    );
    final save = FilledButton(
      key: const ValueKey('analytics_export_save'),
      style: AppPillButtons.primary(context).copyWith(minimumSize: height),
      onPressed: onSave,
      child: const Text(StatsStrings.saveCsv),
    );
    if (AnalyticsLayout.largeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [save, AppWhiteSpace.hSm, cancel],
      );
    }
    return Row(
      children: [
        cancel,
        const SizedBox(width: AppSpacing.compact),
        Expanded(child: save),
      ],
    );
  }
}

/// Lists the lifts with a starting max; tapping one opens its history.
class StrengthHistoryPickerSheet extends StatelessWidget {
  const StrengthHistoryPickerSheet({
    super.key,
    required this.baselines,
    required this.unit,
    required this.onExercise,
  });
  final List<StrengthBaseline> baselines;
  final PreferredUnit unit;
  final ValueChanged<int> onExercise;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return AppSheetPanel(
      key: const ValueKey('strength_history_picker'),
      title: AnalyticsStrings.strengthHistory,
      subtitle: StatsStrings.chooseLift,
      children: [
        AnalyticsPanel(
          radius: AppStatsTokens.listRadius,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, baseline) in baselines.indexed) ...[
                if (index > 0)
                  Divider(
                    height: AppSizing.divider,
                    thickness: AppSizing.divider,
                    color: context.semanticColors.line,
                  ),
                InkWell(
                  key: ValueKey('strength_history_pick_${baseline.exerciseId}'),
                  onTap: () {
                    context.pop();
                    onExercise(baseline.exerciseId);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppStatsTokens.rowHorizontal,
                      vertical: AppStatsTokens.rowVertical,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            baseline.exerciseName,
                            style: AppTextStyles.labelMd.copyWith(
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        AppWhiteSpace.wSm,
                        AnalyticsCaption(
                          AnalyticsFormat.weight(baseline.weightKg, unit),
                        ),
                        AppWhiteSpace.wSm,
                        SvgPicture.asset(
                          OutlinedSvgAssets.chevronRight,
                          width: AppStatsTokens.exportChevronSize,
                          height: AppStatsTokens.exportChevronSize,
                          colorFilter: ColorFilter.mode(
                            cs.onSurfaceVariant,
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
