import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_insights_providers.dart';
import 'package:aedify/features/analytics/data/analytics_csv_destination.dart';
import 'package:aedify/features/analytics/domain/analytics_insights.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_measurement_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AnalyticsInsightsPanel extends ConsumerStatefulWidget {
  const AnalyticsInsightsPanel({
    super.key,
    required this.range,
    required this.unit,
    this.beforeExport,
  });
  final AnalyticsRange range;
  final PreferredUnit unit;

  /// Section placed between adherence and the export card (recent workouts).
  final Widget? beforeExport;
  @override
  ConsumerState<AnalyticsInsightsPanel> createState() =>
      _AnalyticsInsightsPanelState();
}

class _AnalyticsInsightsPanelState
    extends ConsumerState<AnalyticsInsightsPanel> {
  BodyMetric _metric = BodyMetric.bodyweightKg;
  bool _exporting = false;
  String? _message;
  Future<void> _export() async {
    final range = widget.range;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text(AnalyticsStrings.exportCsv),
        content: const Text(AnalyticsStrings.exportReview),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text(AppStrings.continueLabel),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _exporting = true;
      _message = null;
    });
    final result = await ref
        .read(AnalyticsInsightsProviders.controller.notifier)
        .export(range, confirmed: true);
    if (!mounted) return;
    setState(() {
      _exporting = false;
      _message = switch (result) {
        AnalyticsExportResult.saved => AnalyticsStrings.exportSaved,
        AnalyticsExportResult.cancelled => AnalyticsStrings.exportCancelled,
        AnalyticsExportResult.unavailable =>
          AppErrorStrings.analyticsExportFailed,
        AnalyticsExportResult.tooLarge =>
          AppErrorStrings.analyticsExportTooLarge,
      };
    });
  }

  void _record() => showDialog<void>(
    context: context,
    builder: (_) => AnalyticsMeasurementDialog(unit: widget.unit),
  );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(AnalyticsInsightsProviders.data(widget.range));
    final insights = data.asData?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnalyticsPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  const AnalyticsSectionTitle(AnalyticsStrings.measurements),
                  _RecordButton(onPressed: _record),
                ],
              ),
              const SizedBox(height: AppStatsTokens.cardGap),
              if (data.hasError)
                AnalyticsMessage(
                  message: AppErrorStrings.analyticsLoadFailed,
                  action: AppStrings.retry,
                  onAction: () =>
                      ref.invalidate(AnalyticsInsightsProviders.data),
                )
              else if (insights == null)
                const AnalyticsLoading()
              else
                _Measurements(
                  insights: insights,
                  unit: widget.unit,
                  metric: _metric,
                  onMetric: (metric) => setState(() => _metric = metric),
                ),
            ],
          ),
        ),
        if (insights != null) ...[
          const SizedBox(height: AppStatsTokens.sectionGap),
          _AdherenceCard(adherence: insights.adherence),
        ],
        if (widget.beforeExport case final section?) ...[
          const SizedBox(height: AppStatsTokens.sectionGap),
          section,
        ],
        const SizedBox(height: AppStatsTokens.sectionGap),
        _ExportCard(
          range: widget.range,
          busy: _exporting,
          onPressed: _exporting ? null : _export,
        ),
        if (_message != null) ...[
          AppWhiteSpace.hSm,
          Semantics(
            liveRegion: true,
            child: Text(_message!, style: AnalyticsStyles.body(context)),
          ),
        ],
      ],
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
    key: const ValueKey('analytics_record_measurement'),
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      foregroundColor: context.colorScheme.onSurface,
      minimumSize: const Size(
        AppSizing.minTouchTarget,
        AppStatsTokens.recordButtonHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.controlGap),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.labelSm.copyWith(fontWeight: FontWeight.w600),
    ),
    child: Text(
      StatsStrings.recordAction,
      semanticsLabel: AnalyticsStrings.recordMeasurement,
    ),
  );
}

class _Measurements extends StatelessWidget {
  const _Measurements({
    required this.insights,
    required this.unit,
    required this.metric,
    required this.onMetric,
  });
  final AnalyticsInsights insights;
  final PreferredUnit unit;
  final BodyMetric metric;
  final ValueChanged<BodyMetric> onMetric;

