import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Step 4 · Schedule: training days (required) and session length.
class OnboardingScheduleStep extends StatelessWidget {
  const OnboardingScheduleStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  /// Session length applied when days are picked before a length.
  static const int defaultMinutes = 60;
  static const quickMinutes = [30, 45, 60, 90];
  static const _maxMinutes = 300;

  @override
  Widget build(BuildContext context) {
    final minutes = draft.targetSessionLengthMinutes;
    final isCustom = minutes != null && !quickMinutes.contains(minutes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingCard(
          radius: AppOnboardingTokens.panelRadius,
          padding: AppOnboardingTokens.panelPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  const OnboardingLabel(
                    OnboardingStrings.trainingDays,
                    size: AppFontSizes.body,
                  ),
                  Text(
                    OnboardingStrings.dayCount(draft.trainingDays.length),
                    key: const ValueKey<String>('onboarding_day_count'),
                    style: AppTextStyles.labelMd.copyWith(
                      fontFamily: AppTextStyles.interTight,
                      color: context.semanticColors.blueText,
                    ),
                  ),
                ],
              ),
              AppWhiteSpace.hRoomy,
              Row(
                children: [
                  for (final day in TrainingDay.values) ...[
                    if (day != TrainingDay.monday)
                      const SizedBox(width: AppOnboardingTokens.dayGap),
                    Expanded(
                      child: OnboardingToggleTile(
                        key: ValueKey<String>('onboarding_day_${day.name}'),
                        label: OnboardingStrings.dayLetters[day.index],
                        semanticLabel: day.fullDisplayLabel,
                        selected: draft.trainingDays.contains(day),
                        style: OnboardingToggleStyle.accent,
                        height: AppOnboardingTokens.dayHeight,
                        textStyle: AppTextStyles.labelMd.copyWith(
                          fontSize: AppFontSizes.sm,
                        ),
                        onTap: () => _toggleDay(day),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppOnboardingTokens.sectionGap),
        OnboardingCard(
          radius: AppOnboardingTokens.panelRadius,
          padding: AppOnboardingTokens.panelPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const OnboardingLabel(
                OnboardingStrings.sessionLength,
                size: AppFontSizes.body,
              ),
              AppWhiteSpace.hXxs,
              Text(
                OnboardingStrings.sessionLengthHint,
                style: AppTextStyles.labelSm.copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              AppWhiteSpace.hRoomy,
              Row(
                children: [
                  for (final quick in quickMinutes) ...[
                    if (quick != quickMinutes.first) AppWhiteSpace.wSm,
                    Expanded(
                      child: OnboardingToggleTile(
                        key: ValueKey<String>('onboarding_length_$quick'),
                        label: OnboardingStrings.minutesShort(quick),
                        selected: minutes == quick,
                        style: OnboardingToggleStyle.ink,
                        height: AppOnboardingTokens.dayHeight,
                        textStyle: AppTextStyles.labelMd.copyWith(
                          fontFamily: AppTextStyles.interTight,
                        ),
                        onTap: () => onUpdateDraft(
                          draft.copyWith(targetSessionLengthMinutes: quick),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              AppWhiteSpace.hRoomy,
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.compact,
                runSpacing: AppSpacing.sm,
                children: [
                  _muted(context, OnboardingStrings.custom),
                  SizedBox(
                    width: AppOnboardingTokens.customFieldWidth,
                    child: OnboardingTextInput(
                      key: const ValueKey<String>('onboarding_length_custom'),
                      value: isCustom ? '$minutes' : '',
                      hint: OnboardingStrings.customHint,
                      semanticLabel: OnboardingStrings.custom,
                      height: AppOnboardingTokens.customFieldHeight,
                      radius: AppOnboardingTokens.customFieldRadius,
                      fillColor: context.colorScheme.surface,
                      keyboardType: TextInputType.number,
                      inputFormatters: OnboardingFormat.integerInput,
                      style: AppTextStyles.bodyMd.copyWith(
                        color: context.colorScheme.onSurface,
                      ),
                      onChanged: _setCustomMinutes,
                    ),
                  ),
                  _muted(context, OnboardingStrings.minutes),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _muted(BuildContext context, String text) => Text(
    text,
    style: AppTextStyles.bodySm.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    ),
  );

  void _toggleDay(TrainingDay day) {
    final updated = List<TrainingDay>.of(draft.trainingDays);
    if (!updated.remove(day)) updated.add(day);
    updated.sort((a, b) => a.index.compareTo(b.index));
    onUpdateDraft(
      draft.copyWith(
        trainingDays: updated,
        trainingDaysPerWeek: updated.length,
        targetSessionLengthMinutes:
            draft.targetSessionLengthMinutes ?? defaultMinutes,
      ),
    );
  }

  void _setCustomMinutes(String text) {
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0) return;
    onUpdateDraft(
      draft.copyWith(
        targetSessionLengthMinutes: parsed > _maxMinutes ? _maxMinutes : parsed,
      ),
    );
  }
}
