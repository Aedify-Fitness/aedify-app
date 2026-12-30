import 'package:aedify/features/programmes/domain/programme_builder_week_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_workout_slot_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:aedify/shared/widgets/dashed_border_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Step 3 (design `ProgrammeBuilder`): a weeks card with a stepper and week
/// grid, then one row per weekday for the selected week.
class ProgrammeBuilderSchedule extends StatelessWidget {
  const ProgrammeBuilderSchedule({
    super.key,
    required this.weeks,
    required this.weekIndex,
    required this.onWeekChanged,
    required this.onWeekCountChanged,
    required this.onWeekOptions,
    required this.onDayTap,
  });

  final List<ProgrammeBuilderWeekDraft> weeks;
  final int weekIndex;
  final ValueChanged<int> onWeekChanged;
  final ValueChanged<int> onWeekCountChanged;

  /// Opens the options for a week (tapping the selected week again).
  final ValueChanged<int> onWeekOptions;
  final ValueChanged<TrainingDay> onDayTap;

  static const maxWeeks = 52;

  @override
  Widget build(BuildContext context) {
    final slots = weeks.isEmpty
        ? const <ProgrammeBuilderWorkoutSlotDraft>[]
        : weeks[weekIndex].slots ?? const <ProgrammeBuilderWorkoutSlotDraft>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgrammeStepIntro(
          title: ProgrammeBuilderStrings.scheduleTitle,
          subtitle: ProgrammeBuilderStrings.scheduleSubtitle,
        ),
        const SizedBox(height: AppProgrammeV2Tokens.gap),
        _WeeksCard(
          weeks: weeks,
          weekIndex: weekIndex,
          onWeekChanged: onWeekChanged,
          onWeekCountChanged: onWeekCountChanged,
          onWeekOptions: onWeekOptions,
        ),
        const SizedBox(height: AppProgrammeV2Tokens.gap),
        for (final day in TrainingDay.values) ...[
          if (day.index > 0) AppWhiteSpace.hSm,
          _DayRow(
            key: ValueKey('programme_schedule_${weekIndex}_${day.name}'),
            day: day,
            slots: [
              for (final slot in slots)
                if (slot.scheduledDayIndex == day.index) slot,
            ],
            onTap: () => onDayTap(day),
          ),
        ],
      ],
    );
  }
}

class _WeeksCard extends StatelessWidget {
  const _WeeksCard({
    required this.weeks,
    required this.weekIndex,
    required this.onWeekChanged,
    required this.onWeekCountChanged,
    required this.onWeekOptions,
  });

  final List<ProgrammeBuilderWeekDraft> weeks;
  final int weekIndex;
  final ValueChanged<int> onWeekChanged;
  final ValueChanged<int> onWeekCountChanged;
  final ValueChanged<int> onWeekOptions;

