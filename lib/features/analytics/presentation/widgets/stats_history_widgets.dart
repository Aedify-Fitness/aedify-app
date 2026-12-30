import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/analytics/domain/stats_history_month.dart';
import 'package:aedify/features/analytics/presentation/analytics_format.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Stats → History: a month calendar of trained days and that month's
/// completed workouts. Tapping a trained day scrolls to its workout.
class StatsHistoryTab extends ConsumerStatefulWidget {
  const StatsHistoryTab({super.key});

  @override
  ConsumerState<StatsHistoryTab> createState() => _StatsHistoryTabState();
}

class _StatsHistoryTabState extends ConsumerState<StatsHistoryTab> {
  DateTime? _month;
  final _cardKeys = <String, GlobalKey>{};

  void _open(String sessionId) => context.pushNamed(
    AppRoutes.workoutHistoryDetail().name,
    pathParameters: {'sessionId': sessionId},
  );

  void _jumpTo(WorkoutHistoryListItem item) {
    final target = _cardKeys[item.sessionId]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: AppDurations.scrollJump,
      curve: Curves.easeOutCubic,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final workouts = ref.watch(AnalyticsViewProviders.recentWorkoutsProvider);
    final units = ref.watch(AnalyticsViewProviders.unitsProvider);
    final now = ref.watch(PlateauProviders.clockProvider)();
    // Totals and record flags come from every logged set.
    final data = ref
        .watch(
          AnalyticsViewProviders.dataProvider((
            range: AnalyticsRange.allTime,
            exerciseId: null,
          )),
        )
        .asData
        ?.value;
    if (workouts.hasError) {
      return AnalyticsMessage(
        message: AppStrings.workoutHistoryLoadFailed,
        error: true,
        action: AppStrings.retry,
        onAction: () => AnalyticsViewProviders.refresh(ref),
      );
    }
    if (workouts.isLoading || units.isLoading) return const AnalyticsLoading();
    final items = workouts.requireValue;
    final unit = units.asData?.value ?? PreferredUnit.metric;
    if (items.isEmpty) {
      return AnalyticsMessage(
        key: const ValueKey('stats_history_empty'),
        title: AppStrings.noWorkoutHistoryYet,
        message: AppStrings.noWorkoutHistoryYetHint,
        action: AppStrings.logWorkout,
        onAction: () => context.pushNamed(AppRoutes.logWorkout().name),
      );
    }
    final current = StatsHistoryMonth.monthStart(now);
    final earliest = StatsHistoryMonth.earliest(items, now);
    final month = StatsHistoryMonth.of(items, _month ?? current);
    final labels = StatsHistoryRecords.labels(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatsHistoryMonthCard(
          month: month,
          now: now,
          onPrevious: month.month.isAfter(earliest)
              ? () => setState(
                  () => _month = StatsHistoryMonth.shift(month.month, -1),
                )
              : null,
          onNext: month.month.isBefore(current)
              ? () => setState(
                  () => _month = StatsHistoryMonth.shift(month.month, 1),
                )
              : null,
          onDay: (day) {
            final item = month.firstOn(day);
            if (item != null) _jumpTo(item);
          },
        ),
        const SizedBox(
          height: AppStatsTokens.sectionGap + AppStatsHistoryTokens.titleTopGap,
        ),
        const AnalyticsSectionTitle(AppStrings.completedWorkouts),
        AppWhiteSpace.hMd,
        if (month.workouts.isEmpty)
          const AnalyticsCaption(StatsStrings.noWorkoutsThisMonth),
        for (final (index, item) in month.workouts.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.md),
          StatsHistoryWorkoutCard(
            key: _cardKeys.putIfAbsent(item.sessionId, GlobalKey.new),
            item: item,
            summary: data?.sessionSummaries[item.sessionId],
            recordLabel: labels[item.sessionId],
            unit: unit,
            now: now,
            onTap: () => _open(item.sessionId),
          ),
        ],
      ],
    );
  }
}

/// Ember badge text per session: "2 new records" or "Squat · Best set".
abstract final class StatsHistoryRecords {
  static Map<String, String> labels(AnalyticsViewData? data) {
    if (data == null) return const {};
    final bySession = <String, List<PersonalRecord>>{};
    for (final record in data.recentRecords) {
      bySession.putIfAbsent(record.sessionId, () => []).add(record);
    }
    return {
      for (final MapEntry(key: id, value: records) in bySession.entries)
        id: records.length == 1
            ? StatsStrings.exerciseRecord(
                data.exerciseNames[records.single.exerciseId] ?? '',
                StatsStrings.recordKind(records.single.type),
              )
            : StatsStrings.newRecordsBadge(records.length),
    };
  }
}

/// Month name, workout count, ‹ › arrows, weekday initials and day squares.
class StatsHistoryMonthCard extends StatelessWidget {
  const StatsHistoryMonthCard({
    super.key,
    required this.month,
    required this.now,
    required this.onPrevious,
    required this.onNext,
    required this.onDay,
  });

