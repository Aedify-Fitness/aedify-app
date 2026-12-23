import 'package:aedify/features/workout_execution/domain/weight_suggestion.dart';
import 'package:aedify/features/workout_execution/presentation/weight_suggestion_strings.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:aedify/shared/components/app_sheet_panel.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/rpe_load_estimator.dart';
import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// "Why 82.5 kg?" (design `ShWeightSuggestion`): the suggested weight and
/// what the calculation actually used. Returns true to use the weight.
class WeightSuggestionSheet extends StatelessWidget {
  const WeightSuggestionSheet({
    super.key,
    required this.suggestion,
    required this.unit,
    required this.enteredWeightKg,
  });

  final WeightSuggestion suggestion;
  final PreferredUnit unit;

  /// The weight already typed for the set, if any; "Keep" names it.
  final double? enteredWeightKg;

  static Future<bool?> show(
    BuildContext context,
    WeightSuggestionSheet sheet,
  ) => AppSheetPanel.show<bool>(context, sheet);

  static final _day = DateFormat('d MMM');

  String _weight(double kilograms) => WeightFormatter.label(kilograms, unit);

  /// One plate step below the suggestion, or null when that is nothing.
  String? get _lower {
    final step = unit.isImperial
        ? unit.toCanonicalWeight(RpeLoadEstimator.incrementLb)
        : RpeLoadEstimator.incrementKg;
    final lower = suggestion.weightKg - step;
    return lower > 0 ? _weight(lower) : null;
  }

  List<(String, String)> _basis() {
    final reference = suggestion.reference;
    final strength = reference.strengthKg;
    final step = unit.isImperial
        ? '${WeightSuggestionStrings.number(RpeLoadEstimator.incrementLb)} '
              '${unit.weightUnit}'
        : '${WeightSuggestionStrings.number(RpeLoadEstimator.incrementKg)} '
              '${unit.weightUnit}';
    return [
      if (strength != null)
        (
          reference.source == LoadReferenceSource.knownMax
              ? WorkoutSheetStrings.knownMax
              : WorkoutSheetStrings.estimate,
          // An estimate, so one decimal is plenty.
          '${WeightSuggestionStrings.number(unit.toDisplayWeight(strength))} '
              '${unit.weightUnit}',
        ),
      (
        WorkoutSheetStrings.basedOn,
        switch (reference.source) {
          LoadReferenceSource.knownMax => WorkoutSheetStrings.profile,
          LoadReferenceSource.currentWorkout => WorkoutSheetStrings.thisWorkout,
          LoadReferenceSource.history => WorkoutSheetStrings.recentSets(
            suggestion.referenceCount,
          ),
        },
      ),
      if (reference.source != LoadReferenceSource.knownMax &&
          reference.reps != null &&
          reference.rpe != null)
        (
          WorkoutSheetStrings.referenceSet,
          WorkoutSheetStrings.setLine(
            _weight(reference.weightKg),
            reference.reps!,
            WeightSuggestionStrings.number(reference.rpe!),
            reference.source == LoadReferenceSource.history
                ? _day.format(reference.performedAt.toLocal())
                : null,
          ),
        ),
      (WorkoutSheetStrings.roundedTo, WorkoutSheetStrings.plates(step)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final weight = _weight(suggestion.weightKg);
    final display = WeightSuggestionStrings.number(
      unit.toDisplayWeight(suggestion.weightKg),
    );
    final entered = enteredWeightKg;
    final buttonSize = const WidgetStatePropertyAll(
      Size.fromHeight(AppWorkoutSheetTokens.buttonHeight),
    );
    final keep = FilledButton(
      key: const Key('weight_suggestion_keep'),
      style: AppPillButtons.secondary(
        context,
      ).copyWith(minimumSize: buttonSize),
      onPressed: () => context.pop(false),
      child: Text(
        entered == null
            ? WorkoutSheetStrings.notNow
            : WorkoutSheetStrings.keep(_weight(entered)),
        textAlign: TextAlign.center,
      ),
    );
    final use = FilledButton(
      key: const Key('weight_suggestion_use'),
      style: AppPillButtons.primary(context).copyWith(minimumSize: buttonSize),
      onPressed: () => context.pop(true),
      child: Text(WorkoutSheetStrings.use(weight), textAlign: TextAlign.center),
    );
    final stacked =
        MediaQuery.textScalerOf(context).scale(AppFontSizes.body) >
        AppFontSizes.body * AppSegmentedTabsTokens.largeTextScale;
    return AppSheetPanel(
      title: WorkoutSheetStrings.whyTitle(weight),
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: AppSpacing.controlGap,
          runSpacing: AppSpacing.xs,
          children: [
            Text.rich(
              TextSpan(
                text: display,
                children: [
                  TextSpan(
                    text: '\u00a0${unit.weightUnit}',
                    style: AppTextStyles.labelMd.copyWith(
                      fontSize: AppWorkoutSheetTokens.weightUnitFontSize,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              style: AppTextStyles.headlineMd.copyWith(
                fontFamily: AppTextStyles.interTight,
                fontSize: AppWorkoutSheetTokens.weightFontSize,
                height: AppWorkoutSheetTokens.weightLineHeight,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: cs.onSurface,
              ),
            ),
            Text(
              WorkoutSheetStrings.forTarget(
                suggestion.target.reps,
                WeightSuggestionStrings.number(suggestion.target.rpe),
              ),
              style: AppTextStyles.bodySm.copyWith(
                fontSize: AppFontSizes.sm,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
        AppWhiteSpace.hMd,
        Container(
          key: const Key('weight_suggestion_basis'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(
              AppWorkoutSheetTokens.basisRadius,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (label, value)) in _basis().indexed) ...[
                if (index > 0) AppWhiteSpace.hSm,
                _BasisRow(label: label, value: value, stacked: stacked),
              ],
            ],
          ),
        ),
        AppWhiteSpace.hMd,
        Text(
          WorkoutSheetStrings.explanation(_lower),
          style: AppTextStyles.bodySm.copyWith(
            fontSize: AppFontSizes.sm,
            color: cs.onSurfaceVariant,
          ),
        ),
        AppWhiteSpace.hMd,
        if (stacked) ...[
          use,
          AppWhiteSpace.hSm,
          keep,
        ] else
          Row(
            children: [
              Expanded(child: keep),
              const SizedBox(width: AppSpacing.controlGap - AppSpacing.xxs),
              Expanded(child: use),
            ],
          ),
      ],
    );
  }
}

class _BasisRow extends StatelessWidget {
  const _BasisRow({
    required this.label,
    required this.value,
    required this.stacked,
  });
  final String label;
  final String value;

  /// Label above value, for large text.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final labelText = Text(
      label,
      style: AppTextStyles.bodySm.copyWith(
        fontSize: AppFontSizes.sm,
        color: cs.onSurfaceVariant,
      ),
    );
    final valueText = Text(
      value,
      textAlign: stacked ? TextAlign.start : TextAlign.end,
      style: AppTextStyles.labelMd.copyWith(
        fontSize: AppFontSizes.sm,
        color: cs.onSurface,
      ),
    );
    return MergeSemantics(
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labelText, valueText],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelText,
                AppWhiteSpace.wMd,
                Expanded(child: valueText),
              ],
            ),
    );
  }
}
