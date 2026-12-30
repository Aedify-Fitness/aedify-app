import 'package:aedify/features/programmes/domain/programme_builder_draft.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_strings.dart';
import 'package:aedify/features/programmes/presentation/widgets/programme_v2_parts.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Display labels for programme goals and equipment.
abstract final class ProgrammeLabels {
  static String goal(GoalTag goal) => switch (goal) {
    GoalTag.buildMuscle => AppStrings.hypertrophyGoal,
    GoalTag.increaseStrength => AppStrings.strengthGoal,
    GoalTag.improveEndurance => AppStrings.enduranceGoal,
    GoalTag.loseWeight => AppStrings.onboardingGoalLoseWeight,
    GoalTag.generalFitness => AppStrings.onboardingGoalGeneralFitness,
    GoalTag.flexibility => AppStrings.onboardingGoalFlexibility,
  };

  static String equipment(EquipmentTag equipment) => switch (equipment) {
    EquipmentTag.bodyweight => AppStrings.onboardingEquipmentNone,
    EquipmentTag.dumbbell => AppStrings.onboardingEquipmentDumbbells,
    EquipmentTag.barbell => AppStrings.onboardingEquipmentBarbell,
    EquipmentTag.kettlebell => AppStrings.onboardingEquipmentKettlebell,
    EquipmentTag.bands => AppStrings.onboardingEquipmentResistanceBands,
    EquipmentTag.cable => AppStrings.onboardingEquipmentCableMachine,
    EquipmentTag.machine => AppStrings.onboardingEquipmentMachine,
    EquipmentTag.smithMachine => AppStrings.onboardingEquipmentSmithMachine,
    EquipmentTag.pullUpBar => AppStrings.onboardingEquipmentPullUpBar,
    EquipmentTag.bench => AppStrings.onboardingEquipmentBench,
    EquipmentTag.squatRack => AppStrings.onboardingEquipmentSquatRack,
    EquipmentTag.cardioMachine => AppStrings.onboardingEquipmentCardioMachine,
    EquipmentTag.ezBar => AppStrings.onboardingEquipmentEzBar,
    EquipmentTag.bosuBall => AppStrings.onboardingEquipmentBosuBall,
    EquipmentTag.medicineBall => AppStrings.onboardingEquipmentMedicineBall,
    EquipmentTag.plate => AppStrings.onboardingEquipmentPlate,
    EquipmentTag.trx => AppStrings.onboardingEquipmentTrx,
    EquipmentTag.vitruvian => AppStrings.onboardingEquipmentVitruvian,
    EquipmentTag.other => AppStrings.onboardingEquipmentOther,
  };
}

/// Step 1 (design `ProgBuildDetails`): name, description, goal, duration and
/// equipment.
class ProgrammeBuilderDetailsPage extends StatefulWidget {
  const ProgrammeBuilderDetailsPage({
    super.key,
    required this.draft,
    required this.nameController,
    required this.descriptionController,
    required this.onNameChanged,
    required this.onDescriptionChanged,
    required this.onGoalsChanged,
    required this.onDurationChanged,
    required this.onEquipmentChanged,
    this.nameError,
    this.goalsError,
  });

  final ProgrammeBuilderDraft draft;
  final TextEditingController nameController;
  final TextEditingController descriptionController;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onDescriptionChanged;
  final ValueChanged<Set<GoalTag>> onGoalsChanged;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<Set<EquipmentTag>> onEquipmentChanged;
  final String? nameError;
  final String? goalsError;

  static const primaryGoals = [
    GoalTag.increaseStrength,
    GoalTag.buildMuscle,
    GoalTag.improveEndurance,
  ];
  static const maxWeeks = 52;

  @override
  State<ProgrammeBuilderDetailsPage> createState() =>
      _ProgrammeBuilderDetailsPageState();
}

