import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/analytics/domain/stats_tab.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// "Stats" title, intro line and the Overview / History switch.
class StatsHeader extends StatelessWidget {
  const StatsHeader({super.key, required this.tab, required this.onTab});
  final StatsTab tab;
  final ValueChanged<StatsTab> onTab;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            AppStrings.navStats,
            style: AppTextStyles.pageTitle.copyWith(color: cs.onSurface),
          ),
        ),
        AppWhiteSpace.hXxs,
        Text(
          AnalyticsStrings.introduction,
          style: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
    final tabs = _StatsTabs(tab: tab, onTab: onTab);
    if (AnalyticsLayout.largeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [title, AppWhiteSpace.hMd, tabs],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        AppWhiteSpace.wMd,
        tabs,
      ],
    );
  }
}

class _StatsTabs extends StatelessWidget {
  const _StatsTabs({required this.tab, required this.onTab});
  final StatsTab tab;
  final ValueChanged<StatsTab> onTab;

  @override
  Widget build(BuildContext context) {
    final stacked = AnalyticsLayout.largeText(context);
    final tabs = [
      _StatsTab(
        key: const ValueKey('stats_overview_tab'),
        label: StatsStrings.overview,
        selected: tab == StatsTab.overview,
        onTap: () => onTab(StatsTab.overview),
      ),
      _StatsTab(
        key: const ValueKey('stats_history_tab'),
        label: AppStrings.historyTab,
        selected: tab == StatsTab.history,
        onTap: () => onTab(StatsTab.history),
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(
          stacked ? AppStatsTokens.rangeRadius : AppRadius.full,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppStatsTokens.segmentPadding),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: tabs,
              )
            : Row(mainAxisSize: MainAxisSize.min, children: tabs),
      ),
    );
  }
}