  static const _columns = 8;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final count = weeks.length;
    final hasDeload = weeks.any((w) => w.weekType == WeekType.deload);
    final rows = (count / _columns).ceil();
    return ProgrammeCard(
      key: const ValueKey('programme_schedule_weeks'),
      radius: AppProgrammeV2Tokens.openRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ProgrammeBuilderStrings.weeksTitle,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
              ProgrammeRoundButton(
                key: const ValueKey('programme_weeks_minus'),
                plus: false,
                size: AppProgrammeV2Tokens.stepperSmall,
                tooltip: ProgrammeBuilderStrings.fewerWeeks,
                onPressed: count > 1
                    ? () => onWeekCountChanged(count - 1)
                    : null,
              ),
              SizedBox(
                width: AppSizing.minTouchTarget,
                child: Text(
                  '$count',
                  key: const ValueKey('programme_weeks_value'),
                  semanticsLabel: ProgrammeBuilderStrings.weeksLabel(count),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
                ),
              ),
              ProgrammeRoundButton(
                key: const ValueKey('programme_weeks_plus'),
                plus: true,
                size: AppProgrammeV2Tokens.stepperSmall,
                tooltip: ProgrammeBuilderStrings.moreWeeks,
                onPressed: count < ProgrammeBuilderSchedule.maxWeeks
                    ? () => onWeekCountChanged(count + 1)
                    : null,
              ),
            ],
          ),
          if (count > 0) ...[
            AppWhiteSpace.hMd,
            for (var r = 0; r < rows; r++) ...[
              if (r > 0) AppWhiteSpace.hXs,
              Row(
                children: [
                  for (var c = 0; c < _columns; c++) ...[
                    if (c > 0) AppWhiteSpace.wXs,
                    Expanded(
                      child: r * _columns + c < count
                          ? _WeekCell(
                              week: weeks[r * _columns + c],
                              selected: r * _columns + c == weekIndex,
                              onTap: () {
                                final index = r * _columns + c;
                                index == weekIndex
                                    ? onWeekOptions(index)
                                    : onWeekChanged(index);
                              },
                              onLongPress: () =>
                                  onWeekOptions(r * _columns + c),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
            AppWhiteSpace.hMd,
            Row(
              children: [
                if (hasDeload) ...[
                  Container(
                    width: AppProgrammeV2Tokens.blockSwatchWidth,
                    height: AppProgrammeV2Tokens.blockSwatchWidth,
                    decoration: BoxDecoration(
                      color: semantic.irisSoft,
                      border: Border.all(color: semantic.iris),
                      borderRadius: BorderRadius.circular(AppSpacing.xxs),
                    ),
                  ),
                  AppWhiteSpace.wSnug,
                ],
                Expanded(
                  child: Text(
                    hasDeload
                        ? ProgrammeBuilderStrings.deloadLegend
                        : ProgrammeBuilderStrings.weekGridHint,
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekCell extends StatelessWidget {
  const _WeekCell({
    required this.week,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final ProgrammeBuilderWeekDraft week;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final deload = week.weekType == WeekType.deload;
    final (bg, fg) = selected
        ? (cs.onSurface, cs.surface)
        : deload
        ? (semantic.irisSoft, semantic.iris)
        : (semantic.surface2, cs.onSurface);
    return Semantics(
      button: true,
      selected: selected,
      label: ProgrammeBuilderStrings.weekCell(
        week.weekNumber,
        selected: selected,
        deload: deload,
      ),
      onLongPressHint: ProgrammeBuilderStrings.weekOptions,
      excludeSemantics: true,
      child: Material(
        key: ValueKey('programme_week_cell_${week.weekNumber}'),
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.sm),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox(
            height: AppProgrammeV2Tokens.chipHeight,
            child: Center(
              child: Text(
                '${week.weekNumber}',
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    super.key,
    required this.day,
    required this.slots,
    required this.onTap,
  });

  final TrainingDay day;
  final List<ProgrammeBuilderWorkoutSlotDraft> slots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final training = slots.isNotEmpty;
    final names = slots
        .map((slot) => slot.template?.name)
        .whereType<String>()
        .join(', ');
    final label = !training
        ? ProgrammeBuilderStrings.rest
        : names.isEmpty
        ? ProgrammeBuilderStrings.trainingNoWorkout
        : names;
    final radius = BorderRadius.circular(AppSpacing.md);
    final content = InkWell(
      borderRadius: radius,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizing.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.controlGap,
            vertical: AppSpacing.compact,
          ),
          child: Row(
            children: [
              SizedBox(
                width: AppProgrammeV2Tokens.stepperButton,
                child: Text(
                  day.displayLabel,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              AppWhiteSpace.wMd,
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: names.isEmpty
                        ? FontWeight.w500
                        : FontWeight.w600,
                    color: names.isEmpty ? cs.onSurfaceVariant : cs.onSurface,
                  ),
                ),
              ),
              SvgPicture.asset(
                OutlinedSvgAssets.chevronRight,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(
                  cs.onSurfaceVariant,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: ProgrammeBuilderStrings.dayRow(day.fullDisplayLabel, label),
      excludeSemantics: true,
      child: training
          ? Material(
              color: cs.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: semantic.line),
              ),
              child: content,
            )
          : CustomPaint(
              foregroundPainter: DashedBorderPainter(
                color: semantic.line,
                strokeWidth: AppSizing.divider,
                dashWidth: AppProgrammeV2Tokens.dash,
                gapWidth: AppProgrammeV2Tokens.dash,
                borderRadius: AppSpacing.md,
              ),
              child: Material(type: MaterialType.transparency, child: content),
            ),
    );
  }
}
