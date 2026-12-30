import 'package:aedify/features/programmes/application/programme_builder_state.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/programmes/application/programme_builder_controller.dart';
import 'package:aedify/features/programmes/application/programme_exercise_config_adapter.dart';
import 'package:aedify/features/programmes/domain/programme_builder_template_draft.dart';
import 'package:aedify/features/programmes/domain/programme_builder_week_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_exercise_sheet.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/features/workout_builder/presentation/make_superset_screen.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/shared/components/app_toggle_pill.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Step 4 (design `ProgBuildWorkouts`): week pills, the week's workout days,
/// the selected workout's exercises and "Repeat in this block".
class ProgrammeBuilderWorkouts extends StatefulWidget {
  const ProgrammeBuilderWorkouts({
    super.key,
    required this.weeks,
    required this.provider,
    this.blockLabel,
    required this.weekIndex,
    required this.onWeekChanged,
    required this.controller,
    required this.onAssignTemplate,
    this.onRepeatTemplate,
    this.repeatedSlotIndices = const {},
    required this.onAddExercises,
    required this.onEditSuperset,
    this.enabled = true,
    this.selection,
  });

  final List<ProgrammeBuilderWeekDraft> weeks;
  final AsyncNotifierProvider<ProgrammeBuilderController, ProgrammeBuilderState>
  provider;
  final String? blockLabel;
  final int weekIndex;
  final ValueChanged<int> onWeekChanged;
  final ProgrammeBuilderController controller;
  final void Function(int weekIndex, int slotIndex) onAssignTemplate;
  final void Function(int weekIndex, int slotIndex)? onRepeatTemplate;
  final Set<int> repeatedSlotIndices;
  final ValueChanged<String> onAddExercises;
  final void Function(int weekIndex, int slotIndex) onEditSuperset;
  final bool enabled;
  final ({String templateId, String exerciseId, int revision})? selection;

  @override
  State<ProgrammeBuilderWorkouts> createState() =>
      _ProgrammeBuilderWorkoutsState();
}

class _ProgrammeBuilderWorkoutsState extends State<ProgrammeBuilderWorkouts> {
  String? _templateId;
  bool _reordering = false;

  @override
  void initState() {
    super.initState();
    _prepareAssignments();
  }

  @override
  void reassemble() {
    super.reassemble();
    _prepareAssignments();
  }

