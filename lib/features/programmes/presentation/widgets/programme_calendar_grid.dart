import 'package:aedify/features/programmes/domain/programme_calendar_view_data.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_strings.dart';
import 'package:aedify/shared/domain/program_workout_status.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';

/// How one calendar cell is drawn.
enum CalendarCellState {
  rest,
  done,
  today,
  missed,
  deload,
  planned;

  /// Completed beats today; skipped workouts show as missed; deload weeks
  /// colour their remaining planned days.
  static CalendarCellState of(WeekViewData week, DayViewData day) {
    if (day.isRestDay) return rest;
    if (day.isCompleted) return done;
    if (day.isToday) return today;
    if (day.status == ProgramWorkoutStatus.skipped) return missed;
    if (week.isDeload) return deload;
    return planned;
  }

  String get label => switch (this) {
    rest => ProgrammeCalendarStrings.rest,
    done => ProgrammeCalendarStrings.done,
    today => ProgrammeCalendarStrings.today,
    missed => ProgrammeCalendarStrings.missed,
    deload => ProgrammeCalendarStrings.deload,
    planned => ProgrammeCalendarStrings.planned,
  };
}

/// Week × weekday grid with a legend. Training cells open their workout.
class ProgrammeCalendarGrid extends StatelessWidget {
  const ProgrammeCalendarGrid({
    super.key,
    required this.data,
    required this.onOpenDay,
    this.onOpenWeek,
  });

  final ProgrammeCalendarViewData data;
  final ValueChanged<DayViewData> onOpenDay;

  /// Tapping a week's label; null leaves labels inert.
  final ValueChanged<WeekViewData>? onOpenWeek;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final headerStyle = AppTextStyles.labelSm.copyWith(
      fontSize: AppFontSizes.xs,
      fontWeight: FontWeight.w600,
      color: cs.onSurfaceVariant,
    );
    return Container(
      key: const ValueKey('programme_calendar_grid'),
      padding: const EdgeInsets.all(AppProgrammeCalendarTokens.gridPadding),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border.all(color: semantic.line),
        borderRadius: BorderRadius.circular(
          AppProgrammeCalendarTokens.gridRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: _GridRow(
              label: const SizedBox.shrink(),
              cells: [
                for (final initial in ProgrammeCalendarStrings.dayInitials)
                  Text(
                    initial,
                    textAlign: TextAlign.center,
                    style: headerStyle,
                  ),
              ],
            ),
          ),
          for (final week in data.weeks) ...[
            const SizedBox(height: AppProgrammeCalendarTokens.gridRowGap),
            _GridRow(
              key: ValueKey('programme_calendar_week_${week.weekNumber}'),
              onLabelTap:
                  onOpenWeek == null || week.days.every((d) => d.isRestDay)
                  ? null
                  : () => onOpenWeek!(week),
              labelSemantics: ProgrammeCalendarStrings.editWeek(
                week.weekNumber,
              ),
              label: ExcludeSemantics(
                child: Text(
                  ProgrammeCalendarStrings.weekShort(week.weekNumber),
                  maxLines: 1,
                  style: headerStyle.copyWith(
                    color: week.weekNumber == data.todayWeekNumber
                        ? semantic.blueText
                        : cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              cells: [
                for (var i = 0; i < 7; i++)
                  _cell(week, week.days.where((d) => d.scheduledDayIndex == i)),
              ],
            ),
          ],
          const SizedBox(height: AppProgrammeCalendarTokens.gridPadding),
          const _Legend(),
        ],
      ),
    );
  }

  Widget _cell(WeekViewData week, Iterable<DayViewData> days) {
    final day = days.firstOrNull;
    if (day == null) return const _Cell(state: CalendarCellState.rest);
    final state = CalendarCellState.of(week, day);
    final content = day.isRestDay
        ? state.label
        : ProgrammeCalendarStrings.cellState(day.title, state.label);
    return Semantics(
      button: !day.isRestDay,
      label: ProgrammeCalendarStrings.cell(
        week.weekNumber,
        day.dayLabel,
        content,
      ),
      excludeSemantics: true,
      child: _Cell(
        key: ValueKey(
          'programme_calendar_cell_${week.weekNumber}_${day.scheduledDayIndex}',
        ),
        state: state,
        onTap: day.workoutId == null ? null : () => onOpenDay(day),
      ),
    );
  }
}

