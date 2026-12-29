import 'package:aedify/features/analytics/exercise_history_strings.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/formatters/distance_formatter.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

/// One value per session, in canonical units (kg or metres).
typedef ExerciseHistoryPoint = ({DateTime date, double value});

/// What the chart plots: its legend, empty text, and how canonical values
/// are shown in the user's units.
class ExerciseHistoryChartMetric {
  const ExerciseHistoryChartMetric({
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.emptyMessage,
    required this.display,
    required this.format,
    required this.summary,
  });

  /// e1RM (solid) and top set (dashed), in the user's weight unit.
  factory ExerciseHistoryChartMetric.strength(PreferredUnit unit) =>
      ExerciseHistoryChartMetric(
        primaryLabel: ExerciseHistoryStrings.estimatedMax,
        secondaryLabel: ExerciseHistoryStrings.topSet,
        emptyMessage: ExerciseHistoryStrings.chartEmpty,
        display: unit.toDisplayWeight,
        format: (kg) => AnalyticsFormat.weight(kg, unit),
        summary: ExerciseHistoryStrings.chartSummary,
      );

  /// Distance per session (solid) and longest set (dashed), in metres or
  /// yards.
  factory ExerciseHistoryChartMetric.distance(PreferredUnit unit) =>
      ExerciseHistoryChartMetric(
        primaryLabel: ExerciseHistoryStrings.sessionDistance,
        secondaryLabel: ExerciseHistoryStrings.longestSet,
        emptyMessage: ExerciseHistoryStrings.distanceChartEmpty,
        display: unit.toDisplayDistance,
        format: (metres) => DistanceFormatter.label(metres, unit),
        summary: ExerciseHistoryStrings.distanceChartSummary,
      );

  /// Longest hold (solid) and time per session (dashed), in seconds,
  /// labelled as m:ss.
  factory ExerciseHistoryChartMetric.hold() => ExerciseHistoryChartMetric(
    primaryLabel: ExerciseHistoryStrings.longestHold,
    secondaryLabel: ExerciseHistoryStrings.sessionTime,
    emptyMessage: ExerciseHistoryStrings.holdChartEmpty,
    display: (seconds) => seconds,
    format: (seconds) => AnalyticsFormat.clock(seconds.round()),
    summary: ExerciseHistoryStrings.holdChartSummary,
  );

  final String primaryLabel;
  final String secondaryLabel;
  final String emptyMessage;
  final double Function(double canonical) display;
  final String Function(double canonical) format;
  final String Function(String first, String last) summary;
}

/// A primary trend (solid) and a secondary trend (dashed) per session, with
/// an optional reference value as a hollow dot (ExerciseHistory design).
class ExerciseHistoryChart extends StatelessWidget {
  const ExerciseHistoryChart({
    super.key,
    required this.primary,
    required this.secondary,
    required this.metric,
    this.reference,
    this.referenceLabel,
  });

  final List<ExerciseHistoryPoint> primary;
  final List<ExerciseHistoryPoint> secondary;
  final ExerciseHistoryChartMetric metric;

  /// The profile 1RM on strength charts.
  final ExerciseHistoryPoint? reference;
  final String? referenceLabel;

  static const _msPerDay = 86400000;

  static double _x(DateTime date) => date.millisecondsSinceEpoch / _msPerDay;

