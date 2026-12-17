import 'package:flutter/material.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';

/// Aedify design system v2 themes (Daylight and Night).
///
/// Both themes are built from the same component rules so light and dark
/// differ only by colour: flat surfaces separated by a 1 px line, pill
/// actions, Aedify blue for the next action, and Ember for streaks, PRs, and
/// destructive actions.
class AppTheme {
  AppTheme._();

  /// Minimum height of primary and secondary filled actions.
  static const double actionHeight = AppSizing.actionHeight;

  /// Minimum touch target for compact controls.
  static const double minTouchTarget = AppSizing.minTouchTarget;

  static final lightTheme = _build(
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AedifyLightColors.primary,
      onPrimary: AedifyLightColors.onPrimary,
      primaryContainer: AedifyLightColors.primaryContainer,
      onPrimaryContainer: AedifyLightColors.onPrimaryContainer,
      primaryFixed: AedifyLightColors.primaryFixed,
      primaryFixedDim: AedifyLightColors.primaryFixedDim,
      onPrimaryFixed: AedifyLightColors.onPrimaryFixed,
      onPrimaryFixedVariant: AedifyLightColors.onPrimaryFixedVariant,
      secondary: AedifyLightColors.secondary,
      onSecondary: AedifyLightColors.onSecondary,
      secondaryContainer: AedifyLightColors.secondaryContainer,
      onSecondaryContainer: AedifyLightColors.onSecondaryContainer,
      secondaryFixed: AedifyLightColors.secondaryFixed,
      secondaryFixedDim: AedifyLightColors.secondaryFixedDim,
      onSecondaryFixed: AedifyLightColors.onSecondaryFixed,
      onSecondaryFixedVariant: AedifyLightColors.onSecondaryFixedVariant,
      tertiary: AedifyLightColors.tertiary,
      onTertiary: AedifyLightColors.onTertiary,
      tertiaryContainer: AedifyLightColors.tertiaryContainer,
      onTertiaryContainer: AedifyLightColors.onTertiaryContainer,
      tertiaryFixed: AedifyLightColors.tertiaryFixed,
      tertiaryFixedDim: AedifyLightColors.tertiaryFixedDim,
      onTertiaryFixed: AedifyLightColors.onTertiaryFixed,
      onTertiaryFixedVariant: AedifyLightColors.onTertiaryFixedVariant,
      error: AedifyLightColors.error,
      onError: AedifyLightColors.onError,
      errorContainer: AedifyLightColors.errorContainer,
      onErrorContainer: AedifyLightColors.onErrorContainer,
      surface: AedifyLightColors.surface,
      onSurface: AedifyLightColors.onSurface,
      surfaceDim: AedifyLightColors.surfaceDim,
      surfaceBright: AedifyLightColors.surfaceBright,
      surfaceContainerLowest: AedifyLightColors.surfaceContainerLowest,
      surfaceContainerLow: AedifyLightColors.surfaceContainerLow,
      surfaceContainer: AedifyLightColors.surfaceContainer,
      surfaceContainerHigh: AedifyLightColors.surfaceContainerHigh,
      surfaceContainerHighest: AedifyLightColors.surfaceContainerHighest,
      onSurfaceVariant: AedifyLightColors.onSurfaceVariant,
      outline: AedifyLightColors.outline,
      outlineVariant: AedifyLightColors.outlineVariant,
      shadow: AedifyLightColors.shadow,
      scrim: AedifyLightColors.scrim,
      inverseSurface: AedifyLightColors.inverseSurface,
      onInverseSurface: AedifyLightColors.inverseOnSurface,
      inversePrimary: AedifyLightColors.inversePrimary,
      surfaceTint: AedifyLightColors.surfaceTint,
    ),
    semantic: AppSemanticColors.light,
  );

  static final darkTheme = _build(
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AedifyDarkColors.primary,
      onPrimary: AedifyDarkColors.onPrimary,
      primaryContainer: AedifyDarkColors.primaryContainer,
      onPrimaryContainer: AedifyDarkColors.onPrimaryContainer,
      primaryFixed: AedifyDarkColors.primaryFixed,
      primaryFixedDim: AedifyDarkColors.primaryFixedDim,
      onPrimaryFixed: AedifyDarkColors.onPrimaryFixed,
      onPrimaryFixedVariant: AedifyDarkColors.onPrimaryFixedVariant,
      secondary: AedifyDarkColors.secondary,
      onSecondary: AedifyDarkColors.onSecondary,
      secondaryContainer: AedifyDarkColors.secondaryContainer,
      onSecondaryContainer: AedifyDarkColors.onSecondaryContainer,
      secondaryFixed: AedifyDarkColors.secondaryFixed,
      secondaryFixedDim: AedifyDarkColors.secondaryFixedDim,
      onSecondaryFixed: AedifyDarkColors.onSecondaryFixed,
      onSecondaryFixedVariant: AedifyDarkColors.onSecondaryFixedVariant,
      tertiary: AedifyDarkColors.tertiary,
      onTertiary: AedifyDarkColors.onTertiary,
      tertiaryContainer: AedifyDarkColors.tertiaryContainer,
      onTertiaryContainer: AedifyDarkColors.onTertiaryContainer,
      tertiaryFixed: AedifyDarkColors.tertiaryFixed,
      tertiaryFixedDim: AedifyDarkColors.tertiaryFixedDim,
      onTertiaryFixed: AedifyDarkColors.onTertiaryFixed,
      onTertiaryFixedVariant: AedifyDarkColors.onTertiaryFixedVariant,
      error: AedifyDarkColors.error,
      onError: AedifyDarkColors.onError,
      errorContainer: AedifyDarkColors.errorContainer,
      onErrorContainer: AedifyDarkColors.onErrorContainer,
      surface: AedifyDarkColors.surface,
      onSurface: AedifyDarkColors.onSurface,
      surfaceDim: AedifyDarkColors.surfaceDim,
      surfaceBright: AedifyDarkColors.surfaceBright,
      surfaceContainerLowest: AedifyDarkColors.surfaceContainerLowest,
      surfaceContainerLow: AedifyDarkColors.surfaceContainerLow,
      surfaceContainer: AedifyDarkColors.surfaceContainer,
      surfaceContainerHigh: AedifyDarkColors.surfaceContainerHigh,
      surfaceContainerHighest: AedifyDarkColors.surfaceContainerHighest,
      onSurfaceVariant: AedifyDarkColors.onSurfaceVariant,
      outline: AedifyDarkColors.outline,
      outlineVariant: AedifyDarkColors.outlineVariant,
      shadow: AedifyDarkColors.shadow,
      scrim: AedifyDarkColors.scrim,
      inverseSurface: AedifyDarkColors.inverseSurface,
      onInverseSurface: AedifyDarkColors.inverseOnSurface,
      inversePrimary: AedifyDarkColors.inversePrimary,
      surfaceTint: AedifyDarkColors.surfaceTint,
    ),
    semantic: AppSemanticColors.dark,
  );

  static ThemeData _build({
    required ColorScheme colorScheme,
    required AppSemanticColors semantic,
  }) {
    final cs = colorScheme;
    const pill = StadiumBorder();
    final lineSide = BorderSide(color: semantic.line);
    final textTheme = _textTheme(cs);
    const actionPadding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    const actionMinSize = Size(actionHeight, actionHeight);
    final buttonText = AppTextStyles.labelMd;

    OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: cs.brightness,
      colorScheme: cs,
      extensions: [semantic],
      fontFamily: AppTextStyles.inter,
      textTheme: textTheme,
      scaffoldBackgroundColor: cs.surface,
      canvasColor: cs.surface,
      dividerColor: semantic.line,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: lineSide,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: semantic.line,
        thickness: AppSizing.divider,
        space: AppSizing.divider,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: actionMinSize,
          padding: actionPadding,
          shape: pill,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: actionMinSize,
          padding: actionPadding,
          shape: pill,
          textStyle: buttonText,
          elevation: 0,
          shadowColor: Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.onSurface,
          minimumSize: actionMinSize,
          padding: actionPadding,
          shape: pill,
          side: lineSide,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.secondary,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.controlGap,
          ),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: cs.onSurface,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: pill,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerLowest,
        hintStyle: AppTextStyles.bodyLg.copyWith(color: cs.onSurfaceVariant),
        labelStyle: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
        floatingLabelStyle: AppTextStyles.bodySm.copyWith(
          color: cs.secondary,
          fontWeight: FontWeight.w600,
        ),
        border: inputBorder(semantic.line),
        enabledBorder: inputBorder(semantic.line),
        focusedBorder: inputBorder(semantic.blueText, width: 2),
        errorBorder: inputBorder(cs.error),
        focusedErrorBorder: inputBorder(cs.error, width: 2),
        disabledBorder: inputBorder(semantic.line),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.inputContentHorizontal,
          vertical: AppSpacing.inputVertical,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: cs.primary)
              : lineSide,
        ),
        backgroundColor: cs.surfaceContainerLowest,
        selectedColor: cs.primary,
        checkmarkColor: cs.onPrimary,
        labelStyle: AppTextStyles.bodySm.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: AppTextStyles.bodySm.copyWith(
          color: cs.onPrimary,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        barrierColor: cs.scrim,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          side: lineSide,
        ),
        titleTextStyle: textTheme.headlineMedium,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: cs.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        modalBackgroundColor: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: cs.scrim,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: semantic.line,
        dragHandleSize: const Size(
          AppSizing.handleWidth,
          AppSizing.handleHeight,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: lineSide,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cs.inverseSurface,
        contentTextStyle: AppTextStyles.bodySm.copyWith(
          color: cs.onInverseSurface,
        ),
        actionTextColor: cs.inversePrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: cs.onSurfaceVariant,
        textColor: cs.onSurface,
        titleTextStyle: AppTextStyles.bodyMd.copyWith(color: cs.onSurface),
        subtitleTextStyle: AppTextStyles.labelSm.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        minVerticalPadding: AppSpacing.controlGap,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cs.onPrimary
              : cs.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cs.primary
              : semantic.surface2,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : semantic.line,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? cs.primary : null,
        ),
        checkColor: WidgetStatePropertyAll(cs.onPrimary),
        side: BorderSide(color: cs.outline, width: AppSizing.controlStroke),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? cs.primary : cs.outline,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: cs.primary,
        linearTrackColor: semantic.surface2,
        circularTrackColor: semantic.surface2,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: cs.primary,
        inactiveTrackColor: semantic.surface2,
        thumbColor: cs.primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: semantic.surface2,
          foregroundColor: cs.onSurfaceVariant,
          selectedBackgroundColor: cs.surfaceContainerLowest,
          selectedForegroundColor: cs.onSurface,
          side: BorderSide(color: semantic.surface2),
          textStyle: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cs.onSurface,
        unselectedLabelColor: cs.onSurfaceVariant,
        indicatorColor: cs.primary,
        dividerColor: semantic.line,
        labelStyle: AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTextStyles.bodySm.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: cs.inverseSurface,
          borderRadius: BorderRadius.circular(AppRadius.tag),
        ),
        textStyle: AppTextStyles.labelSm.copyWith(color: cs.onInverseSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: cs.primary,
        indicatorShape: pill,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? cs.onPrimary
                : cs.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.labelSm.copyWith(
            fontSize: AppFontSizes.xs,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? cs.onSurface
                : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme cs) {
    TextStyle on(TextStyle style) => style.copyWith(color: cs.onSurface);

    return TextTheme(
      displayLarge: on(AppTextStyles.headlineXl),
      displayMedium: on(AppTextStyles.headlineLg),
      displaySmall: on(AppTextStyles.headlineLgMobile),
      headlineLarge: on(AppTextStyles.headlineLg),
      headlineMedium: on(AppTextStyles.headlineMd),
      headlineSmall: on(AppTextStyles.headlineLgMobile),
      titleLarge: on(AppTextStyles.titleLg),
      titleMedium: on(AppTextStyles.titleMd),
      titleSmall: on(
        AppTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600),
      ),
      bodyLarge: on(AppTextStyles.bodyLg),
      bodyMedium: on(AppTextStyles.bodyMd),
      bodySmall: AppTextStyles.bodySm.copyWith(color: cs.onSurfaceVariant),
      labelLarge: on(AppTextStyles.labelMd),
      labelMedium: on(AppTextStyles.labelSm),
      labelSmall: AppTextStyles.labelSm.copyWith(color: cs.onSurfaceVariant),
    );
  }
}