class _StatsTab extends StatelessWidget {
  const _StatsTab({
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
      selected: selected,
      button: true,
      child: Material(
        color: selected ? cs.surfaceContainerLowest : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppStatsTokens.segmentHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppStatsTokens.segmentHorizontal,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: AppTextStyles.labelMd.copyWith(
                    fontSize: AppFontSizes.sm,
                    color: selected ? cs.onSurface : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sessions / Working sets / Volume for the selected range.
class StatsKpiRow extends StatelessWidget {
  const StatsKpiRow({
    super.key,
    required this.data,
    required this.unit,
    required this.range,
  });
  final AnalyticsViewData data;
  final PreferredUnit unit;
  final AnalyticsRange range;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _KpiTile(
        key: const ValueKey('stats_kpi_sessions'),
        label: AnalyticsStrings.sessions,
        value: '${data.sessions}',
      ),
      _KpiTile(
        key: const ValueKey('stats_kpi_sets'),
        label: AnalyticsStrings.workingSets,
        value: '${data.workingSets}',
      ),
      _KpiTile(
        key: const ValueKey('stats_kpi_volume'),
        label: StatsStrings.volume,
        value: AnalyticsFormat.volumeTotal(data.volumeKgReps, unit),
      ),
    ];
    final large = AnalyticsLayout.largeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large)
          for (final (index, tile) in tiles.indexed) ...[
            if (index > 0) const SizedBox(height: AppStatsTokens.kpiGap),
            tile,
          ]
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, tile) in tiles.indexed) ...[
                  if (index > 0) const SizedBox(width: AppStatsTokens.kpiGap),
                  Expanded(child: tile),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppStatsTokens.kpiGap),
        AnalyticsCaption(StatsStrings.rangeCaption(range)),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AnalyticsPanel(
    radius: AppStatsTokens.kpiRadius,
    padding: const EdgeInsets.all(AppStatsTokens.kpiPadding),
    child: Semantics(
      container: true,
      label: '$label, $value',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelXs.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            AppWhiteSpace.hXs,
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTextStyles.headlineMd.copyWith(
                  color: context.colorScheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Weekly volume: this/previous week tiles, bar chart and week-on-week change.
/// Warm-ups are left out unless the switch adds them.
class StatsWeeklyVolumeCard extends ConsumerStatefulWidget {
  const StatsWeeklyVolumeCard({
    super.key,
    required this.data,
    required this.unit,
    required this.range,
  });
  final AnalyticsViewData data;
  final PreferredUnit unit;
  final AnalyticsRange range;

  @override
  ConsumerState<StatsWeeklyVolumeCard> createState() =>
      _StatsWeeklyVolumeCardState();
}

class _StatsWeeklyVolumeCardState extends ConsumerState<StatsWeeklyVolumeCard> {
  bool _warmups = false;

  PreferredUnit get unit => widget.unit;

  String _value(double? kgReps) => kgReps == null || !kgReps.isFinite
      ? AppStrings.onboardingReviewEmptyValue
      : AnalyticsFormat.number(unit.toDisplayWeight(kgReps), digits: 0);

  @override
  Widget build(BuildContext context) {
    final total = _warmups
        ? ref
              .watch(AnalyticsViewProviders.totalWorkProvider(widget.range))
              .asData
              ?.value
        : null;
    final data = total ?? widget.data;
    final warmups = total != null;
    final change = data.weekChangePercent;
    final weeks = data.weeklyVolume.length > AppStatsTokens.maxBars
        ? data.weeklyVolume.sublist(
            data.weeklyVolume.length - AppStatsTokens.maxBars,
          )
        : data.weeklyVolume;
    final deloads = weeks
        .where((week) => data.deloadWeeks.contains(week.date))
        .length;
    return AnalyticsPanel(
      key: const ValueKey('stats_weekly_volume'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnalyticsSectionTitle(
            AnalyticsStrings.weeklyVolume,
            trailing: AnalyticsCaption(
              unit == PreferredUnit.metric
                  ? StatsStrings.volumeUnitHint
                  : StatsStrings.volumeUnitHintImperial,
            ),
          ),
          const SizedBox(height: AppStatsTokens.cardGap),
          if (AnalyticsLayout.largeText(context)) ...[
            _StatTile(
              label: AnalyticsStrings.thisWeek,
              value: _value(data.currentWeekVolume),
            ),
            const SizedBox(height: AppStatsTokens.kpiGap),
            _StatTile(
              label: AnalyticsStrings.previousWeek,
              value: _value(data.previousWeekVolume),
            ),
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatTile(
                      label: AnalyticsStrings.thisWeek,
                      value: _value(data.currentWeekVolume),
                    ),
                  ),
                  const SizedBox(width: AppStatsTokens.kpiGap),
                  Expanded(
                    child: _StatTile(
                      label: AnalyticsStrings.previousWeek,
                      value: _value(data.previousWeekVolume),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppStatsTokens.cardGap),
          if (weeks.isEmpty)
            Text(
              AnalyticsStrings.noWeightedVolume,
              style: AnalyticsStyles.small(context),
            )
          else ...[
            Semantics(
              label: [
                StatsStrings.volumeChartSemantics(
                  weeks.length,
                  _value(data.currentWeekVolume),
                ),
                if (deloads > 0) StatsStrings.deloadWeeks(deloads),
              ].join(' '),
              child: ExcludeSemantics(
                child: _VolumeBars(weeks: weeks, deloads: data.deloadWeeks),
              ),
            ),
            AppWhiteSpace.hSm,
            _BarLabels(weeks: weeks),
            if (deloads > 0) ...[
              AppWhiteSpace.hSm,
              const ExcludeSemantics(child: _DeloadLegend()),
            ],
          ],
          MergeSemantics(
            child: Row(
              children: [
                const Expanded(
                  child: AnalyticsCaption(StatsStrings.includeWarmups),
                ),
                Switch(
                  key: const ValueKey('stats_include_warmups'),
                  value: _warmups,
                  onChanged: (value) => setState(() => _warmups = value),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: context.semanticColors.line),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.compact),
              child: change == null
                  ? AnalyticsCaption(AnalyticsStrings.noPreviousVolume)
                  : Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.semanticColors.surface2,
                            borderRadius: BorderRadius.circular(
                              AppStatsTokens.pillRadius,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppStatsTokens.pillHorizontal,
                              vertical: AppStatsTokens.pillVertical,
                            ),
                            child: Text(
                              AnalyticsStrings.signedChange(
                                '${change >= 0 ? '+' : '−'}${AnalyticsFormat.number(change.abs(), digits: 0)}',
                              ),
                              style: AppTextStyles.labelSm.copyWith(
                                fontFamily: AppTextStyles.interTight,
                                fontWeight: FontWeight.w600,
                                color: change >= 0
                                    ? context.semanticColors.blueText
                                    : context.semanticColors.ember,
                              ),
                            ),
                          ),
                        ),
                        AnalyticsCaption(
                          StatsStrings.volumeComparison(
                            AnalyticsStrings.volumeComparison,
                            warmups: warmups,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppStatsTokens.statTileRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppStatsTokens.statTileHorizontal,
        vertical: AppStatsTokens.statTileVertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsCaption(label),
          AppWhiteSpace.hXxs,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.titleLg.copyWith(
                color: context.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DeloadLegend extends StatelessWidget {
  const _DeloadLegend();

  @override
  Widget build(BuildContext context) => Row(
    key: const ValueKey('stats_deload_legend'),
    children: [
      Container(
        width: AppStatsTokens.legendDotSize,
        height: AppStatsTokens.legendDotSize,
        decoration: BoxDecoration(
          color: context.semanticColors.irisSoft,
          borderRadius: BorderRadius.circular(AppStatsTokens.barBottomRadius),
        ),
      ),
      AppWhiteSpace.wXs,
      const Flexible(child: AnalyticsCaption(StatsStrings.deloadWeek)),
    ],
  );
}

class _VolumeBars extends StatelessWidget {
  const _VolumeBars({required this.weeks, required this.deloads});
  final List<AnalyticsChartPoint> weeks;

  /// Week starts with deload sets; tinted so lower volume reads as planned.
  final Set<DateTime> deloads;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final highest = weeks.fold<double>(
      0,
      (max, week) => week.value > max ? week.value : max,
    );
    return SizedBox(
      height: AppStatsTokens.barChartHeight,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (index, week) in weeks.indexed) ...[
                if (index > 0) const SizedBox(width: AppStatsTokens.barGap),
                Expanded(
                  child: Container(
                    height: highest <= 0 || week.value <= 0
                        ? AppStatsTokens.barMinHeight
                        : (constraints.maxHeight * week.value / highest).clamp(
                            AppStatsTokens.barMinHeight,
                            constraints.maxHeight,
                          ),
                    decoration: BoxDecoration(
                      color: week.value <= 0
                          ? semantic.surface2
                          : index == weeks.length - 1
                          ? context.colorScheme.primary
                          : deloads.contains(week.date)
                          ? semantic.irisSoft
                          : semantic.blueText,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppStatsTokens.barTopRadius),
                        bottom: Radius.circular(AppStatsTokens.barBottomRadius),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BarLabels extends StatelessWidget {
  const _BarLabels({required this.weeks});
  final List<AnalyticsChartPoint> weeks;

  @override
  Widget build(BuildContext context) {
    final last = weeks.length - 1;
    final indexes = last < 3 || AnalyticsLayout.largeText(context)
        ? {0, last}
        : {0, (last / 3).round(), (last * 2 / 3).round(), last};
    final style = AppTextStyles.labelXs.copyWith(
      fontSize: AppFontSizes.tag,
      fontWeight: FontWeight.w400,
      color: context.colorScheme.onSurfaceVariant,
    );
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: indexes.length == 1
            ? MainAxisAlignment.end
            : MainAxisAlignment.spaceBetween,
        children: [
          for (final index in indexes)
            Flexible(
              child: Text(
                index == last
                    ? StatsStrings.thisWeekBar
                    : AnalyticsFormat.dayMonth(weeks[index].date),
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
        ],
      ),
    );
  }
}

/// Recent records: a swipeable strip, or every record when expanded.
class StatsRecordsStrip extends StatefulWidget {
  const StatsRecordsStrip({
    super.key,
    required this.records,
    required this.names,
    required this.unit,
    required this.now,
    required this.onExercise,
    this.recordSets = const {},
  });
  final List<PersonalRecord> records;
  final Map<String, ({double weightKg, int reps})> recordSets;
  final Map<int, String> names;
  final PreferredUnit unit;
  final DateTime now;
  final ValueChanged<int> onExercise;

  @override
  State<StatsRecordsStrip> createState() => _StatsRecordsStripState();
}

class _StatsRecordsStripState extends State<StatsRecordsStrip> {
  static const _stripCount = 10;
  bool _expanded = false;

  Widget _card(int index, PersonalRecord record) => _RecordCard(
    key: ValueKey('stats_record_$index'),
    record: record,
    set: widget.recordSets[record.setLogId],
    name:
        widget.names[record.exerciseId] ??
        WorkoutHistoryStrings.exerciseReference(record.exerciseId),
    unit: widget.unit,
    now: widget.now,
    onTap: () => widget.onExercise(record.exerciseId),
  );

  @override
  Widget build(BuildContext context) {
    final records = widget.records;
    final canExpand = records.length > 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnalyticsSectionTitle(
          AnalyticsStrings.recentRecords,
          trailing: canExpand
              ? AnalyticsLink(
                  label: _expanded
                      ? AnalyticsStrings.showFewerRecords
                      : AnalyticsStrings.showAllRecords,
                  onPressed: () => setState(() => _expanded = !_expanded),
                )
              : null,
        ),
        AppWhiteSpace.hSm,
        if (records.isEmpty)
          AnalyticsCaption(AnalyticsStrings.noRecordImprovements)
        else if (_expanded)
          Wrap(
            spacing: AppStatsTokens.rowGap,
            runSpacing: AppStatsTokens.rowGap,
            children: [
              for (final (index, record) in records.indexed)
                _card(index, record),
            ],
          )
        else
          SingleChildScrollView(
            key: const ValueKey('stats_records_strip'),
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, record)
                      in records.take(_stripCount).indexed) ...[
                    if (index > 0) const SizedBox(width: AppStatsTokens.rowGap),
                    _card(index, record),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    super.key,
    required this.record,
    required this.name,
    required this.unit,
    required this.now,
    required this.onTap,
    this.set,
  });
  final PersonalRecord record;
  final ({double weightKg, int reps})? set;
  final String name;
  final PreferredUnit unit;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return SizedBox(
      width: AppStatsTokens.recordCardWidth,
      child: AnalyticsPanel(
        radius: AppStatsTokens.rowRadius,
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppStatsTokens.recordCardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnalyticsTag(StatsStrings.recordKind(record.type), ember: true),
                const SizedBox(height: AppStatsTokens.recordCardGap),
                Text(
                  AnalyticsFormat.recordCardValue(record, unit, set: set),
                  style: AppTextStyles.titleLg.copyWith(
                    color: cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppStatsTokens.recordCardGap),
                Text(
                  name,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: AppStatsTokens.recordCardGap),
                AnalyticsCaption(
                  AnalyticsFormat.relativeDay(record.achievedAt, now),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your exercises": grouped rows with an e1RM sparkline and change.
class StatsExerciseList extends StatelessWidget {
  const StatsExerciseList({
    super.key,
    required this.exercises,
    required this.unit,
    required this.onExercise,
  });
  final List<AnalyticsExerciseSummary> exercises;
  final PreferredUnit unit;
  final ValueChanged<int> onExercise;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AnalyticsSectionTitle(
        AnalyticsStrings.exerciseTrends,
        trailing: AnalyticsCaption(AnalyticsStrings.estimatedStrength),
      ),
      AppWhiteSpace.hSm,
      AnalyticsPanel(
        radius: AppStatsTokens.listRadius,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, exercise) in exercises.indexed) ...[
              if (index > 0)
                Divider(
                  height: AppSizing.divider,
                  thickness: AppSizing.divider,
                  color: context.semanticColors.line,
                ),
              _ExerciseRow(
                exercise: exercise,
                unit: unit,
                onTap: () => onExercise(exercise.id),
              ),
            ],
          ],
        ),
      ),
      AppWhiteSpace.hSm,
      AnalyticsCaption(AnalyticsStrings.estimatedStrengthHint),
    ],
  );
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.exercise,
    required this.unit,
    required this.onTap,
  });
  final AnalyticsExerciseSummary exercise;
  final PreferredUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final change = exercise.strengthChange;
    final latest = exercise.strength.isEmpty
        ? null
        : exercise.strength.last.value;
    final color = switch (change.direction) {
      AnalyticsStrengthDirection.rising => semantic.blueText,
      AnalyticsStrengthDirection.flat ||
      AnalyticsStrengthDirection.falling => semantic.ember,
      AnalyticsStrengthDirection.single => cs.onSurfaceVariant,
    };
    final changeText = switch (change.direction) {
      AnalyticsStrengthDirection.single => null,
      AnalyticsStrengthDirection.flat => StatsStrings.flatFor(change.flatWeeks),
      _ => AnalyticsFormat.weightChange(change.deltaKg!, unit),
    };
    final large = AnalyticsLayout.largeText(context);
    final names = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exercise.name,
          style: AppTextStyles.labelMd.copyWith(color: cs.onSurface),
        ),
        AppWhiteSpace.hXxs,
        AnalyticsCaption(
          AnalyticsStrings.sessionsAndSets(exercise.sessions, exercise.sets),
        ),
      ],
    );
    final values = latest == null
        ? null
        : Column(
            crossAxisAlignment: large
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            children: [
              Text(
                AnalyticsFormat.weight(latest, unit),
                style: AppTextStyles.labelMd.copyWith(
                  fontFamily: AppTextStyles.interTight,
                  color: cs.onSurface,
                ),
              ),
              if (changeText != null) ...[
                AppWhiteSpace.hXxs,
                Text(
                  changeText,
                  style: AppTextStyles.labelXs.copyWith(
                    fontFamily: AppTextStyles.interTight,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ],
          );
    return InkWell(
      key: ValueKey('analytics_exercise_${exercise.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppStatsTokens.rowHorizontal,
          vertical: AppStatsTokens.rowVertical,
        ),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  names,
                  if (values != null) ...[AppWhiteSpace.hXs, values],
                ],
              )
            : Row(
                children: [
                  Expanded(child: names),
                  if (exercise.strength.length > 1) ...[
                    AppWhiteSpace.wSm,
                    AnalyticsSparkline(
                      values: [
                        for (final point in exercise.strength) point.value,
                      ],
                      color: color,
                      width: AppStatsTokens.sparkWidth,
                      height: AppStatsTokens.sparkHeight,
                      strokeWidth: AppStatsTokens.sparkStroke,
                    ),
                  ],
                  if (values != null) ...[
                    AppWhiteSpace.wSm,
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AppStatsTokens.valueColumnWidth,
                      ),
                      child: values,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// One row of "Recent workouts": date, name, totals and a PR badge.
class StatsWorkoutRow extends StatelessWidget {
  const StatsWorkoutRow({
    super.key,
    required this.item,
    required this.summary,
    required this.unit,
    required this.onTap,
  });
  final WorkoutHistoryListItem item;
  final AnalyticsSessionSummary? summary;
  final PreferredUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final minutes = item.durationSeconds == null
        ? null
        : (item.durationSeconds! / Duration.secondsPerMinute).round();
    final meta = StatsStrings.workoutMeta([
      if (minutes != null && minutes > 0) StatsStrings.minutes(minutes),
      if (summary case final summary?) ...[
        StatsStrings.sets(summary.workingSets),
        if (summary.volumeKg != null)
          AnalyticsFormat.volumeTotal(summary.volumeKg, unit),
      ],
    ]);
    return AnalyticsPanel(
      radius: AppStatsTokens.rowRadius,
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppStatsTokens.rowHorizontal,
            vertical: AppStatsTokens.rowVertical,
          ),
          child: Row(
            children: [
              SizedBox(
                width: AppStatsTokens.workoutDateWidth,
                child: Column(
                  children: [
                    Text(
                      AnalyticsFormat.weekdayShort(item.completedAt),
                      style: AppTextStyles.labelXs.copyWith(
                        fontSize: AppFontSizes.tag,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      AnalyticsFormat.dayOfMonth(item.completedAt),
                      style: AppTextStyles.titleMd.copyWith(
                        fontFamily: AppTextStyles.interTight,
                        fontSize: AppFontSizes.lg,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              AppWhiteSpace.wMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.labelMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      AppWhiteSpace.hXxs,
                      AnalyticsCaption(meta),
                    ],
                  ],
                ),
              ),
              if (summary?.hasRecord ?? false) ...[
                AppWhiteSpace.wSm,
                const AnalyticsTag(StatsStrings.pr, ember: true),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
