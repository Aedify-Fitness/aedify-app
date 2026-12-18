import 'package:aedify/features/onboarding/application/onboarding_state.dart';
import 'package:aedify/features/onboarding/onboarding_strings.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_format.dart';
import 'package:aedify/features/onboarding/presentation/widgets/onboarding_parts.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// The three baseline lifts captured during onboarding.
enum OnboardingLift { bench, squat, deadlift }

/// Step 7 · Max lifts: optional bench, squat and deadlift 1RMs, entered in
/// the preferred unit and stored in kg.
class OnboardingMaxLiftsStep extends StatelessWidget {
  const OnboardingMaxLiftsStep({
    super.key,
    required this.draft,
    required this.onUpdateDraft,
  });

  final OnboardingDraft draft;
  final ValueChanged<OnboardingDraft> onUpdateDraft;

  /// [draft] with all three lifts cleared ("I don't know mine yet").
  static OnboardingDraft cleared(OnboardingDraft draft) => draft.copyWith(
    clearBench1RmKg: true,
    clearSquat1RmKg: true,
    clearDeadlift1RmKg: true,
  );

  @override
  Widget build(BuildContext context) {
    final unit = draft.preferredUnits ?? PreferredUnit.metric;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final lift in OnboardingLift.values) ...[
          if (lift != OnboardingLift.bench)
            const SizedBox(height: AppOnboardingTokens.listGap),
          _LiftCard(
            key: ValueKey<String>('onboarding_lift_${lift.name}'),
            title: _title(lift),
            exercise: _exercise(lift),
            unit: unit,
            value: OnboardingFormat.weightInput(_valueOf(lift), unit),
            onChanged: (text) {
              final parsed = double.tryParse(text);
              final kg = parsed == null || parsed <= 0
                  ? null
                  : unit.toCanonicalWeight(parsed);
              onUpdateDraft(_withLift(lift, kg));
            },
          ),
        ],
        const SizedBox(height: AppOnboardingTokens.sectionGap),
        Text(
          OnboardingStrings.maxLiftsNote,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  double? _valueOf(OnboardingLift lift) => switch (lift) {
    OnboardingLift.bench => draft.bench1RmKg,
    OnboardingLift.squat => draft.squat1RmKg,
    OnboardingLift.deadlift => draft.deadlift1RmKg,
  };

  OnboardingDraft _withLift(OnboardingLift lift, double? kg) => switch (lift) {
    OnboardingLift.bench =>
      kg == null
          ? draft.copyWith(clearBench1RmKg: true)
          : draft.copyWith(bench1RmKg: kg),
    OnboardingLift.squat =>
      kg == null
          ? draft.copyWith(clearSquat1RmKg: true)
          : draft.copyWith(squat1RmKg: kg),
    OnboardingLift.deadlift =>
      kg == null
          ? draft.copyWith(clearDeadlift1RmKg: true)
          : draft.copyWith(deadlift1RmKg: kg),
  };

  static String _title(OnboardingLift lift) => switch (lift) {
    OnboardingLift.bench => OnboardingStrings.bench1Rm,
    OnboardingLift.squat => OnboardingStrings.squat1Rm,
    OnboardingLift.deadlift => OnboardingStrings.deadlift1Rm,
  };

  static String _exercise(OnboardingLift lift) => switch (lift) {
    OnboardingLift.bench => OnboardingStrings.benchExercise,
    OnboardingLift.squat => OnboardingStrings.squatExercise,
    OnboardingLift.deadlift => OnboardingStrings.deadliftExercise,
  };
}

class _LiftCard extends StatelessWidget {
  const _LiftCard({
    super.key,
    required this.title,
    required this.exercise,
    required this.unit,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String exercise;
  final PreferredUnit unit;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: AppTextStyles.labelMd.copyWith(
            fontSize: AppFontSizes.md,
            color: scheme.onSurface,
          ),
        ),
        AppWhiteSpace.hXxs,
        Text(
          exercise,
          style: AppTextStyles.labelSm.copyWith(
            fontWeight: FontWeight.w400,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    final input = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: AppOnboardingTokens.liftFieldWidth,
          child: OnboardingTextInput(
            value: value,
            hint: OnboardingStrings.liftPlaceholder,
            semanticLabel: title,
            height: AppOnboardingTokens.liftFieldHeight,
            radius: AppOnboardingTokens.customFieldRadius,
            fillColor: scheme.surface,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: OnboardingFormat.decimalInput,
            style: AppTextStyles.labelMd.copyWith(
              fontFamily: AppTextStyles.interTight,
              fontSize: AppFontSizes.lg,
              color: scheme.onSurface,
            ),
            onChanged: onChanged,
          ),
        ),
        AppWhiteSpace.wSnug,
        Text(
          unit.weightUnit,
          style: AppTextStyles.bodySm.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
    return OnboardingCard(
      child: OnboardingLayout.largeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labels, AppWhiteSpace.hControlGap, input],
            )
          : Row(
              children: [
                Expanded(child: labels),
                AppWhiteSpace.wControlGap,
                input,
              ],
            ),
    );
  }
}
