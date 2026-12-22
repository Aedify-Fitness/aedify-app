import 'package:aedify/features/programmes/domain/programme_builder_workout_slot_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

/// What the user picked in [ScheduleDaySheet].
enum ScheduleDayActionKind { assign, trainingDay, restDay, repeat, clear }

class ScheduleDayAction {
  const ScheduleDayAction(this.kind, [this.slotIndex]);

  final ScheduleDayActionKind kind;

  /// Index of the slot in the week; null when the day has no slot yet.
  final int? slotIndex;
}

/// One weekday of the selected week: choose, change, repeat or clear its
/// workout, or switch it between training and rest.
class ScheduleDaySheet extends StatelessWidget {
  const ScheduleDaySheet({
    super.key,
    required this.dayLabel,
    required this.weekLabel,
    required this.slots,
    required this.canRepeat,
    this.repeatedSlots = const {},
  });

  final String dayLabel;
  final String weekLabel;

  /// The day's slots with their index in the week.
  final List<MapEntry<int, ProgrammeBuilderWorkoutSlotDraft>> slots;
  final bool canRepeat;
  final Set<int> repeatedSlots;

  static Future<ScheduleDayAction?> show(
    BuildContext context, {
    required String dayLabel,
    required String weekLabel,
    required List<MapEntry<int, ProgrammeBuilderWorkoutSlotDraft>> slots,
    required bool canRepeat,
    Set<int> repeatedSlots = const {},
  }) => AppSheetPanel.show<ScheduleDayAction>(
    context,
    ScheduleDaySheet(
      dayLabel: dayLabel,
      weekLabel: weekLabel,
      slots: slots,
      canRepeat: canRepeat,
      repeatedSlots: repeatedSlots,
    ),
  );

  @override
  Widget build(BuildContext context) {
    void pick(ScheduleDayAction action) => context.pop(action);
    final training = slots.isNotEmpty;
    return AppSheetPanel(
      title: dayLabel,
      subtitle: weekLabel,
      children: [
        if (!training) ...[
          FilledButton(
            key: const ValueKey('programme_day_choose'),
            style: AppPillButtons.primary(context),
            onPressed: () =>
                pick(const ScheduleDayAction(ScheduleDayActionKind.assign)),
            child: const Text(ProgrammeBuilderStrings.chooseWorkout),
          ),
          FilledButton(
            key: const ValueKey('programme_day_training'),
            style: AppPillButtons.secondary(context),
            onPressed: () => pick(
              const ScheduleDayAction(ScheduleDayActionKind.trainingDay),
            ),
            child: const Text(ProgrammeBuilderStrings.trainingWithoutWorkout),
          ),
        ],
        for (final entry in slots) ...[
          _WorkoutRow(
            key: ValueKey('programme_day_slot_${entry.key}'),
            name: entry.value.template?.name,
            onTap: () => pick(
              ScheduleDayAction(ScheduleDayActionKind.assign, entry.key),
            ),
          ),
          if (entry.value.template != null &&
              canRepeat &&
              !repeatedSlots.contains(entry.key))
            _ActionRow(
              key: ValueKey('programme_day_repeat_${entry.key}'),
              label: ProgrammeBuilderStrings.repeatInBlock,
              onTap: () => pick(
                ScheduleDayAction(ScheduleDayActionKind.repeat, entry.key),
              ),
            ),
          if (entry.value.template != null)
            _ActionRow(
              key: ValueKey('programme_day_clear_${entry.key}'),
              label: ProgrammeBuilderStrings.clearWorkout,
              onTap: () => pick(
                ScheduleDayAction(ScheduleDayActionKind.clear, entry.key),
              ),
            ),
        ],
        if (training)
          _ActionRow(
            key: const ValueKey('programme_day_rest'),
            label: ProgrammeBuilderStrings.makeRestDay,
            danger: true,
            onTap: () =>
                pick(const ScheduleDayAction(ScheduleDayActionKind.restDay)),
          ),
      ],
    );
  }
}

/// What the user picked in [WeekOptionsSheet].
enum WeekOption { duplicate, toggleDeload, remove }

/// Duplicate, mark deload / normal, or remove one week.
class WeekOptionsSheet extends StatelessWidget {
  const WeekOptionsSheet({
    super.key,
    required this.weekLabel,
    required this.deload,
    required this.canRemove,
  });

  final String weekLabel;
  final bool deload;
  final bool canRemove;

  static Future<WeekOption?> show(
    BuildContext context, {
    required String weekLabel,
    required bool deload,
    required bool canRemove,
  }) => AppSheetPanel.show<WeekOption>(
    context,
    WeekOptionsSheet(
      weekLabel: weekLabel,
      deload: deload,
      canRemove: canRemove,
    ),
  );

  @override
  Widget build(BuildContext context) => AppSheetPanel(
    title: ProgrammeBuilderStrings.weekOptions,
    subtitle: weekLabel,
    children: [
      _ActionRow(
        key: const ValueKey('programme_week_option_duplicate'),
        label: ProgrammeBuilderStrings.duplicateWeek,
        hint: ProgrammeBuilderStrings.duplicateWeekHint,
        onTap: () => context.pop(WeekOption.duplicate),
      ),
      _ActionRow(
        key: const ValueKey('programme_week_option_deload'),
        label: deload
            ? ProgrammeBuilderStrings.markNormal
            : ProgrammeBuilderStrings.markDeload,
        onTap: () => context.pop(WeekOption.toggleDeload),
      ),
      if (canRemove)
        _ActionRow(
          key: const ValueKey('programme_week_option_remove'),
          label: ProgrammeBuilderStrings.removeWeek,
          danger: true,
          onTap: () => context.pop(WeekOption.remove),
        ),
    ],
  );
}

class _WorkoutRow extends StatelessWidget {
  const _WorkoutRow({super.key, required this.name, required this.onTap});

  final String? name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Material(
      color: cs.primary,
      borderRadius: BorderRadius.circular(AppSpacing.roomy),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.roomy),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.roomy,
            vertical: AppSpacing.controlGap,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name ?? ProgrammeBuilderStrings.chooseWorkout,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onPrimary,
                      ),
                    ),
                    if (name != null)
                      Text(
                        ProgrammeBuilderStrings.changeWorkout,
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: cs.onPrimary,
                        ),
                      ),
                  ],
                ),
              ),
              SvgPicture.asset(
                OutlinedSvgAssets.chevronRight,
                width: AppSizing.iconSm,
                height: AppSizing.iconSm,
                colorFilter: ColorFilter.mode(cs.onPrimary, BlendMode.srcIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.label,
    required this.onTap,
    this.hint,
    this.danger = false,
  });

  final String label;
  final String? hint;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppSpacing.roomy),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.roomy),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.roomy,
              vertical: AppSpacing.controlGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: danger ? cs.error : cs.onSurface,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: AppTextStyles.labelSm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: cs.onSurfaceVariant,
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