  final StatsHistoryMonth month;
  final DateTime now;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<int> onDay;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sameYear = month.month.year == now.year;
    final title = (sameYear ? DateFormat.MMMM() : DateFormat.yMMMM()).format(
      month.month,
    );
    final cells = <Widget>[
      for (var i = 0; i < month.leadingBlanks; i++) const SizedBox.shrink(),
      for (var day = 1; day <= month.daysInMonth; day++)
        _DayCell(
          key: ValueKey('stats_history_day_$day'),
          date: DateTime(month.month.year, month.month.month, day),
          trained: month.trainedDays.contains(day),
          today: sameYear && month.month.month == now.month && day == now.day,
          onTap: () => onDay(day),
        ),
    ];
    while (cells.length % DateTime.daysPerWeek != 0) {
      cells.add(const SizedBox.shrink());
    }
    return AnalyticsPanel(
      key: const ValueKey('stats_history_month'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        title,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.body,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      StatsStrings.workoutCount(month.workouts.length),
                      key: const ValueKey('stats_history_month_count'),
                      style: AppTextStyles.bodySm.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _MonthArrow(
                key: const ValueKey('stats_history_previous'),
                asset: OutlinedSvgAssets.chevronLeft,
                label: StatsStrings.previousMonth,
                onPressed: onPrevious,
              ),
              _MonthArrow(
                key: const ValueKey('stats_history_next'),
                asset: OutlinedSvgAssets.chevronRight,
                label: StatsStrings.nextMonth,
                onPressed: onNext,
              ),
            ],
          ),
          const SizedBox(height: AppStatsHistoryTokens.monthGap),
          ExcludeSemantics(
            child: _WeekRow(
              children: [
                for (final initial in StatsStrings.weekdayInitials)
                  Center(
                    child: Text(
                      initial,
                      maxLines: 1,
                      style: AppTextStyles.labelXs.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppStatsHistoryTokens.dayGap),
          for (var start = 0; start < cells.length; start += 7) ...[
            if (start > 0) const SizedBox(height: AppStatsHistoryTokens.dayGap),
            _WeekRow(
              children: cells.sublist(start, start + DateTime.daysPerWeek),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(width: AppStatsHistoryTokens.dayGap),
        Expanded(child: children[i]),
      ],
    ],
  );
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({
    super.key,
    required this.asset,
    required this.label,
    required this.onPressed,
  });
  final String asset;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colour = onPressed == null
        ? context.colorScheme.onSurfaceVariant.withValues(
            alpha: AppStatsHistoryTokens.disabledOpacity,
          )
        : context.colorScheme.onSurface;
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(
        width: AppSizing.minTouchTarget,
        height: AppSizing.minTouchTarget,
      ),
      icon: SvgPicture.asset(
        asset,
        width: AppSizing.iconMd,
        height: AppSizing.iconMd,
        colorFilter: ColorFilter.mode(colour, BlendMode.srcIn),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.date,
    required this.trained,
    required this.today,
    required this.onTap,
  });
  final DateTime date;
  final bool trained;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final (background, foreground) = today
        ? (cs.primary, cs.onPrimary)
        : trained
        ? (semantic.blueText, cs.surfaceContainerLowest)
        : (semantic.surface2, cs.onSurfaceVariant);
    return Semantics(
      label: StatsStrings.calendarDaySemantics(
        DateFormat.MMMMd().format(date),
        trained,
        today,
      ),
      button: trained,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(AppStatsHistoryTokens.dayRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: trained ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${date.day}',
                  style: AppTextStyles.labelXs.copyWith(
                    fontFamily: AppTextStyles.interTight,
                    fontSize: AppFontSizes.xs,
                    fontWeight: FontWeight.w600,
                    color: foreground,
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

/// A completed workout: name, day, time · volume · sets, optional record badge.
class StatsHistoryWorkoutCard extends StatelessWidget {
  const StatsHistoryWorkoutCard({
    super.key,
    required this.item,
    required this.summary,
    required this.recordLabel,
    required this.unit,
    required this.now,
    required this.onTap,
  });

  final WorkoutHistoryListItem item;
  final AnalyticsSessionSummary? summary;
  final String? recordLabel;
  final PreferredUnit unit;
  final DateTime now;
  final VoidCallback onTap;

  static String dayLabel(DateTime date, DateTime now) {
    final local = date.toLocal();
    if (DateUtils.isSameDay(local, now)) return StatsStrings.today;
    return '${DateFormat.E().format(local)} ${local.day}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final minutes = item.durationSeconds == null
        ? null
        : (item.durationSeconds! / Duration.secondsPerMinute).round();
    final meta = [
      if (minutes != null && minutes > 0) StatsStrings.minutes(minutes),
      if (summary case final summary?) ...[
        if (summary.volumeKg != null)
          AnalyticsFormat.volumeTotal(summary.volumeKg, unit),
        StatsStrings.sets(summary.workingSets),
      ],
    ];
    final metaStyle = AppTextStyles.bodySm.copyWith(
      fontFamily: AppTextStyles.interTight,
      color: cs.onSurfaceVariant,
    );
    return AnalyticsPanel(
      radius: AppStatsHistoryTokens.workoutRadius,
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('stats_history_workout_${item.sessionId}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppStatsHistoryTokens.workoutPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    item.name,
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.md,
                      color: cs.onSurface,
                    ),
                  ),
                  Text(dayLabel(item.completedAt, now), style: metaStyle),
                ],
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: AppStatsHistoryTokens.workoutGap),
                Wrap(
                  spacing: AppStatsHistoryTokens.metaGap,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    for (final part in meta) Text(part, style: metaStyle),
                  ],
                ),
              ],
              if (recordLabel case final label? when label.isNotEmpty) ...[
                const SizedBox(height: AppStatsHistoryTokens.workoutGap),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AnalyticsTag(label, ember: true),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
