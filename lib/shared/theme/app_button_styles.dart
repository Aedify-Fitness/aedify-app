import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Action roles from DESIGN.md (design system v2), shared across feature
/// surfaces. Aedify blue fills the next action; Surface 2 fills secondary
/// actions such as "View details" or "Cancel".
abstract final class AppButtonStyles {
  static Color primaryBackground(BuildContext context) =>
      context.colorScheme.primary;

  static Color primaryForeground(BuildContext context) =>
      context.colorScheme.onPrimary;

  static ButtonStyle primary(
    BuildContext context, {
    required double minimumHeight,
  }) => FilledButton.styleFrom(
    backgroundColor: primaryBackground(context),
    foregroundColor: primaryForeground(context),
    minimumSize: Size.fromHeight(minimumHeight),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.buttonVertical,
    ),
    shape: const StadiumBorder(),
    textStyle: AppTextStyles.labelMd.copyWith(inherit: false),
  );

  /// Tonal secondary pill on Surface 2 with ink text.
  static ButtonStyle secondary(
    BuildContext context, {
    required double minimumHeight,
  }) => FilledButton.styleFrom(
    backgroundColor: context.semanticColors.surface2,
    foregroundColor: context.colorScheme.onSurface,
    minimumSize: Size.fromHeight(minimumHeight),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.buttonVertical,
    ),
    shape: const StadiumBorder(),
    textStyle: AppTextStyles.labelMd.copyWith(inherit: false),
  );

  /// Ember pill for destructive confirmations ("Delete program").
  static ButtonStyle destructive(
    BuildContext context, {
    required double minimumHeight,
  }) => FilledButton.styleFrom(
    backgroundColor: context.colorScheme.error,
    foregroundColor: context.colorScheme.onError,
    minimumSize: Size.fromHeight(minimumHeight),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.buttonVertical,
    ),
    shape: const StadiumBorder(),
    textStyle: AppTextStyles.labelMd.copyWith(inherit: false),
  );
}
