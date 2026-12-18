import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/features/analytics/presentation/widgets/stats_sheets.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StrengthBaselinePanel extends ConsumerWidget {
  const StrengthBaselinePanel({
    super.key,
    required this.unit,
    this.exerciseId,
    this.onExercise,
    this.currentMaxKg = const {},
  });
  final PreferredUnit unit;
  final int? exerciseId;
  final ValueChanged<int>? onExercise;

  /// Current all-time estimated-1RM record per exercise, for "start → now".
  final Map<int, double> currentMaxKg;

  /// One lift opens straight away; several open a picker.
  void _openHistory(BuildContext context, List<StrengthBaseline> baselines) {
    final open = onExercise!;
    if (baselines.length == 1) {
      open(baselines.single.exerciseId);
      return;
    }
    AppSheetPanel.show<void>(
      context,
      StrengthHistoryPickerSheet(
        baselines: baselines,
        unit: unit,
        onExercise: open,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(StrengthBaselineProviders.baselines)
      .when(
        loading: () => const AnalyticsLoading(),
        error: (_, _) => AnalyticsMessage(
          message: AppErrorStrings.analyticsLoadFailed,
          error: true,
          action: AppStrings.retry,
          onAction: () => ref.invalidate(StrengthBaselineProviders.baselines),
        ),
        data: (all) {
          final selected = all
              .where((b) => exerciseId == null || b.exerciseId == exerciseId)
              .toList();
          if (selected.isEmpty) return const SizedBox.shrink();
          return AnalyticsPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AnalyticsSectionTitle(AnalyticsStrings.startingStrength),
                AppWhiteSpace.hXs,
                Text(
                  StatsStrings.startingStrengthHint,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w400,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                for (final baseline in selected)
                  _BaselineEntry(
                    baseline: baseline,
                    currentKg: currentMaxKg[baseline.exerciseId],
                    unit: unit,
                    onExercise: onExercise,
                  ),
                if (onExercise != null) ...[
                  AppWhiteSpace.hSm,
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AnalyticsLink(
                      key: const ValueKey('strength_history_link'),
                      label: AnalyticsStrings.viewStrengthHistory,
                      onPressed: () => _openHistory(context, selected),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
}

class _BaselineEntry extends StatelessWidget {
  const _BaselineEntry({
    required this.baseline,
    required this.currentKg,
    required this.unit,
    this.onExercise,
  });
  final StrengthBaseline baseline;
  final double? currentKg;
  final PreferredUnit unit;
  final ValueChanged<int>? onExercise;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final start = AnalyticsFormat.weight(baseline.weightKg, unit);
    final current = currentKg;
    final scale =
        (current == null || current < baseline.weightKg
            ? baseline.weightKg
            : current) *
        AppStatsTokens.baselineScale;
    final startShare = scale <= 0 ? 0.0 : baseline.weightKg / scale;
    final gainShare =
        current == null || scale <= 0 || current <= baseline.weightKg
        ? 0.0
        : (current - baseline.weightKg) / scale;
    final content = Padding(
      padding: const EdgeInsets.only(top: AppStatsTokens.cardGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.sm,
            children: [
              Text(
                baseline.exerciseName,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  color: cs.onSurface,
                ),
              ),
              Text.rich(
                TextSpan(
                  style: AppTextStyles.bodySm.copyWith(
                    color: cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  children: [
                    TextSpan(text: start),
                    if (current != null) ...[
                      const TextSpan(text: ' → '),
                      TextSpan(
                        text: AnalyticsFormat.weight(current, unit),
                        style: AppTextStyles.bodySm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.snug),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                AppStatsTokens.baselineBarRadius,
              ),
              child: SizedBox(
                height: AppStatsTokens.baselineBarHeight,
                child: ColoredBox(
                  color: context.semanticColors.surface2,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return Stack(
                        children: [
                          Positioned(
                            left: AppSpacing.zero,
                            top: AppSpacing.zero,
                            bottom: AppSpacing.zero,
                            width: width * startShare.clamp(0, 1),
                            child: Opacity(
                              opacity: AppStatsTokens.baselineStartOpacity,
                              child: ColoredBox(color: cs.onSurfaceVariant),
                            ),
                          ),
                          Positioned(
                            left: width * startShare.clamp(0, 1),
                            top: AppSpacing.zero,
                            bottom: AppSpacing.zero,
                            width: width * gainShare.clamp(0, 1),
                            child: ColoredBox(
                              color: context.semanticColors.blueText,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.snug),
          AnalyticsCaption(
            StatsStrings.userEnteredOn(
              AnalyticsStrings.userEnteredMax,
              AnalyticsFormat.shortDate(baseline.recordedAt),
            ),
          ),
        ],
      ),
    );
    return onExercise == null
        ? content
        : InkWell(
            key: ValueKey('strength_baseline_${baseline.exerciseId}'),
            onTap: () => onExercise!(baseline.exerciseId),
            child: content,
          );
  }
}
