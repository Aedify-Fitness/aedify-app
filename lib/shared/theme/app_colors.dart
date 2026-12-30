import 'package:flutter/material.dart';

/// Raw Aedify design system v2 tokens ("Calm by default. Bright when it
/// counts."), exactly as defined in `DESIGN.md`.
///
/// Prefer `Theme.of(context).colorScheme` roles or [AppSemanticColors] in
/// widgets. These raw tokens exist so the theme, `DESIGN.md`, and tests share
/// one source of truth.
abstract final class AedifyPaletteLight {
  static const background = Color(0xFFF6F7F9);
  static const surface = Color(0xFFFFFFFF);
  static const surface2 = Color(0xFFEDF0F4);
  static const line = Color(0xFFE1E5EC);
  static const ink = Color(0xFF0B1B3A);
  static const ink2 = Color(0xFF56607A);
  static const blue = Color(0xFF1F5BFF);
  static const onBlue = Color(0xFFFFFFFF);
  static const blueText = Color(0xFF1C4FE6);
  static const ember = Color(0xFFB23F0E);
  static const emberSoft = Color(0xFFFDEBE2);
  static const iris = Color(0xFF5B3FD6);
  static const irisSoft = Color(0xFFEEEAFF);

  /// Modal barrier colour used behind dialogs and sheets.
  static const scrim = Color(0x80060C1A);
}

/// Night palette for design system v2: deep navy, never pure black.
abstract final class AedifyPaletteDark {
  static const background = Color(0xFF0A0F1A);
  static const surface = Color(0xFF121A29);
  static const surface2 = Color(0xFF1B2436);
  static const line = Color(0xFF243049);
  static const ink = Color(0xFFEEF2F8);
  static const ink2 = Color(0xFF9AA6BC);
  static const blue = Color(0xFF4C8DFF);
  static const onBlue = Color(0xFF06122B);
  static const blueText = Color(0xFF7FB0FF);
  static const ember = Color(0xFFFF8A5B);
  static const emberSoft = Color(0xFF3A2219);
  static const iris = Color(0xFFB3A3FF);
  static const irisSoft = Color(0xFF251E45);

  /// Modal barrier colour used behind dialogs and sheets.
  static const scrim = Color(0x80060C1A);
}

/// Material 3 role mapping for the Daylight theme.
///
/// Role conventions (shared with [AedifyDarkColors]):
/// - `primary` is the Aedify blue action fill.
/// - `secondary` is Aedify blue for text and icons; `secondaryContainer` is
///   the blue fill used by light-mode selected states.
/// - `primaryContainer` is the high-emphasis hero surface in light mode and
///   the blue fill in dark mode (existing widgets branch on brightness).
/// - `tertiary` / `error` are Ember (streaks, PRs, destructive actions).
/// - `surface` is the screen background; `surfaceContainerLowest` is the
///   card surface; `surfaceContainerLow` is Surface 2; higher containers are
///   progressively stronger tonal fills.
/// - `outlineVariant` is the 1 px Line used to separate cards.
abstract final class AedifyLightColors {
  static const seedColor = AedifyPaletteLight.blue;
  static const surface = AedifyPaletteLight.background;
  static const surfaceDim = Color(0xFFD9DEE6);
  static const surfaceBright = AedifyPaletteLight.surface;
  static const surfaceContainerLowest = AedifyPaletteLight.surface;
  static const surfaceContainerLow = AedifyPaletteLight.surface2;
  static const surfaceContainer = Color(0xFFE6EAF0);
  static const surfaceContainerHigh = Color(0xFFDEE3EA);
  static const surfaceContainerHighest = Color(0xFFD3DAE4);
  static const onSurface = AedifyPaletteLight.ink;
  static const onSurfaceVariant = AedifyPaletteLight.ink2;
  static const inverseSurface = AedifyPaletteLight.ink;
  static const inverseOnSurface = AedifyPaletteLight.background;
  static const outline = Color(0xFF7C869B);
  static const outlineVariant = AedifyPaletteLight.line;
  static const surfaceTint = Color(0x00000000);
  static const primary = AedifyPaletteLight.blue;
  static const onPrimary = AedifyPaletteLight.onBlue;
  static const primaryContainer = AedifyPaletteLight.ink;
  static const onPrimaryContainer = AedifyPaletteLight.background;
  static const inversePrimary = AedifyPaletteDark.blueText;
  static const secondary = AedifyPaletteLight.blueText;
  static const onSecondary = AedifyPaletteLight.onBlue;
  static const secondaryContainer = AedifyPaletteLight.blue;
  static const onSecondaryContainer = AedifyPaletteLight.onBlue;
  static const tertiary = AedifyPaletteLight.ember;
  static const onTertiary = AedifyPaletteLight.surface;
  static const tertiaryContainer = AedifyPaletteLight.emberSoft;
  static const onTertiaryContainer = AedifyPaletteLight.ember;
  static const error = AedifyPaletteLight.ember;
  static const onError = AedifyPaletteLight.surface;
  static const errorContainer = AedifyPaletteLight.emberSoft;
  static const onErrorContainer = AedifyPaletteLight.ember;
  static const primaryFixed = Color(0xFFDCE6FF);
  static const primaryFixedDim = Color(0xFFB9CCFF);
  static const onPrimaryFixed = AedifyPaletteLight.ink;
  static const onPrimaryFixedVariant = AedifyPaletteLight.blueText;
  static const secondaryFixed = Color(0xFFDCE6FF);
  static const secondaryFixedDim = Color(0xFFB9CCFF);
  static const onSecondaryFixed = AedifyPaletteLight.ink;
  static const onSecondaryFixedVariant = AedifyPaletteLight.blueText;
  static const tertiaryFixed = AedifyPaletteLight.irisSoft;
  static const tertiaryFixedDim = Color(0xFFD6CEFF);
  static const onTertiaryFixed = AedifyPaletteLight.ink;
  static const onTertiaryFixedVariant = AedifyPaletteLight.iris;
  static const shadow = Color(0xFF000000);
  static const scrim = AedifyPaletteLight.scrim;
  static const background = AedifyPaletteLight.background;
  static const onBackground = AedifyPaletteLight.ink;
  static const surfaceVariant = AedifyPaletteLight.surface2;
  static const errorSurface = Color(0x1AB23F0E);
  static const handleBarColor = AedifyPaletteLight.line;
  static const surfaceVariantFaded = Color(0x6656607A);
  static const secondaryBorder = Color(0x401C4FE6);

