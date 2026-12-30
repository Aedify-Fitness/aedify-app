import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_equipment_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_limitations_step.dart';
import 'package:aedify/features/onboarding/presentation/widgets/steps/onboarding_schedule_step.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Step 9 · Review: one card per section, each with an Edit action that
/// jumps back to the section's first step.
class OnboardingReviewStep extends StatelessWidget {
  const OnboardingReviewStep({
    super.key,
    required this.draft,
    required this.onJumpToStep,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingStep> onJumpToStep;

  @override
  Widget build(BuildContext context) {
    final sections = _sections();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final section in sections) ...[
          if (section != sections.first)
            const SizedBox(height: AppOnboardingTokens.listGap),
          _SectionCard(
            section: section,
            onEdit: () => onJumpToStep(section.step),
          ),
        ],
      ],
    );
  }

  List<_Section> _sections() {
    final unit = draft.preferredUnits ?? PreferredUnit.metric;
    final body = [
      if (draft.heightCm != null)
        OnboardingFormat.height(draft.heightCm!, unit),
      if (draft.bodyweightKg != null)
        OnboardingFormat.weight(draft.bodyweightKg!, unit),
    ];
    final lifts = [
      if (draft.bench1RmKg != null)
        '${OnboardingStrings.benchShort} ${OnboardingFormat.weight(draft.bench1RmKg!, unit)}',
      if (draft.squat1RmKg != null)
        '${OnboardingStrings.squatShort} ${OnboardingFormat.weight(draft.squat1RmKg!, unit)}',
      if (draft.deadlift1RmKg != null)
        '${OnboardingStrings.deadliftShort} ${OnboardingFormat.weight(draft.deadlift1RmKg!, unit)}',
    ];
    final areas = [
      for (final item in draft.limitations)
        if (OnboardingLimitationsStep.areas.contains(item) &&
            item != AppStrings.onboardingLimitationNone)
          item,
    ];
    final gear = OnboardingEquipment.selectedGear(draft.equipmentAccess);

    return [
      _Section(
        id: 'personal',
        title: OnboardingStrings.reviewPersonal,
        step: OnboardingStep.details,
        rows: [
          (
            OnboardingStrings.name,
            draft.displayName ?? OnboardingStrings.notSet,
          ),
          (OnboardingStrings.units, OnboardingFormat.units(unit)),
          (
            OnboardingStrings.body,
            body.isEmpty ? OnboardingStrings.notSet : body.join(' · '),
          ),
        ],
      ),
      _Section(
        id: 'profile',
        title: OnboardingStrings.reviewTrainingProfile,
        step: OnboardingStep.goals,
        rows: [
          (
            OnboardingStrings.goals,
            draft.goals.isEmpty
                ? OnboardingStrings.none
                : draft.goals.map(OnboardingFormat.goal).join(', '),
          ),
          (
            OnboardingStrings.experience,
            draft.experienceLevel == null
                ? OnboardingStrings.notSet
                : OnboardingFormat.experience(draft.experienceLevel!),
          ),
        ],
      ),
      _Section(
        id: 'plan',
        title: OnboardingStrings.reviewPlan,
        step: OnboardingStep.schedule,
        rows: [
          (
            OnboardingStrings.scheduleRow,
            draft.trainingDays.isEmpty
                ? OnboardingStrings.notSet
                : OnboardingStrings.scheduleSummary(
                    draft.trainingDays.length,
                    draft.targetSessionLengthMinutes ??
                        OnboardingScheduleStep.defaultMinutes,
                  ),
          ),
          (
            OnboardingStrings.equipmentRow,
            gear.isEmpty
                ? OnboardingStrings.noEquipment
                : OnboardingStrings.selectedCount(gear.length),
          ),
          (
            OnboardingStrings.maxLiftsRow,
            lifts.isEmpty ? OnboardingStrings.notSet : lifts.join(' · '),
          ),
        ],
      ),
      _Section(
        id: 'constraints',
        title: OnboardingStrings.reviewConstraints,
        step: OnboardingStep.limitations,
        rows: [
          (
            OnboardingStrings.protect,
            areas.isEmpty ? OnboardingStrings.none : areas.join(', '),
          ),
          (
            OnboardingStrings.avoid,
            draft.substitutedExerciseIds.isEmpty
                ? OnboardingStrings.none
                : OnboardingStrings.exerciseCount(
                    draft.substitutedExerciseIds.length,
                  ),
          ),
          (
            OnboardingStrings.favourites,
            draft.favoriteExerciseIds.isEmpty
                ? OnboardingStrings.none
                : OnboardingStrings.exerciseCount(
                    draft.favoriteExerciseIds.length,
                  ),
          ),
          (
            OnboardingStrings.notes,
            (draft.notes?.trim().isEmpty ?? true)
                ? OnboardingStrings.none
                : OnboardingStrings.notesAdded,
          ),
        ],
      ),
      _Section(
        id: 'ai',
        title: OnboardingStrings.reviewIntelligence,
        step: OnboardingStep.ai,
        rows: [
          (
            OnboardingStrings.aiProvider,
            draft.byokSkipped
                ? OnboardingStrings.notConfigured
                : OnboardingStrings.configured,
          ),
        ],
      ),
    ];
  }
}

class _Section {
  const _Section({
    required this.id,
    required this.title,
    required this.step,
    required this.rows,
  });

  final String id;
  final String title;
  final OnboardingStep step;
  final List<(String, String)> rows;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.onEdit});

  final _Section section;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final stack = OnboardingLayout.largeText(context);
    return OnboardingCard(
      key: ValueKey<String>('onboarding_review_${section.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  section.title,
                  style: AppTextStyles.labelMd.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: OnboardingStrings.editSection(section.title),
                excludeSemantics: true,
                child: TextButton(
                  key: ValueKey<String>('onboarding_review_edit_${section.id}'),
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: context.semanticColors.blueText,
                    minimumSize: const Size(
                      AppOnboardingTokens.textButtonHeight,
                      AppOnboardingTokens.reviewEditHeight,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.compact,
                    ),
                    textStyle: AppTextStyles.labelMd.copyWith(
                      fontSize: AppFontSizes.sm,
                    ),
                  ),
                  child: const Text(AppStrings.edit),
                ),
              ),
            ],
          ),
          for (final (key, value) in section.rows) ...[
            AppWhiteSpace.hCompact,
            _Row(label: key, value: value, stack: stack),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.stack});

  final String label;
  final String value;
  final bool stack;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final labelText = Text(
      label,
      style: AppTextStyles.bodySm.copyWith(color: scheme.onSurfaceVariant),
    );
    final valueStyle = AppTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w500,
      color: scheme.onSurface,
    );
    if (stack) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          labelText,
          Text(value, style: valueStyle),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        labelText,
        AppWhiteSpace.wControlGap,
        Expanded(
          child: Text(value, textAlign: TextAlign.right, style: valueStyle),
        ),
      ],
    );
  }
}
