import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:flutter/material.dart';

/// Footer for the Filters sheet and the add-exercise picker: a secondary
/// button beside a wide primary one, stacked full width when text is large
/// so neither label breaks mid-word.
class ExerciseSheetActions extends StatelessWidget {
  const ExerciseSheetActions({
    super.key,
    required this.secondary,
    required this.primary,
  });

  final Widget secondary;
  final Widget primary;

  static bool largeText(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(AppFontSizes.sm) >
      AppFontSizes.sm * AppLibraryTokens.largeTextBreakpoint;

  @override
  Widget build(BuildContext context) {
    if (largeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [primary, AppWhiteSpace.hSm, secondary],
      );
    }
    return Row(
      children: [
        secondary,
        const SizedBox(width: AppSpacing.compact),
        Expanded(child: primary),
      ],
    );
  }
}