  // Difficulty badge colors — approved semantic exceptions outside the
  // core palette (green/orange tiers are intentional).
  static const difficultyNoviceBg = AedifyPaletteLight.surface2;
  static const difficultyNoviceText = AedifyPaletteLight.ink2;
  static const difficultyBeginnerBg = Color(0xFFE8F5E9);
  static const difficultyBeginnerText = Color(0xFF2E7D32);
  static const difficultyIntermediateBg = Color(0xFFFFF3E0);
  static const difficultyIntermediateText = Color(0xFFA14E00);
  static const difficultyAdvancedBg = AedifyPaletteLight.emberSoft;
  static const difficultyAdvancedText = AedifyPaletteLight.ember;
}

/// Material 3 role mapping for the Night theme. See [AedifyLightColors] for
/// the shared role conventions.
abstract final class AedifyDarkColors {
  static const surface = AedifyPaletteDark.background;
  static const surfaceDim = AedifyPaletteDark.background;
  static const surfaceBright = Color(0xFF2D3952);
  static const surfaceContainerLowest = AedifyPaletteDark.surface;
  static const surfaceContainerLow = AedifyPaletteDark.surface2;
  static const surfaceContainer = Color(0xFF202A3E);
  static const surfaceContainerHigh = Color(0xFF263149);
  static const surfaceContainerHighest = Color(0xFF2D3952);
  static const onSurface = AedifyPaletteDark.ink;
  static const onSurfaceVariant = AedifyPaletteDark.ink2;
  static const inverseSurface = AedifyPaletteDark.ink;
  static const inverseOnSurface = AedifyPaletteDark.background;
  static const outline = Color(0xFF6B7894);
  static const outlineVariant = AedifyPaletteDark.line;
  static const surfaceTint = Color(0x00000000);
  static const primary = AedifyPaletteDark.blue;
  static const onPrimary = AedifyPaletteDark.onBlue;
  static const primaryContainer = AedifyPaletteDark.blue;
  static const onPrimaryContainer = AedifyPaletteDark.onBlue;
  static const inversePrimary = AedifyPaletteLight.blueText;
  static const secondary = AedifyPaletteDark.blueText;
  static const onSecondary = AedifyPaletteDark.onBlue;
  static const secondaryContainer = AedifyPaletteDark.surface2;
  static const onSecondaryContainer = AedifyPaletteDark.blueText;
  static const tertiary = AedifyPaletteDark.ember;
  static const onTertiary = AedifyPaletteDark.surface;
  static const tertiaryContainer = AedifyPaletteDark.emberSoft;
  static const onTertiaryContainer = AedifyPaletteDark.ember;
  static const error = AedifyPaletteDark.ember;
  static const onError = AedifyPaletteDark.surface;
  static const errorContainer = AedifyPaletteDark.emberSoft;
  static const onErrorContainer = AedifyPaletteDark.ember;
  static const primaryFixed = Color(0xFFDCE6FF);
  static const primaryFixedDim = AedifyPaletteDark.blueText;
  static const onPrimaryFixed = AedifyPaletteDark.onBlue;
  static const onPrimaryFixedVariant = Color(0xFF173E9E);
  static const secondaryFixed = Color(0xFFDCE6FF);
  static const secondaryFixedDim = AedifyPaletteDark.blueText;
  static const onSecondaryFixed = AedifyPaletteDark.onBlue;
  static const onSecondaryFixedVariant = Color(0xFF173E9E);
  static const tertiaryFixed = AedifyPaletteDark.irisSoft;
  static const tertiaryFixedDim = AedifyPaletteDark.iris;
  static const onTertiaryFixed = AedifyPaletteDark.ink;
  static const onTertiaryFixedVariant = AedifyPaletteDark.iris;
  static const shadow = Color(0xFF000000);
  static const scrim = AedifyPaletteDark.scrim;
  static const background = AedifyPaletteDark.background;
  static const onBackground = AedifyPaletteDark.ink;
  static const surfaceVariant = AedifyPaletteDark.surface2;
  static const errorSurface = Color(0x1AFF8A5B);
  static const handleBarColor = AedifyPaletteDark.line;
  static const surfaceVariantFaded = Color(0x669AA6BC);
  static const primaryContainerSelected = Color(0x4D4C8DFF);
  static const secondaryBorder = Color(0x407FB0FF);

