import 'package:aedify/features/programmes/domain/programme_calendar_view_data.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Select day" (design `ShSelectDay`): one programme week, Monday to
/// Sunday. Pick a training day; Edit returns its day index (0 = Monday).
class SelectDaySheet extends StatefulWidget {
  const SelectDaySheet({super.key, required this.week});

  final WeekViewData week;

  static Future<int?> show(BuildContext context, WeekViewData week) =>
      AppSheetPanel.show<int>(context, SelectDaySheet(week: week));

  /// Today when it trains this week, else the first training day.
  static int? initialDay(WeekViewData week) {
    final training = week.days.where((d) => !d.isRestDay);
    return (training.where((d) => d.isToday).firstOrNull ??
            training.firstOrNull)
        ?.scheduledDayIndex;
  }

  @override
  State<SelectDaySheet> createState() => _SelectDaySheetState();
}

class _SelectDaySheetState extends State<SelectDaySheet> {
  late int? _day = SelectDaySheet.initialDay(widget.week);

  DayViewData? _dayAt(int index) =>
      widget.week.days.where((d) => d.scheduledDayIndex == index).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final selected = _day;
    return AppSheetPanel(
      title: AppStrings.selectDay,
      subtitle: ProgrammeCalendarStrings.weekTitle(
        widget.week.weekNumber,
        widget.week.blockName,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < TrainingDay.values.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSelectDayTokens.rowGap),
              _DayRow(
                key: ValueKey('select_day_$i'),
                day: TrainingDay.values[i],
                data: _dayAt(i),
                selected: i == selected,
                onTap: () => setState(() => _day = i),
              ),
            ],
          ],
        ),
        FilledButton(
          key: const ValueKey('select_day_edit'),
          style: AppPillButtons.primary(context).copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
            ),
          ),
          onPressed: selected == null ? null : () => context.pop<int>(selected),
          child: Text(
            ProgrammeCalendarStrings.editDay(
              TrainingDay.values[selected ?? 0].fullDisplayLabel,
            ),
          ),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    super.key,
    required this.day,
    required this.data,
    required this.selected,
    required this.onTap,
  });

  final TrainingDay day;
  final DayViewData? data;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final rest = data == null || data!.isRestDay;
    final title = rest ? ProgrammeCalendarStrings.rest : data!.title;
    final ink = selected ? cs.onPrimary : cs.onSurface;
    final muted = selected ? cs.onPrimary : cs.onSurfaceVariant;
    return Semantics(
      button: !rest,
      selected: selected,
      label: '${day.fullDisplayLabel}, $title',
      excludeSemantics: true,
      child: Material(
        color: selected ? cs.primary : cs.surface,
        borderRadius: BorderRadius.circular(AppSelectDayTokens.rowRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: rest ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSelectDayTokens.rowHorizontal,
                vertical: AppSpacing.controlGap,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSelectDayTokens.dayColumn,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        day.displayLabel,
                        maxLines: 1,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.label,
                          color: muted,
                        ),
                      ),
                    ),
                  ),
                  AppWhiteSpace.wControlGap,
                  Expanded(
                    child: Text(
                      title,
                      style: AppTextStyles.labelMd.copyWith(
                        fontSize: AppFontSizes.body,
                        color: rest ? muted : ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
