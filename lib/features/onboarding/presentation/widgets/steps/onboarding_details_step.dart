import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/sex.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Step 1 · Personal details: name, date of birth, sex, units, height and
/// weight. Only the name is required.
class OnboardingDetailsStep extends StatelessWidget {
  const OnboardingDetailsStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
    this.showIdentity = true,
    this.showBody = true,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  /// Name, date of birth, sex and units (Profile's Edit sheet shows only
  /// these).
  final bool showIdentity;

  /// Height and weight (Profile's Body metrics sheet shows only these).
  final bool showBody;

  static final _earliestBirthDate = DateTime(1925);
  static const _pickerStartAge = 30;

  @override
  Widget build(BuildContext context) {
    final unit = draft.preferredUnits ?? PreferredUnit.metric;
    final stack = OnboardingLayout.largeText(context);
    final dob = _Field(
      label: AppStrings.dateOfBirth,
      child: _DateField(
        value: draft.dateOfBirth,
        onTap: () => _pickDate(context),
      ),
    );
    final sex = _Field(
      label: OnboardingStrings.sex,
      child: _SexSelector(
        value: draft.sex,
        onChanged: (value) => onUpdateDraft(draft.copyWith(sex: value)),
      ),
    );
    final height = _Field(
      label: unit.heightLabel,
      child: OnboardingTextInput(
        key: const ValueKey<String>('onboarding_height'),
        value: OnboardingFormat.heightInput(draft.heightCm, unit),
        hint: unit.heightHint,
        semanticLabel: unit.heightLabel,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: OnboardingFormat.decimalInput,
        onChanged: (text) {
          final parsed = double.tryParse(text);
          onUpdateDraft(
            parsed == null || parsed <= 0
                ? draft.copyWith(clearHeightCm: true)
                : draft.copyWith(heightCm: unit.toCanonicalHeight(parsed)),
          );
        },
      ),
    );
    final weight = _Field(
      label: unit.weightLabel,
      child: OnboardingTextInput(
        key: const ValueKey<String>('onboarding_weight'),
        value: OnboardingFormat.weightInput(draft.bodyweightKg, unit),
        hint: unit.weightHint,
        semanticLabel: unit.weightLabel,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: OnboardingFormat.decimalInput,
        onChanged: (text) {
          final parsed = double.tryParse(text);
          onUpdateDraft(
            parsed == null || parsed <= 0
                ? draft.copyWith(clearBodyweightKg: true)
                : draft.copyWith(bodyweightKg: unit.toCanonicalWeight(parsed)),
          );
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showIdentity) ...[
          _Field(
            label: AppStrings.displayName,
            child: OnboardingTextInput(
              key: const ValueKey<String>('onboarding_display_name'),
              value: draft.displayName ?? '',
              hint: OnboardingStrings.displayNameHint,
              semanticLabel: AppStrings.displayName,
              textCapitalization: TextCapitalization.words,
              onChanged: (text) {
                final trimmed = text.trim();
                onUpdateDraft(
                  trimmed.isEmpty
                      ? draft.copyWith(clearDisplayName: true)
                      : draft.copyWith(displayName: trimmed),
                );
              },
            ),
          ),
          const SizedBox(height: AppOnboardingTokens.fieldGap),
          _Pair(stack: stack, first: dob, second: sex),
          const SizedBox(height: AppOnboardingTokens.fieldGap),
          _Field(
            label: OnboardingStrings.preferredUnits,
            child: _Pair(
              stack: stack,
              gap: AppSpacing.sm,
              first: OnboardingToggleTile(
                key: const ValueKey<String>('onboarding_units_metric'),
                label: OnboardingStrings.metricChoice,
                selected: unit == PreferredUnit.metric,
                style: OnboardingToggleStyle.outline,
                onTap: () => onUpdateDraft(
                  draft.copyWith(preferredUnits: PreferredUnit.metric),
                ),
              ),
              second: OnboardingToggleTile(
                key: const ValueKey<String>('onboarding_units_imperial'),
                label: OnboardingStrings.imperialChoice,
                selected: unit == PreferredUnit.imperial,
                style: OnboardingToggleStyle.outline,
                onTap: () => onUpdateDraft(
                  draft.copyWith(preferredUnits: PreferredUnit.imperial),
                ),
              ),
            ),
          ),
        ],
        if (showIdentity && showBody)
          const SizedBox(height: AppOnboardingTokens.fieldGap),
        if (showBody) _Pair(stack: stack, first: height, second: weight),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: draft.dateOfBirth ?? DateTime(now.year - _pickerStartAge),
      firstDate: _earliestBirthDate,
      lastDate: now,
    );
    if (picked != null) {
      onUpdateDraft(draft.copyWith(dateOfBirth: picked));
    }
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        OnboardingLabel(label),
        const SizedBox(height: AppOnboardingTokens.labelGap),
        child,
      ],
    );
  }
}

/// Two children side by side, or stacked at large text sizes.
class _Pair extends StatelessWidget {
  const _Pair({
    required this.stack,
    required this.first,
    required this.second,
    this.gap = AppSpacing.controlGap,
  });

  final bool stack;
  final Widget first;
  final Widget second;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (stack) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          SizedBox(height: gap),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        SizedBox(width: gap),
        Expanded(child: second),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.value, required this.onTap});

  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final text = value == null
        ? OnboardingStrings.dateOfBirthHint
        : OnboardingFormat.date(value!);
    return Semantics(
      button: true,
      label: AppStrings.dateOfBirth,
      value: value == null ? null : text,
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppOnboardingTokens.fieldRadius),
          side: BorderSide(color: context.semanticColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey<String>('onboarding_date_of_birth'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppOnboardingTokens.fieldHeight,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.roomy,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  text,
                  style: AppTextStyles.bodyLg.copyWith(
                    color: value == null
                        ? scheme.onSurfaceVariant
                        : scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SexSelector extends StatelessWidget {
  const _SexSelector({required this.value, required this.onChanged});

  final Sex? value;
  final ValueChanged<Sex> onChanged;

  static const _options = [
    (Sex.male, AppStrings.sexMale),
    (Sex.female, AppStrings.sexFemale),
    (Sex.notSpecified, AppStrings.sexOther),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: AppOnboardingTokens.fieldHeight,
      ),
      padding: const EdgeInsets.all(AppOnboardingTokens.segmentedPadding),
      decoration: BoxDecoration(
        color: context.semanticColors.surface2,
        borderRadius: BorderRadius.circular(AppOnboardingTokens.fieldRadius),
      ),
      child: OnboardingLayout.largeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (sex, label) in _options)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppOnboardingTokens.textButtonHeight,
                    ),
                    child: _segment(context, sex, label),
                  ),
              ],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (sex, label) in _options)
                    Expanded(child: _segment(context, sex, label)),
                ],
              ),
            ),
    );
  }

  Widget _segment(BuildContext context, Sex sex, String label) {
    final scheme = context.colorScheme;
    final selected = value == sex;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.surfaceContainerLowest : Colors.transparent,
        borderRadius: BorderRadius.circular(
          AppOnboardingTokens.segmentedRadius,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('onboarding_sex_${sex.name}'),
          onTap: () => onChanged(sex),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMd.copyWith(
                  fontSize: AppFontSizes.sm,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
