import 'package:aedify/shared/theme/app_colors.dart';
import 'package:flutter/material.dart';

extension ThemeX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Design system v2 roles outside [ColorScheme] (Ember, Iris, Line, ...).
  /// Falls back to the brightness-matched defaults when a theme without the
  /// extension is in scope (for example in isolated widget tests).
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppSemanticColors.dark
          : AppSemanticColors.light);
}