class _ProgrammeBuilderDetailsPageState
    extends State<ProgrammeBuilderDetailsPage> {
  late bool _moreGoals = (widget.draft.goalTags ?? const {}).any(
    (g) => !ProgrammeBuilderDetailsPage.primaryGoals.contains(g),
  );

  Set<GoalTag> get _goals => widget.draft.goalTags ?? const {};

  void _toggleGoal(GoalTag goal) {
    final next = Set<GoalTag>.of(_goals);
    if (!next.remove(goal)) next.add(goal);
    widget.onGoalsChanged(next);
  }

  Future<void> _editEquipment() async {
    final picked = await AppSheetPanel.show<Set<EquipmentTag>>(
      context,
      _EquipmentSheet(selected: widget.draft.equipment ?? const {}),
    );
    if (picked != null) widget.onEquipmentChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final weeks = widget.draft.weeks?.length ?? 0;
    final equipment =
        (widget.draft.equipment ?? const <EquipmentTag>{}).toList()
          ..sort((a, b) => a.index.compareTo(b.index));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProgrammeStepIntro(
          title: ProgrammeBuilderStrings.detailsTitle,
          subtitle: ProgrammeBuilderStrings.detailsSubtitle,
        ),
        const SizedBox(height: AppSpacing.lg),
        const ProgrammeFieldLabel(ProgrammeBuilderStrings.programName),
        const SizedBox(height: AppProgrammeV2Tokens.labelGap),
        ProgrammeTextField(
          key: const ValueKey('programme_name_field'),
          controller: widget.nameController,
          onChanged: widget.onNameChanged,
          hint: AppStrings.programmeNameHint,
          errorText: widget.nameError,
          capitalization: TextCapitalization.words,
        ),
        const SizedBox(height: AppSpacing.lg),
        const ProgrammeFieldLabel(
          ProgrammeBuilderStrings.description,
          suffix: ProgrammeBuilderStrings.optional,
        ),
        const SizedBox(height: AppProgrammeV2Tokens.labelGap),
        ProgrammeTextField(
          key: const ValueKey('programme_description_field'),
          controller: widget.descriptionController,
          onChanged: widget.onDescriptionChanged,
          hint: ProgrammeBuilderStrings.descriptionHint,
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.lg),
        const ProgrammeFieldLabel(ProgrammeBuilderStrings.primaryGoal),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final (i, goal)
                in ProgrammeBuilderDetailsPage.primaryGoals.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _GoalButton(
                  goal: goal,
                  selected: _goals.contains(goal),
                  onTap: () => _toggleGoal(goal),
                ),
              ),
            ],
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const ValueKey('programme_more_goals'),
            onPressed: () => setState(() => _moreGoals = !_moreGoals),
            style: TextButton.styleFrom(
              foregroundColor: context.semanticColors.blueText,
              padding: EdgeInsets.zero,
              minimumSize: const Size(
                AppSizing.minTouchTarget,
                AppSizing.minTouchTarget,
              ),
              textStyle: AppTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w600,
                inherit: false,
              ),
            ),
            child: Text(
              _moreGoals
                  ? ProgrammeBuilderStrings.fewerGoals
                  : ProgrammeBuilderStrings.moreGoals,
            ),
          ),
        ),
        if (_moreGoals)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final goal in GoalTag.values)
                if (!ProgrammeBuilderDetailsPage.primaryGoals.contains(goal))
                  ProgrammeChoiceChip(
                    key: ValueKey('programme_goal_${goal.name}'),
                    label: ProgrammeLabels.goal(goal),
                    selected: _goals.contains(goal),
                    exclusive: false,
                    onTap: () => _toggleGoal(goal),
                  ),
            ],
          ),
        if (widget.goalsError != null)
          Semantics(
            liveRegion: true,
            child: Text(
              widget.goalsError!,
              style: AppTextStyles.bodySm.copyWith(color: cs.error),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        ProgrammeCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppProgrammeV2Tokens.cardPadding,
            vertical: AppProgrammeV2Tokens.cardVertical,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ProgrammeBuilderStrings.duration,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    AppWhiteSpace.hXxs,
                    Text(
                      ProgrammeBuilderStrings.durationHint,
                      style: AppTextStyles.labelSm.copyWith(
                        fontWeight: FontWeight.w400,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ProgrammeRoundButton(
                key: const ValueKey('programme_duration_minus'),
                plus: false,
                tooltip: ProgrammeBuilderStrings.fewerWeeks,
                onPressed: weeks > 1
                    ? () => widget.onDurationChanged(weeks - 1)
                    : null,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppProgrammeV2Tokens.stepperValue,
                ),
                child: Semantics(
                  label: ProgrammeBuilderStrings.weeksLabel(weeks),
                  excludeSemantics: true,
                  child: Text(
                    ProgrammeBuilderStrings.weeks(weeks),
                    key: const ValueKey('programme_duration_value'),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.titleMd.copyWith(color: cs.onSurface),
                  ),
                ),
              ),
              ProgrammeRoundButton(
                key: const ValueKey('programme_duration_plus'),
                plus: true,
                tooltip: ProgrammeBuilderStrings.moreWeeks,
                onPressed: weeks < ProgrammeBuilderDetailsPage.maxWeeks
                    ? () => widget.onDurationChanged(weeks + 1)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const ProgrammeFieldLabel(
          ProgrammeBuilderStrings.equipment,
          suffix: ProgrammeBuilderStrings.fromProfile,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (equipment.isEmpty)
              Text(
                ProgrammeBuilderStrings.noEquipment,
                style: AppTextStyles.labelSm.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            for (final item in equipment)
              _QuietPill(ProgrammeLabels.equipment(item)),
            ProgrammeDashedButton(
              key: const ValueKey('programme_equipment_edit'),
              label: ProgrammeBuilderStrings.editEquipment,
              height: AppProgrammeV2Tokens.chipHeight,
              radius: AppProgrammeV2Tokens.chipHeight / 2,
              fill: false,
              onPressed: _editEquipment,
            ),
          ],
        ),
      ],
    );
  }
}

