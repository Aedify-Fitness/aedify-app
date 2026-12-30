import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Step 3 · Experience: single-choice experience level (required).
class OnboardingExperienceStep extends StatelessWidget {
  const OnboardingExperienceStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  static const _levels = [
    (
      ExperienceLevel.beginner,
      OnboardingStrings.beginner,
      OnboardingStrings.beginnerHint,
    ),
    (
      ExperienceLevel.intermediate,
      OnboardingStrings.intermediate,
      OnboardingStrings.intermediateHint,
    ),
    (
      ExperienceLevel.advanced,
      OnboardingStrings.advanced,
      OnboardingStrings.advancedHint,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // A legacy `novice` value reads as Beginner.
    final current = draft.experienceLevel == ExperienceLevel.novice
        ? ExperienceLevel.beginner
        : draft.experienceLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (level, title, hint) in _levels) ...[
          if (level != _levels.first.$1)
            const SizedBox(height: AppOnboardingTokens.listGap),
          _LevelCard(
            key: ValueKey<String>('onboarding_experience_${level.name}'),
            title: title,
            hint: hint,
            selected: current == level,
            onTap: () => onUpdateDraft(draft.copyWith(experienceLevel: level)),
          ),
        ],
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    super.key,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = context.semanticColors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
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
            padding: const EdgeInsets.all(AppOnboardingTokens.panelPadding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: Container(
                    width: AppOnboardingTokens.radioSize,
                    height: AppOnboardingTokens.radioSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? colors.blueText : colors.line,
                        width: selected
                            ? AppOnboardingTokens.radioSelectedBorder
                            : AppOnboardingTokens.radioBorder,
                      ),
                    ),
                  ),
                ),
                AppWhiteSpace.wRoomy,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.titleMd.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                      AppWhiteSpace.hXs,
                      Text(
                        hint,
                        style: AppTextStyles.bodySm.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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
