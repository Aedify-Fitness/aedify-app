import 'package:aedify/shared/theme/app_durations.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';

/// Shared visual roles for the custom exercise form and its controls.
abstract final class CustomExerciseEditorStyle {
  static bool _isDark(BuildContext context) =>
      context.theme.brightness == Brightness.dark;

  static TextStyle heading(BuildContext context) =>
      (_isDark(context)
              ? AppTextStylesDark.headlineMd
              : AppTextStyles.headlineMd)
          .copyWith(color: context.colorScheme.onSurface);

  static TextStyle body(BuildContext context) =>
      (_isDark(context) ? AppTextStylesDark.bodyMd : AppTextStyles.bodyMd)
          .copyWith(color: context.colorScheme.onSurface);

  static TextStyle label(BuildContext context) =>
      (_isDark(context) ? AppTextStylesDark.labelMd : AppTextStyles.labelMd)
          .copyWith(color: context.colorScheme.onSurface);

  static Color accent(BuildContext context) => _isDark(context)
      ? context.colorScheme.primary
      : context.colorScheme.secondary;

  static Duration motionDuration(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context)
      ? Duration.zero
      : AppDurations.formFocus;
}
