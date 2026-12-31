import 'package:aedify/features/programmes/application/plan_overview.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/features/programmes/presentation/plan_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/plan_widgets.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_source_label.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Active programme card: badge, name, completion ring and week strip.
class PlanActiveProgrammeCard extends StatelessWidget {
  const PlanActiveProgrammeCard({
    super.key,
    required this.programme,
    required this.overview,
    required this.onTap,
    required this.menu,
    this.finished = false,
  });

  final ProgrammeListItem programme;

  /// Null while the schedule is loading or unavailable.
  final PlanOverview? overview;
  final VoidCallback onTap;
  final Widget menu;

  /// Its last workout is done, so it shows as completed.
  final bool finished;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final meta = PlanStrings.joined([
      WorkoutSourceLabel.of(programme.source),
      if (programme.daysPerWeek case final days?) PlanStrings.daysAWeek(days),
      if (programme.weeksTotal case final weeks?) PlanStrings.weeksLong(weeks),
    ]);
    final overview = this.overview;
    final stacked = PlanLayout.largeText(context);
    return PlanSurface(
      key: const ValueKey('plan_active_programme'),
      radius: AppPlanTokens.cardRadius,
      padding: const EdgeInsets.all(AppPlanTokens.cardPadding),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _ActiveBadge(
                          completed:
                              finished ||
                              programme.status == ProgramStatus.completed,
                        ),
                        const Spacer(),
                        menu,
                      ],
                    ),
                    Text(
                      programme.name,
                      style: AppTextStyles.headlineMd.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      AppWhiteSpace.hXs,
                      Text(
                        meta,
                        style: AppTextStyles.bodySm.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (overview != null && !stacked) ...[
                AppWhiteSpace.wControlGap,
                _CompletionRing(value: overview.completion),
              ],
            ],
          ),
          if (overview != null && stacked) ...[
            AppWhiteSpace.hMd,
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _CompletionRing(value: overview.completion),
            ),
          ],
          if (overview != null && overview.weeks.isNotEmpty) ...[
            AppWhiteSpace.hMd,
            _WeekStrip(weeks: overview.weeks),
          ],
        ],
      ),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(AppPlanTokens.badgeRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppPlanTokens.badgeHorizontal,
          vertical: AppPlanTokens.badgeVertical,
        ),
        child: Text(
          completed ? AppStrings.completed : AppStrings.programmeActive,
          style: AppTextStyles.labelXs.copyWith(
            color: cs.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CompletionRing extends StatelessWidget {
  const _CompletionRing({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final percent = (value.clamp(0, 1) * 100).round();
    return Semantics(
      key: const ValueKey('plan_completion_ring'),
      label: PlanStrings.completionSemantics(percent),
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: AppPlanTokens.ringSize,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppPlanTokens.ringStroke / 2),
                child: CircularProgressIndicator(
                  value: value.clamp(0, 1).toDouble(),
                  strokeWidth: AppPlanTokens.ringStroke,
                  strokeCap: StrokeCap.round,
                  color: context.semanticColors.blueText,
                  backgroundColor: context.semanticColors.surface2,
                ),
              ),
              Center(
                child: FittedBox(
                  child: Text(
                    PlanStrings.percent(percent),
                    style: AppTextStyles.labelSm.copyWith(
                      color: cs.onSurface,
                      fontFamily: AppTextStyles.interTight,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.weeks});

  final List<PlanWeekChip> weeks;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('plan_week_strip'),
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (index, week) in weeks.indexed) ...[
          if (index > 0) const SizedBox(width: AppPlanTokens.weekChipGap),
          _WeekChip(week: week),
        ],
      ],
    ),
  );
}

class _WeekChip extends StatelessWidget {
  const _WeekChip({required this.week});

  final PlanWeekChip week;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final (
      Color background,
      Color foreground,
      Color? border,
    ) = switch (week.state) {
      PlanWeekState.current => (cs.onSurface, cs.surface, null),
      _ when week.isDeload => (semantic.irisSoft, semantic.iris, null),
      PlanWeekState.done => (semantic.surface2, cs.onSurface, null),
      PlanWeekState.upcoming => (
        Colors.transparent,
        cs.onSurfaceVariant,
        semantic.line,
      ),
    };
    return Container(
      key: ValueKey('plan_week_${week.weekNumber}'),
      constraints: const BoxConstraints(
        minWidth: AppPlanTokens.weekChipMinWidth,
        minHeight: AppPlanTokens.weekChipHeight,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppPlanTokens.weekChipHorizontal,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Text(
        PlanStrings.weekChip(week.weekNumber, isDeload: week.isDeload),
        style: AppTextStyles.labelSm.copyWith(
          color: foreground,
          fontFamily: AppTextStyles.interTight,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// "Week N" heading with its date range, then one row per day.
class PlanWeekDays extends StatelessWidget {
  const PlanWeekDays({super.key, required this.overview, required this.onOpen});

  final PlanOverview overview;
  final ValueChanged<String> onOpen;

  static String _range(DateTime start, DateTime end) {
    final sameMonth = start.year == end.year && start.month == end.month;
    final startLabel = sameMonth
        ? DateFormat.d().format(start)
        : DateFormat('d MMM').format(start);
    return PlanStrings.weekRange(startLabel, DateFormat('d MMM').format(end));
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final start = overview.weekStart;
    final end = overview.weekEnd;
    return Column(
      key: const ValueKey('plan_week_days'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                PlanStrings.week(overview.currentWeek ?? 1),
                style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
              ),
            ),
            if (start != null && end != null)
              Text(
                _range(start, end),
                style: AppTextStyles.labelSm.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        for (final (index, day) in overview.visibleDays.indexed) ...[
          const SizedBox(height: AppPlanTokens.listGap),
          _DayRow(
            key: ValueKey('plan_day_$index'),
            day: day,
            onTap: day.workoutId == null ? null : () => onOpen(day.workoutId!),
          ),
        ],
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({super.key, required this.day, this.onTap});

  final PlanDay day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final rest = day.isRest;
    final today = day.status == PlanDayStatus.today;
    final title = rest ? PlanStrings.restDay : day.title;
    final meta = rest
        ? PlanStrings.recovery
        : PlanStrings.exerciseMeta(day.exerciseCount, day.durationMinutes);
    final dayName = DateFormat.E().format(day.date).toUpperCase();
    final dayNumber = DateFormat.d().format(day.date);
    final titleText = Text(
      title,
      style: AppTextStyles.labelMd.copyWith(
        color: rest ? cs.onSurfaceVariant : cs.onSurface,
      ),
    );
    final metaText = Text(
      meta,
      style: AppTextStyles.labelSm.copyWith(
        color: cs.onSurfaceVariant,
        fontWeight: FontWeight.w400,
      ),
    );
    final content = PlanLayout.largeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    PlanStrings.joined([dayName, dayNumber]),
                    style: AppTextStyles.labelMd.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  _StatusTag(status: day.status),
                ],
              ),
              AppWhiteSpace.hXs,
              titleText,
              AppWhiteSpace.hXxs,
              metaText,
            ],
          )
        : Row(
            children: [
              SizedBox(
                width: AppPlanTokens.dayDateWidth,
                child: Column(
                  children: [
                    Text(
                      dayName,
                      style: AppTextStyles.labelXs.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      dayNumber,
                      style: AppTextStyles.titleLg.copyWith(
                        color: cs.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppPlanTokens.dayGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleText, AppWhiteSpace.hXxs, metaText],
                ),
              ),
              AppWhiteSpace.wSm,
              _StatusTag(status: day.status),
            ],
          );
    if (rest) {
      return CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: semantic.line,
          strokeWidth: AppSizing.divider,
          dashWidth: AppSizing.homeDashLength,
          gapWidth: AppSizing.homeDashGap,
          borderRadius: AppPlanTokens.dayRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppPlanTokens.dayPadding),
          child: content,
        ),
      );
    }
    return PlanSurface(
      radius: AppPlanTokens.dayRadius,
      padding: const EdgeInsets.all(AppPlanTokens.dayPadding),
      borderColor: today ? semantic.blueText : null,
      borderWidth: today ? AppPlanTokens.todayBorderWidth : AppSizing.divider,
      onTap: onTap,
      child: content,
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.status});

  final PlanDayStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final (String label, Color background, Color foreground) = switch (status) {
      PlanDayStatus.done => (
        PlanStrings.done,
        semantic.surface2,
        semantic.blueText,
      ),
      PlanDayStatus.today => (AppStrings.today, cs.primary, cs.onPrimary),
      PlanDayStatus.planned => (
        AppStrings.planned,
        semantic.surface2,
        cs.onSurfaceVariant,
      ),
      PlanDayStatus.skipped => (
        AppStrings.skipped,
        semantic.surface2,
        cs.onSurfaceVariant,
      ),
      PlanDayStatus.rest => (
        PlanStrings.rest,
        Colors.transparent,
        cs.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppPlanTokens.statusHorizontal,
          vertical: AppPlanTokens.statusVertical,
        ),
        child: Text(
          label,
          style: AppTextStyles.labelXs.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