  void _prepareAssignments() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.ensureIndependentAssignments();
    });
  }

  @override
  void didUpdateWidget(ProgrammeBuilderWorkouts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.weekIndex != oldWidget.weekIndex) {
      _templateId = null;
      _reordering = false;
    }
    final selection = widget.selection;
    if (selection != null && selection != oldWidget.selection) {
      _templateId = selection.templateId;
    }
  }

  void _openExercise(ProgrammeBuilderTemplateDraft template, String id) {
    ProgrammeExerciseSheet.show(
      context,
      provider: widget.provider,
      templateId: template.id,
      exerciseId: id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final week = widget.weeks.isEmpty ? null : widget.weeks[widget.weekIndex];
    final slots = [...?week?.slots]
      ..sort((a, b) => a.scheduledDayIndex.compareTo(b.scheduledDayIndex));
    final indexOf = {
      for (final slot in slots) slot: week!.slots!.indexOf(slot),
    };
    final selectedSlot =
        slots
            .where((s) => s.template != null && s.template!.id == _templateId)
            .firstOrNull ??
        slots.where((s) => s.template != null).firstOrNull;
    final template = selectedSlot?.template;
    final slotIndex = selectedSlot == null ? null : indexOf[selectedSlot];
    final dayLabel = selectedSlot == null
        ? ''
        : TrainingDay
              .values[selectedSlot.scheduledDayIndex %
                  TrainingDay.values.length]
              .displayLabel;
    return Column(
      key: const ValueKey('programme_define_workouts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgrammeStepIntro(
          title: ProgrammeBuilderStrings.workoutsTitle,
          subtitle: ProgrammeBuilderStrings.workoutsSubtitle,
        ),
        const SizedBox(height: AppProgrammeV2Tokens.gap),
        if (widget.weeks.length > 1) ...[
          _WeekPills(
            weeks: widget.weeks,
            selected: widget.weekIndex,
            onSelect: widget.enabled ? widget.onWeekChanged : null,
          ),
          const SizedBox(height: AppProgrammeV2Tokens.gap),
        ],
        if (slots.isEmpty)
          ProgrammeCard(
            child: Text(
              ProgrammeBuilderStrings.noTrainingDays,
              style: AppTextStyles.bodySm.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          _SlotGrid(
            children: [
              for (final slot in slots)
                _SlotCell(
                  key: slot.template == null
                      ? ValueKey(
                          'programme_unassigned_${week!.id}_${indexOf[slot]}',
                        )
                      : ValueKey('programme_template_${slot.template!.id}'),
                  day: TrainingDay
                      .values[slot.scheduledDayIndex %
                          TrainingDay.values.length]
                      .displayLabel,
                  name: slot.template?.name,
                  selected: slot == selectedSlot,
                  onTap: !widget.enabled
                      ? null
                      : () {
                          final assigned = slot.template;
                          if (assigned == null || slot == selectedSlot) {
                            widget.onAssignTemplate(
                              widget.weekIndex,
                              indexOf[slot]!,
                            );
                          } else {
                            setState(() {
                              _templateId = assigned.id;
                              _reordering = false;
                            });
                          }
                        },
                ),
            ],
          ),
        if (slots.isNotEmpty) ...[
          const SizedBox(height: AppProgrammeV2Tokens.gap),
          if (template == null)
            ProgrammeCard(
              child: Text(
                ProgrammeBuilderStrings.unassignedHint,
                style: AppTextStyles.bodySm.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            _WorkoutCard(
              key: ValueKey('programme_workout_card_${template.id}'),
              template: template,
              dayLabel: dayLabel,
              enabled: widget.enabled,
              reordering: _reordering,
              onToggleReorder: () => setState(() => _reordering = !_reordering),
              onChange: () =>
                  widget.onAssignTemplate(widget.weekIndex, slotIndex!),
              onOpen: (id) => _openExercise(template, id),
              onMove: (from, to) => widget.controller.reorderTemplateExercises(
                template.id,
                from,
                to,
              ),
              onAdd: () => widget.onAddExercises(template.id),
              onSuperset: () =>
                  widget.onEditSuperset(widget.weekIndex, slotIndex!),
            ),
          if (template != null && widget.onRepeatTemplate != null) ...[
            const SizedBox(height: AppProgrammeV2Tokens.gap),
            _RepeatRow(
              day: TrainingDay
                  .values[selectedSlot!.scheduledDayIndex %
                      TrainingDay.values.length]
                  .fullDisplayLabel,
              block: widget.blockLabel,
              repeated: widget.repeatedSlotIndices.contains(slotIndex),
              onRepeat: widget.enabled
                  ? () => widget.onRepeatTemplate!(widget.weekIndex, slotIndex!)
                  : null,
            ),
          ],
        ],
      ],
    );
  }
}

class _WeekPills extends StatelessWidget {
  const _WeekPills({
    required this.weeks,
    required this.selected,
    required this.onSelect,
  });

  final List<ProgrammeBuilderWeekDraft> weeks;
  final int selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return SingleChildScrollView(
      key: ValueKey('programme_workouts_week_$selected'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < weeks.length; i++) ...[
            if (i > 0) AppWhiteSpace.wSnug,
            Semantics(
              button: true,
              selected: i == selected,
              label: ProgrammeBuilderStrings.week(weeks[i].weekNumber),
              excludeSemantics: true,
              child: TextButton(
                key: ValueKey('programme_workouts_week_pill_$i'),
                onPressed: onSelect == null ? null : () => onSelect!(i),
                style: TextButton.styleFrom(
                  backgroundColor: i == selected
                      ? cs.onSurface
                      : cs.surfaceContainerLowest,
                  foregroundColor: i == selected ? cs.surface : cs.onSurface,
                  minimumSize: const Size(
                    AppProgrammeV2Tokens.chipHeight,
                    AppProgrammeV2Tokens.chipHeight,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppProgrammeV2Tokens.chipHorizontal,
                  ),
                  shape: StadiumBorder(
                    side: i == selected
                        ? BorderSide.none
                        : BorderSide(color: context.semanticColors.line),
                  ),
                  textStyle: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    inherit: false,
                  ),
                ),
                child: Text(
                  ProgrammeBuilderStrings.weekPill(weeks[i].weekNumber),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotGrid extends StatelessWidget {
  const _SlotGrid({required this.children});

  final List<Widget> children;

  static const _columns = 4;

  @override
  Widget build(BuildContext context) {
    final rows = (children.length / _columns).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) AppWhiteSpace.hSnug,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < _columns; c++) ...[
                  if (c > 0) AppWhiteSpace.wSnug,
                  Expanded(
                    child: r * _columns + c < children.length
                        ? children[r * _columns + c]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    super.key,
    required this.day,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String day;
  final String? name;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final fg = selected
        ? cs.onPrimary
        : name == null
        ? cs.onSurfaceVariant
        : cs.onSurface;
    final label = name ?? ProgrammeBuilderStrings.choose;
    return Semantics(
      button: true,
      selected: selected,
      label: ProgrammeBuilderStrings.slotCell(day, label, selected: selected),
      excludeSemantics: true,
      child: Material(
        color: selected ? cs.primary : cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppProgrammeV2Tokens.fieldRadius),
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.semanticColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppProgrammeV2Tokens.fieldRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.snug,
              vertical: AppSpacing.compact,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day,
                  style: AppTextStyles.labelSm.copyWith(
                    fontSize: AppFontSizes.xs,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                AppWhiteSpace.hXxs,
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: fg,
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

class _WorkoutCard extends StatelessWidget {
  const _WorkoutCard({
    super.key,
    required this.template,
    required this.dayLabel,
    required this.enabled,
    required this.reordering,
    required this.onToggleReorder,
    required this.onChange,
    required this.onOpen,
    required this.onMove,
    required this.onAdd,
    required this.onSuperset,
  });

  final ProgrammeBuilderTemplateDraft template;
  final String dayLabel;
  final bool enabled;
  final bool reordering;
  final VoidCallback onToggleReorder;
  final VoidCallback onChange;
  final ValueChanged<String> onOpen;
  final void Function(int from, int to) onMove;
  final VoidCallback onAdd;
  final VoidCallback onSuperset;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final exercises = template.exercises;
    final sets = exercises.fold<int>(
      0,
      (sum, e) => sum + e.sets.where((s) => s.setType != SetType.warmup).length,
    );
    final tags = ProgrammeExerciseTags.of(exercises);
    final stacked = ProgrammeTextScale.isLarge(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ProgrammeBuilderStrings.workoutTitle(dayLabel, template.name),
          style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
        ),
        AppWhiteSpace.hXxs,
        Text(
          ProgrammeBuilderStrings.workoutMeta(exercises.length, sets),
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
    final pills = [
      _SmallPill(
        key: const ValueKey('programme_workout_change'),
        label: ProgrammeBuilderStrings.change,
        onPressed: enabled ? onChange : null,
      ),
      _SmallPill(
        key: const ValueKey('programme_workout_reorder'),
        label: reordering
            ? ProgrammeBuilderStrings.done
            : ProgrammeBuilderStrings.reorder,
        onPressed: enabled && exercises.length > 1 ? onToggleReorder : null,
      ),
    ];
    return ProgrammeCard(
      radius: AppProgrammeV2Tokens.openRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stacked) ...[
            heading,
            AppWhiteSpace.hSm,
            Wrap(
              spacing: AppSpacing.snug,
              runSpacing: AppSpacing.snug,
              children: pills,
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: heading),
                pills.first,
                AppWhiteSpace.wSnug,
                pills.last,
              ],
            ),
          AppWhiteSpace.hSm,
          if (exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                ProgrammeBuilderStrings.noExercises,
                style: AppTextStyles.bodySm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          for (var i = 0; i < exercises.length; i++)
            _ExerciseRow(
              key: ValueKey('programme_exercise_${exercises[i].id}'),
              exercise: exercises[i],
              tag: tags[exercises[i].id]!,
              superset: exercises[i].supersetGroupId != null,
              reordering: reordering,
              onTap: enabled ? () => onOpen(exercises[i].id) : null,
              onUp: i > 0 ? () => onMove(i, i - 1) : null,
              onDown: i < exercises.length - 1 ? () => onMove(i, i + 2) : null,
            ),
          AppWhiteSpace.hSm,
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const ValueKey('programme_workout_add_exercise'),
                  onPressed: enabled ? onAdd : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.onSurface,
                    foregroundColor: cs.surface,
                    minimumSize: const Size.fromHeight(
                      AppProgrammeV2Tokens.smallFieldHeight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppProgrammeV2Tokens.smallFieldRadius,
                      ),
                    ),
                    textStyle: AppTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w600,
                      inherit: false,
                    ),
                  ),
                  child: const Text(ProgrammeBuilderStrings.addExercise),
                ),
              ),
              AppWhiteSpace.wSm,
              Expanded(
                child: FilledButton(
                  key: const ValueKey('programme_workout_superset'),
                  onPressed: enabled && exercises.length > 1
                      ? onSuperset
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.semanticColors.surface2,
                    foregroundColor: cs.onSurface,
                    minimumSize: const Size.fromHeight(
                      AppProgrammeV2Tokens.smallFieldHeight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppProgrammeV2Tokens.smallFieldRadius,
                      ),
                    ),
                    textStyle: AppTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w600,
                      inherit: false,
                    ),
                  ),
                  child: const Text(ProgrammeBuilderStrings.superset),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Position tags for a workout's exercises: `1`, `2`, or `A1`/`A2` for
/// superset members (letters from the workout builder).
abstract final class ProgrammeExerciseTags {
  static Map<String, String> of(List<ProgrammeExerciseDraft> exercises) {
    final letters = <String, String>{};
    final members = <String, int>{};
    final tags = <String, String>{};
    for (var i = 0; i < exercises.length; i++) {
      final e = exercises[i];
      final group = e.supersetGroupId;
      if (group == null) {
        tags[e.id] = '${i + 1}';
        continue;
      }
      final letter = letters.putIfAbsent(
        group,
        () => SupersetLetters.at(letters.length),
      );
      final n = (members[group] ?? 0) + 1;
      members[group] = n;
      tags[e.id] = '$letter$n';
    }
    return tags;
  }

  /// "4 × 6–8 · RPE 8" from the working sets.
  static String line(ProgrammeExerciseDraft exercise) {
    final working = [
      for (final s in exercise.sets)
        if (s.setType != SetType.warmup) s,
    ];
    if (working.isEmpty) {
      return ProgrammeBuilderStrings.exerciseLine(0, null, null);
    }
    final first = ProgrammeExerciseConfigAdapter.editorSet(working.first);
    final reps = BuilderSetFormat.reps(first).replaceAll('-', '–');
    final duration = BuilderSetFormat.duration(first.durationSeconds);
    final effort = BuilderSetFormat.effort(first).replaceAll('-', '–');
    return ProgrammeBuilderStrings.exerciseLine(
      working.length,
      reps.isNotEmpty
          ? reps
          : duration.isNotEmpty
          ? duration
          : null,
      effort.isEmpty ? null : ProgrammeBuilderStrings.rpe(effort),
    );
  }
}

class _ExerciseRow extends ConsumerWidget {
  const _ExerciseRow({
    super.key,
    required this.exercise,
    required this.tag,
    required this.superset,
    required this.reordering,
    required this.onTap,
    required this.onUp,
    required this.onDown,
  });

  final ProgrammeExerciseDraft exercise;
  final String tag;
  final bool superset;
  final bool reordering;
  final VoidCallback? onTap;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.colorScheme;
    final semantic = context.semanticColors;
    final details = ref
        .watch(
          AppProviders.exerciseDetailControllerProvider(exercise.exerciseId),
        )
        .asData
        ?.value;
    final name =
        details?.name ??
        exercise.exerciseRef ??
        AppStrings.exerciseNumberLabel(exercise.exerciseId);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: semantic.line)),
      ),
      child: InkWell(
        onTap: reordering ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.compact),
          child: Row(
            children: [
              Container(
                width: AppBuilderTokens.tagSize,
                height: AppBuilderTokens.tagSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: superset ? semantic.irisSoft : semantic.surface2,
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                ),
                child: Text(
                  tag,
                  style: AppTextStyles.labelSm.copyWith(
                    fontSize: AppFontSizes.xs,
                    fontWeight: FontWeight.w600,
                    color: superset ? semantic.iris : cs.onSurface,
                  ),
                ),
              ),
              AppWhiteSpace.wCompact,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      ProgrammeExerciseTags.line(exercise),
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (reordering) ...[
                _ArrowButton(
                  asset: OutlinedSvgAssets.arrowUp,
                  label: AppStrings.moveExerciseUp,
                  onPressed: onUp,
                ),
                _ArrowButton(
                  asset: OutlinedSvgAssets.arrowDown,
                  label: AppStrings.moveExerciseDown,
                  onPressed: onDown,
                ),
              ] else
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
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.asset,
    required this.label,
    required this.onPressed,
  });

  final String asset;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: SvgPicture.asset(
      asset,
      width: AppSizing.iconSm,
      height: AppSizing.iconSm,
      colorFilter: ColorFilter.mode(
        onPressed == null
            ? context.colorScheme.outline
            : context.colorScheme.onSurface,
        BlendMode.srcIn,
      ),
    ),
  );
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: context.semanticColors.surface2,
      foregroundColor: context.colorScheme.onSurface,
      minimumSize: const Size(
        AppProgrammeV2Tokens.stepperSmall,
        AppProgrammeV2Tokens.stepperSmall,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.controlGap),
      shape: const StadiumBorder(),
      textStyle: AppTextStyles.labelSm.copyWith(
        fontWeight: FontWeight.w600,
        inherit: false,
      ),
    ),
    child: Text(label),
  );
}

class _RepeatRow extends StatelessWidget {
  const _RepeatRow({
    required this.day,
    required this.block,
    required this.repeated,
    required this.onRepeat,
  });

  final String day;
  final String? block;
  final bool repeated;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    return Container(
      key: const ValueKey('programme_repeat_row'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppProgrammeV2Tokens.cardPadding,
        vertical: AppProgrammeV2Tokens.cardVertical,
      ),
      decoration: BoxDecoration(
        color: semantic.irisSoft,
        borderRadius: BorderRadius.circular(AppProgrammeV2Tokens.rowRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ProgrammeBuilderStrings.repeatInBlock,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: semantic.iris,
                  ),
                ),
                AppWhiteSpace.hXxs,
                Text(
                  repeated
                      ? ProgrammeBuilderStrings.repeatCopied
                      : ProgrammeBuilderStrings.repeatHint(day, block),
                  style: AppTextStyles.labelSm.copyWith(
                    fontWeight: FontWeight.w400,
                    color: context.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          AppWhiteSpace.wMd,
          AppTogglePill(
            key: const ValueKey('programme_repeat_selected_workout'),
            value: repeated,
            semanticLabel: ProgrammeBuilderStrings.repeatInBlock,
            onChanged: repeated || onRepeat == null ? null : (_) => onRepeat!(),
          ),
        ],
      ),
    );
  }
}