  // Difficulty badge colors — approved semantic exceptions outside the
  // core palette (green/orange tiers are intentional).
  static const difficultyNoviceBg = AedifyPaletteDark.surface2;
  static const difficultyNoviceText = AedifyPaletteDark.ink2;
  static const difficultyBeginnerBg = Color(0xFF1B3D1B);
  static const difficultyBeginnerText = Color(0xFF81C784);
  static const difficultyIntermediateBg = Color(0xFF3D2E1B);
  static const difficultyIntermediateText = Color(0xFFFFB74D);
  static const difficultyAdvancedBg = AedifyPaletteDark.emberSoft;
  static const difficultyAdvancedText = AedifyPaletteDark.ember;
}

/// Design system v2 roles that Material's [ColorScheme] cannot express
/// directly. Read with `context.semanticColors`.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.surface2,
    required this.line,
    required this.blueText,
    required this.ember,
    required this.emberSoft,
    required this.iris,
    required this.irisSoft,
    required this.hero,
    required this.onHero,
  });

  /// Secondary fill: back buttons, secondary actions, segmented tracks.
  final Color surface2;

  /// 1 px separator for cards, inputs, and rows. Never use shadows instead.
  final Color line;

  /// Aedify blue for text, icons, and progress marks.
  final Color blueText;

  /// Streaks, PRs, and destructive actions.
  final Color ember;

  /// Ember tinted surface for alerts and PR tags.
  final Color emberSoft;

  /// Second data series and planning states (deloads, "Soon").
  final Color iris;

  /// Iris tinted surface for planning tags.
  final Color irisSoft;

  /// High-emphasis hero card fill (the "Scheduled today" card).
  final Color hero;

  /// Foreground on [hero].
  final Color onHero;

  static const light = AppSemanticColors(
    surface2: AedifyPaletteLight.surface2,
    line: AedifyPaletteLight.line,
    blueText: AedifyPaletteLight.blueText,
    ember: AedifyPaletteLight.ember,
    emberSoft: AedifyPaletteLight.emberSoft,
    iris: AedifyPaletteLight.iris,
    irisSoft: AedifyPaletteLight.irisSoft,
    hero: AedifyPaletteLight.ink,
    onHero: AedifyPaletteLight.background,
  );

  static const dark = AppSemanticColors(
    surface2: AedifyPaletteDark.surface2,
    line: AedifyPaletteDark.line,
    blueText: AedifyPaletteDark.blueText,
    ember: AedifyPaletteDark.ember,
    emberSoft: AedifyPaletteDark.emberSoft,
    iris: AedifyPaletteDark.iris,
    irisSoft: AedifyPaletteDark.irisSoft,
    hero: AedifyPaletteDark.ink,
    onHero: AedifyPaletteDark.background,
  );

  @override
  AppSemanticColors copyWith({
    Color? surface2,
    Color? line,
    Color? blueText,
    Color? ember,
    Color? emberSoft,
    Color? iris,
    Color? irisSoft,
    Color? hero,
    Color? onHero,
  }) {
    return AppSemanticColors(
      surface2: surface2 ?? this.surface2,
      line: line ?? this.line,
      blueText: blueText ?? this.blueText,
      ember: ember ?? this.ember,
      emberSoft: emberSoft ?? this.emberSoft,
      iris: iris ?? this.iris,
      irisSoft: irisSoft ?? this.irisSoft,
      hero: hero ?? this.hero,
      onHero: onHero ?? this.onHero,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      surface2: Color.lerp(surface2, other.surface2, t)!,
      line: Color.lerp(line, other.line, t)!,
      blueText: Color.lerp(blueText, other.blueText, t)!,
      ember: Color.lerp(ember, other.ember, t)!,
      emberSoft: Color.lerp(emberSoft, other.emberSoft, t)!,
      iris: Color.lerp(iris, other.iris, t)!,
      irisSoft: Color.lerp(irisSoft, other.irisSoft, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
    );
  }
}