  @override
  Widget build(BuildContext context) {
    final recorded = [
      for (final candidate in BodyMetric.values)
        if (insights.series(candidate).isNotEmpty) candidate,
    ];
    if (recorded.isEmpty) {
      return Text(
        AnalyticsStrings.noMeasurements,
        style: AnalyticsStyles.small(context),
      );
    }
    final hero = recorded.contains(metric) ? metric : recorded.first;
    final series = insights.series(hero);
    final latest = series.last;
    final first = series.first;
    final value = AnalyticsFormat.measurement(hero, latest.value, unit);
    final change = series.length < 2
        ? null
        : StatsStrings.sinceDate(
            AnalyticsFormat.measurementChange(
              hero,
              latest.value - first.value,
              unit,
            ),
            AnalyticsFormat.month(first.date),
          );
    final cs = context.colorScheme;
    final lastRecorded = insights.measurements
        .map((entry) => entry.measuredAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final others = recorded.where((item) => item != hero).toList();
    final columns = AnalyticsLayout.largeText(context) ? 2 : 4;
    final large = AnalyticsLayout.largeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flex(
          direction: large ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: large
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Flexible(
              flex: large ? 0 : 1,
              child: Semantics(
                container: true,
                label: [
                  AnalyticsStrings.metric(hero),
                  '${value.number} ${value.unit}',
                  ?change,
                ].join(', '),
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnalyticsCaption(AnalyticsStrings.metric(hero)),
                      Text.rich(
                        TextSpan(
                          text: value.number,
                          style: AppTextStyles.headlineSm.copyWith(
                            color: cs.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          children: [
                            TextSpan(
                              text: ' ${value.unit}',
                              style: AppTextStyles.bodySm.copyWith(
                                fontWeight: FontWeight.w500,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (change != null)
                        Text(
                          change,
                          style: AppTextStyles.labelXs.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.semanticColors.blueText,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (series.length > 1) ...[
              if (large) AppWhiteSpace.hSm,
              Flexible(
                flex: large ? 0 : 1,
                child: AnalyticsSparkline(
                  values: [for (final point in series) point.value],
                  color: context.semanticColors.iris,
                  width: AppStatsTokens.measurementSparkWidth,
                  height: AppStatsTokens.measurementSparkHeight,
                  strokeWidth: AppStatsTokens.measurementSparkStroke,
                  endDotRadius: AppStatsTokens.measurementDotRadius,
                ),
              ),
            ],
          ],
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: AppStatsTokens.cardGap),
          LayoutBuilder(
            builder: (context, constraints) {
              final width =
                  (constraints.maxWidth -
                      AppStatsTokens.measurementTileGap * (columns - 1)) /
                  columns;
              return Wrap(
                spacing: AppStatsTokens.measurementTileGap,
                runSpacing: AppStatsTokens.measurementTileGap,
                children: [
                  for (final item in others)
                    SizedBox(
                      width: width,
                      child: _MeasurementTile(
                        metric: item,
                        value: AnalyticsFormat.measurementText(
                          item,
                          insights.series(item).last.value,
                          unit,
                        ),
                        onTap: () => onMetric(item),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: AppStatsTokens.cardGap),
        AnalyticsCaption(
          StatsStrings.lastRecorded(
            AnalyticsFormat.dayMonth(lastRecorded),
            StatsStrings.savedUnits,
          ),
        ),
      ],
    );
  }
}

class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({
    required this.metric,
    required this.value,
    required this.onTap,
  });
  final BodyMetric metric;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    key: ValueKey('analytics_measurement_${metric.name}'),
    color: context.colorScheme.surface,
    borderRadius: BorderRadius.circular(AppStatsTokens.measurementTileRadius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppStatsTokens.measurementTilePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AnalyticsStrings.metric(metric),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelXs.copyWith(
                fontSize: AppFontSizes.tag,
                fontWeight: FontWeight.w400,
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              style: AppTextStyles.labelMd.copyWith(
                fontFamily: AppTextStyles.interTight,
                color: context.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AdherenceCard extends StatelessWidget {
  const _AdherenceCard({required this.adherence});
  final List<ProgrammeAdherence> adherence;
  @override
  Widget build(BuildContext context) => AnalyticsPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AnalyticsSectionTitle(AnalyticsStrings.adherence),
        if (adherence.isEmpty) ...[
          const SizedBox(height: AppStatsTokens.cardGap),
          Text(
            AnalyticsStrings.noProgrammes,
            style: AnalyticsStyles.small(context),
          ),
        ],
        for (final programme in adherence) ...[
          const SizedBox(height: AppStatsTokens.cardGap),
          _ProgrammeAdherence(programme: programme),
        ],
        const SizedBox(height: AppStatsTokens.cardGap),
        AnalyticsCaption(StatsStrings.adherenceHint),
      ],
    ),
  );
}

class _ProgrammeAdherence extends StatelessWidget {
  const _ProgrammeAdherence({required this.programme});
  final ProgrammeAdherence programme;
  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final percent = programme.percent;
    final percentText = percent == null
        ? null
        : AnalyticsFormat.number(percent, digits: 0);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          programme.name,
          style: AppTextStyles.labelMd.copyWith(color: cs.onSurface),
        ),
        AppWhiteSpace.hXs,
        Text(
          percentText == null
              ? AnalyticsStrings.noDueWorkouts
              : AnalyticsStrings.adherenceCount(
                  programme.completed,
                  programme.due,
                  percentText,
                ),
          style: AppTextStyles.bodySm.copyWith(color: cs.onSurface),
        ),
        if (programme.unscheduled > 0) ...[
          AppWhiteSpace.hXs,
          AnalyticsCaption(AnalyticsStrings.unscheduled(programme.unscheduled)),
        ],
      ],
    );
    final outcomes = programme.outcomes.length > AppStatsTokens.maxStripCells
        ? programme.outcomes.sublist(
            programme.outcomes.length - AppStatsTokens.maxStripCells,
          )
        : programme.outcomes;
    final missed = outcomes.where((done) => !done).length;
    final large = AnalyticsLayout.largeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flex(
          direction: large ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: large
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (percent != null) ...[
              SizedBox.square(
                dimension: AppStatsTokens.ringSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: (percent / 100).clamp(0, 1).toDouble(),
                      strokeWidth: AppStatsTokens.ringStroke,
                      strokeCap: StrokeCap.round,
                      backgroundColor: semantic.surface2,
                      color: semantic.blueText,
                      semanticsLabel: AnalyticsStrings.adherence,
                      semanticsValue: '$percentText%',
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppStatsTokens.ringStroke),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ExcludeSemantics(
                          child: Text(
                            '$percentText${AnalyticsStrings.percentUnit}',
                            style: AppTextStyles.titleMd.copyWith(
                              fontFamily: AppTextStyles.interTight,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: AppStatsTokens.ringGap,
                height: AppStatsTokens.ringGap,
              ),
            ],
            Flexible(flex: large ? 0 : 1, child: details),
          ],
        ),
        if (outcomes.isNotEmpty) ...[
          const SizedBox(height: AppStatsTokens.cardGap),
          Semantics(
            label: StatsStrings.adherenceStripSemantics(
              outcomes.length - missed,
              missed,
            ),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (final (index, done) in outcomes.indexed) ...[
                    if (index > 0)
                      const SizedBox(width: AppStatsTokens.stripGap),
                    Expanded(
                      child: Container(
                        height: AppStatsTokens.stripCellHeight,
                        decoration: BoxDecoration(
                          color: done ? semantic.blueText : semantic.ember,
                          borderRadius: BorderRadius.circular(
                            AppStatsTokens.stripCellRadius,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({
    required this.range,
    required this.busy,
    required this.onPressed,
  });
  final AnalyticsRange range;
  final bool busy;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: context.semanticColors.line,
        strokeWidth: AppSizing.divider,
        dashWidth: AppStatsTokens.dashLength,
        gapWidth: AppStatsTokens.dashGap,
        borderRadius: AppStatsTokens.exportRadius,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppStatsTokens.exportRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('analytics_export_csv'),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppStatsTokens.exportHorizontal,
              vertical: AppStatsTokens.exportVertical,
            ),
            child: Row(
              children: [
                Container(
                  width: AppStatsTokens.exportIconTile,
                  height: AppStatsTokens.exportIconTile,
                  decoration: BoxDecoration(
                    color: context.semanticColors.surface2,
                    borderRadius: BorderRadius.circular(
                      AppStatsTokens.exportIconRadius,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    OutlinedSvgAssets.arrowDownTray,
                    width: AppSizing.iconSm,
                    height: AppSizing.iconSm,
                    colorFilter: ColorFilter.mode(
                      cs.onSurface,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.roomy),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        busy
                            ? AppStrings.progressPhotoWorking
                            : AnalyticsStrings.exportCsv,
                        style: AppTextStyles.labelMd.copyWith(
                          color: cs.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      AnalyticsCaption(
                        StatsStrings.exportCaption(
                          StatsStrings.rangeTitle(range),
                        ),
                      ),
                    ],
                  ),
                ),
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
      ),
    );
  }
}
