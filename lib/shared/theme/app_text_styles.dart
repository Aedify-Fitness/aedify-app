import 'package:flutter/material.dart';
import 'package:aedify/shared/theme/app_spacing.dart';

/// Design system v2 type scale.
///
/// Inter Tight (display, titles, numbers) over Inter (text). Line heights are
/// expressed as Flutter `height` multipliers (`lineHeight / fontSize`), and
/// letter spacing in logical pixels.
class AppTextStyles {
  AppTextStyles._();

  static const String inter = 'Inter';
  static const String interTight = 'InterTight';

  static const List<FontFeature> _tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Display 40/44 — hero numbers such as "142.5 kg".
  static const TextStyle headlineXl = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.displayMd,
    fontWeight: FontWeight.w600,
    height: 44 / 40,
    letterSpacing: -1.2,
    fontFeatures: _tabularFigures,
  );

  /// Large screen title 32/38 — onboarding and first-run headings.
  /// Large stat values on summary tiles (36/40).
  static const TextStyle displayStat = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.statValue,
    fontWeight: FontWeight.w600,
    height: 40 / 36,
    letterSpacing: -0.72,
    fontFeatures: _tabularFigures,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.displaySm,
    fontWeight: FontWeight.w600,
    height: 38 / 32,
    letterSpacing: -0.64,
  );

  /// Tab-root page title 30/36 — Plan, Library, Stats.
  static const TextStyle pageTitle = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.pageTitle,
    fontWeight: FontWeight.w600,
    height: 36 / 30,
    letterSpacing: -0.6,
  );

  /// Title 1 28/34 — screen titles and hero card titles.
  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.xxxl,
    fontWeight: FontWeight.w600,
    height: 34 / 28,
    letterSpacing: -0.56,
  );

  /// Sheet / dialog / app-bar title 22/28.
  /// Screen headings that sit under a greeting line (26/32).
  static const TextStyle headlineSm = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.headlineSm,
    fontWeight: FontWeight.w600,
    height: 32 / 26,
    letterSpacing: -0.52,
  );

  /// Secondary hero titles (24/30).
  static const TextStyle headlineXs = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.xxl,
    fontWeight: FontWeight.w600,
    height: 30 / 24,
    letterSpacing: -0.24,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.titleSm,
    fontWeight: FontWeight.w600,
    height: 28 / 22,
    letterSpacing: -0.22,
  );

  /// Title 2 20/26 — section titles such as "Scheduled today".
  static const TextStyle titleLg = TextStyle(
    fontFamily: interTight,
    fontSize: AppFontSizes.xl,
    fontWeight: FontWeight.w600,
    height: 26 / 20,
    letterSpacing: -0.2,
  );

  /// Headline 17/24 — list-row titles such as "Barbell bench press".
  static const TextStyle titleMd = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.headline,
    fontWeight: FontWeight.w600,
    height: 24 / 17,
    letterSpacing: 0,
  );

  /// Body large 16/24 — screen intro copy.
  static const TextStyle bodyLg = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.md,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    letterSpacing: 0,
  );

  /// Body 15/22 — default reading text.
  static const TextStyle bodyMd = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
    letterSpacing: 0,
  );

  /// Body small 14/20 — supporting text in cards and rows.
  static const TextStyle bodySm = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.sm,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Button label 15/20.
  static const TextStyle labelMd = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.body,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    letterSpacing: 0,
  );

  /// Label 13/18 — metadata such as "Week 3 of 8 · 2 sessions remaining".
  static const TextStyle labelSm = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.label,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    letterSpacing: 0,
  );

  /// Overline 13/18 uppercase-style label used for grouped-list headers.
  /// Compact captions: tab labels, day letters, tile labels (12/16).
  static const TextStyle labelXs = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.xs,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: inter,
    fontSize: AppFontSizes.label,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    letterSpacing: 0.78,
  );
}

/// Design system v2 uses one type scale for both themes. These aliases keep
/// existing dark-mode call sites compiling and visually identical to
/// [AppTextStyles].
class AppTextStylesDark {
  AppTextStylesDark._();

  static const TextStyle headlineXl = AppTextStyles.headlineXl;
  static const TextStyle headlineLg = AppTextStyles.headlineLg;
  static const TextStyle headlineLgMobile = AppTextStyles.headlineLgMobile;
  static const TextStyle headlineMd = AppTextStyles.headlineMd;
  static const TextStyle titleLg = AppTextStyles.titleLg;
  static const TextStyle titleMd = AppTextStyles.titleMd;
  static const TextStyle bodyLg = AppTextStyles.bodyLg;
  static const TextStyle bodyMd = AppTextStyles.bodyMd;
  static const TextStyle bodySm = AppTextStyles.bodySm;
  static const TextStyle labelMd = AppTextStyles.labelMd;
  static const TextStyle labelSm = AppTextStyles.labelSm;
  static const TextStyle overline = AppTextStyles.overline;
}