class _GoalButton extends StatelessWidget {
  const _GoalButton({
    required this.goal,
    required this.selected,
    required this.onTap,
  });

  final GoalTag goal;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        child: TextButton(
          key: ValueKey('programme_goal_${goal.name}'),
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: selected ? cs.onPrimary : cs.onSurface,
            backgroundColor: selected ? cs.primary : cs.surfaceContainerLowest,
            minimumSize: const Size.fromHeight(AppProgrammeV2Tokens.goalHeight),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            textStyle: AppTextStyles.bodySm.copyWith(
              fontWeight: FontWeight.w600,
              inherit: false,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AppProgrammeV2Tokens.goalRadius,
              ),
              side: selected
                  ? BorderSide.none
                  : BorderSide(color: context.semanticColors.line),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(ProgrammeLabels.goal(goal)),
          ),
        ),
      ),
    );
  }
}

class _QuietPill extends StatelessWidget {
  const _QuietPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(
      minHeight: AppProgrammeV2Tokens.chipHeight,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: AppProgrammeV2Tokens.chipHorizontal,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: context.semanticColors.surface2,
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSm.copyWith(
        color: context.colorScheme.onSurface,
      ),
    ),
  );
}

class _EquipmentSheet extends StatefulWidget {
  const _EquipmentSheet({required this.selected});

  final Set<EquipmentTag> selected;

  @override
  State<_EquipmentSheet> createState() => _EquipmentSheetState();
}

class _EquipmentSheetState extends State<_EquipmentSheet> {
  late final Set<EquipmentTag> _selected = Set.of(widget.selected);

  @override
  Widget build(BuildContext context) => AppSheetPanel(
    title: ProgrammeBuilderStrings.equipmentTitle,
    subtitle: ProgrammeBuilderStrings.equipmentSubtitle,
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final tag in EquipmentTag.values)
            ProgrammeChoiceChip(
              key: ValueKey('programme_equipment_${tag.name}'),
              label: ProgrammeLabels.equipment(tag),
              selected: _selected.contains(tag),
              exclusive: false,
              onTap: () => setState(() {
                if (!_selected.remove(tag)) _selected.add(tag);
              }),
            ),
        ],
      ),
      FilledButton(
        key: const ValueKey('programme_equipment_done'),
        style: AppPillButtons.primary(context),
        onPressed: () => context.pop(_selected),
        child: const Text(AppStrings.done),
      ),
    ],
  );
}
