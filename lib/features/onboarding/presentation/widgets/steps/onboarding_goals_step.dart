import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Step 2 · Goals: multi-select goal cards.
class OnboardingGoalsStep extends StatelessWidget {
  const OnboardingGoalsStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  static const _goals = [
    (
      GoalTag.buildMuscle,
      OnboardingStrings.goalBuildMuscleHint,
      OutlinedSvgAssets.goalBuildMuscle,
    ),
    (
      GoalTag.increaseStrength,
      OnboardingStrings.goalStrengthHint,
      OutlinedSvgAssets.goalStrength,
    ),
    (
      GoalTag.loseWeight,
      OnboardingStrings.goalLoseWeightHint,
      OutlinedSvgAssets.goalLoseWeight,
    ),
    (
      GoalTag.improveEndurance,
      OnboardingStrings.goalEnduranceHint,
      OutlinedSvgAssets.goalEndurance,
    ),
    (
      GoalTag.generalFitness,
      OnboardingStrings.goalGeneralHint,
      OutlinedSvgAssets.goalGeneralFitness,
    ),
    (
      GoalTag.flexibility,
      OnboardingStrings.goalFlexibilityHint,
      OutlinedSvgAssets.goalFlexibility,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (goal, hint, icon) in _goals) ...[
          if (goal != _goals.first.$1)
            const SizedBox(height: AppOnboardingTokens.listGap),
          _GoalCard(
            key: ValueKey<String>('onboarding_goal_${goal.name}'),
            label: OnboardingFormat.goal(goal),
            hint: hint,
            icon: icon,
            selected: draft.goals.contains(goal),
            onTap: () {
              final updated = Set<GoalTag>.of(draft.goals);
              if (!updated.remove(goal)) updated.add(goal);
              onUpdateDraft(draft.copyWith(goals: updated));
            },
          ),
        ],
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    return Semantics(
      button: true,
      toggled: selected,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppOnboardingTokens.cardRadius),
          side: selected
              ? BorderSide(
                  color: colors.blueText,
                  width: AppOnboardingTokens.selectedBorder,
                )
              : BorderSide(color: colors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.roomy,
            ),
            child: Row(
              children: [
                OnboardingIconWell(
                  icon: icon,
                  background: selected ? scheme.primary : colors.surface2,
                  foreground: selected ? scheme.onPrimary : scheme.onSurface,
                ),
                AppWhiteSpace.wRoomy,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.md,
                          color: scheme.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXxs,
                      Text(
                        hint,
                        style: AppTextStyles.labelSm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppWhiteSpace.wRoomy,
                OnboardingCheckDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