  /// Up to four evenly spaced month labels across the visible dates.
  static List<String> monthLabels(DateTime first, DateTime last) {
    final span = last.difference(first);
    if (span.inDays < 1) return [AnalyticsFormat.month(first)];
    final labels = <String>[];
    for (var i = 0; i < 4; i++) {
      final label = AnalyticsFormat.month(first.add(span * (i / 3)));
      if (labels.isEmpty || labels.last != label) labels.add(label);
    }
    return labels;
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final all = [...primary, ...secondary, ?reference];
    final hasLines = all.isNotEmpty;
    final dates = all.map((p) => p.date).toList()..sort();

    return Container(
      key: const Key('exercise_history_chart'),
      padding: const EdgeInsets.all(AppExerciseHistoryTokens.cardPadding),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: semantic.line),
        borderRadius: BorderRadius.circular(
          AppExerciseHistoryTokens.cardRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              _LegendItem(
                label: metric.primaryLabel,
                swatch: _LegendLine(color: semantic.blueText),
              ),
              _LegendItem(
                label: metric.secondaryLabel,
                swatch: _LegendLine(color: semantic.iris),
              ),
              if (reference != null && referenceLabel != null)
                _LegendItem(
                  label: referenceLabel!,
                  muted: true,
                  swatch: _LegendDot(color: cs.onSurfaceVariant),
                ),
            ],
          ),
          const SizedBox(height: AppExerciseHistoryTokens.gap),
          if (!hasLines)
            SizedBox(
              height: AppExerciseHistoryTokens.chartHeight,
              child: Center(
                child: Text(
                  metric.emptyMessage,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySm.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            Semantics(
              label: primary.length < 2
                  ? null
                  : metric.summary(
                      metric.format(primary.first.value),
                      metric.format(primary.last.value),
                    ),
              child: ExcludeSemantics(
                child: SizedBox(
                  height: AppExerciseHistoryTokens.chartHeight,
                  child: _chart(context, all),
                ),
              ),
            ),
            AppWhiteSpace.hXs,
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in monthLabels(dates.first, dates.last))
                    Text(
                      label,
                      style: AppTextStyles.bodySm.copyWith(
                        fontSize: AppFontSizes.xs,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart(BuildContext context, List<ExerciseHistoryPoint> all) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final values = all.map((p) => metric.display(p.value));
    final maxY =
        values.reduce((a, b) => a > b ? a : b) *
        AppExerciseHistoryTokens.chartHeadroom;
    final minY =
        (values.reduce((a, b) => a < b ? a : b) *
                AppExerciseHistoryTokens.chartFloor)
            .floorToDouble();
    List<FlSpot> spots(List<ExerciseHistoryPoint> points) => [
      for (final p in points) FlSpot(_x(p.date), metric.display(p.value)),
    ];
    LineChartBarData line(
      List<FlSpot> data,
      Color color, {
      bool dashed = false,
    }) => LineChartBarData(
      spots: data,
      color: color,
      barWidth: AppExerciseHistoryTokens.lineWidth,
      isCurved: false,
      dashArray: dashed
          ? const [
              AppExerciseHistoryTokens.dashLength,
              AppExerciseHistoryTokens.dashGap,
            ]
          : null,
      dotData: FlDotData(show: data.length == 1),
    );
    final interval = (maxY - minY) / (AppExerciseHistoryTokens.gridLines - 1);
    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: interval <= 0 ? 1 : interval,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: semantic.line, strokeWidth: AppSpacing.xxxs),
        ),
        lineBarsData: [
          if (secondary.isNotEmpty)
            line(spots(secondary), semantic.iris, dashed: true),
          if (primary.isNotEmpty) line(spots(primary), semantic.blueText),
          if (reference != null)
            LineChartBarData(
              spots: spots([reference!]),
              color: Colors.transparent,
              barWidth: AppSpacing.zero,
              dotData: FlDotData(
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: AppExerciseHistoryTokens.profileDotRadius,
                  color: cs.surfaceContainerLowest,
                  strokeColor: cs.onSurfaceVariant,
                  strokeWidth: AppExerciseHistoryTokens.profileDotStroke,
                ),
              ),
            ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.swatch,
    this.muted = false,
  });

  final String label;
  final Widget swatch;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: AppSpacing.snug),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.labelMd.copyWith(
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w600,
              color: muted ? cs.onSurfaceVariant : cs.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: AppExerciseHistoryTokens.legendLineWidth,
    height: AppExerciseHistoryTokens.legendLineHeight,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.xxs),
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: AppExerciseHistoryTokens.legendDot,
    height: AppExerciseHistoryTokens.legendDot,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: color,
        width: AppExerciseHistoryTokens.profileDotStroke,
      ),
    ),
  );
}