/// Label column plus seven equal day columns.
class _GridRow extends StatelessWidget {
  const _GridRow({
    super.key,
    required this.label,
    required this.cells,
    this.onLabelTap,
    this.labelSemantics,
  });

  final Widget label;
  final List<Widget> cells;
  final VoidCallback? onLabelTap;
  final String? labelSemantics;

  @override
  Widget build(BuildContext context) {
    Widget labelCell = SizedBox(
      width: AppProgrammeCalendarTokens.labelColumn,
      height: onLabelTap == null ? null : AppProgrammeCalendarTokens.cellHeight,
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xs),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: label,
        ),
      ),
    );
    if (onLabelTap != null) {
      labelCell = Semantics(
        button: true,
        label: labelSemantics,
        child: InkWell(
          key: key is ValueKey<String>
              ? ValueKey('${(key! as ValueKey<String>).value}_label')
              : null,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onLabelTap,
          child: labelCell,
        ),
      );
    }
    return _row(labelCell);
  }

  Widget _row(Widget labelCell) => Row(
    children: [
      labelCell,
      for (var i = 0; i < cells.length; i++) ...[
        if (i > 0) const SizedBox(width: AppProgrammeCalendarTokens.cellGap),
        Expanded(child: cells[i]),
      ],
    ],
  );
}

class _Cell extends StatelessWidget {
  const _Cell({super.key, required this.state, this.onTap});

  final CalendarCellState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final radius = BorderRadius.circular(AppProgrammeCalendarTokens.cellRadius);
    if (state == CalendarCellState.rest) {
      return CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: semantic.line,
          strokeWidth: AppSizing.divider,
          dashWidth: AppProgrammeCalendarTokens.dash,
          gapWidth: AppProgrammeCalendarTokens.dash,
          borderRadius: AppProgrammeCalendarTokens.cellRadius,
        ),
        child: const SizedBox(height: AppProgrammeCalendarTokens.cellHeight),
      );
    }
    return Material(
      color: CalendarCellColours.fill(context, state),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: state == CalendarCellState.today
            ? BorderSide(
                color: context.colorScheme.onSurface,
                width: AppProgrammeCalendarTokens.todayBorder,
              )
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const SizedBox(height: AppProgrammeCalendarTokens.cellHeight),
      ),
    );
  }
}

/// Fill colour for each cell state.
abstract final class CalendarCellColours {
  static Color fill(BuildContext context, CalendarCellState state) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    return switch (state) {
      CalendarCellState.rest => cs.surface.withValues(alpha: 0),
      CalendarCellState.done => semantic.blueText,
      CalendarCellState.today => cs.primary,
      CalendarCellState.missed => semantic.emberSoft,
      CalendarCellState.deload => semantic.irisSoft,
      CalendarCellState.planned => semantic.surface2,
    };
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  static const _states = [
    CalendarCellState.done,
    CalendarCellState.today,
    CalendarCellState.planned,
    CalendarCellState.deload,
    CalendarCellState.missed,
  ];

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Wrap(
      spacing: AppProgrammeCalendarTokens.legendGap,
      runSpacing: AppSpacing.xs,
      children: [
        for (final state in _states)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppProgrammeCalendarTokens.legendSwatch,
                height: AppProgrammeCalendarTokens.legendSwatch,
                decoration: BoxDecoration(
                  color: CalendarCellColours.fill(context, state),
                  borderRadius: BorderRadius.circular(
                    AppProgrammeCalendarTokens.legendRadius,
                  ),
                  border: state == CalendarCellState.today
                      ? Border.all(
                          color: cs.onSurface,
                          width: AppProgrammeCalendarTokens.todayBorder,
                        )
                      : null,
                ),
              ),
              AppWhiteSpace.wSnug,
              Text(
                state.label,
                style: AppTextStyles.labelSm.copyWith(
                  fontSize: AppFontSizes.xs,
                  fontWeight: FontWeight.w400,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
