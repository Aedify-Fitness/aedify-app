import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:aedify/shared/theme/app_spacing.dart';
import 'package:aedify/shared/theme/app_text_styles.dart';
import 'package:aedify/shared/theme/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('Design system v2 colour roles', () {
    test('Daylight maps the v2 palette onto Material roles', () {
      final cs = AppTheme.lightTheme.colorScheme;
      expect(cs.brightness, Brightness.light);
      expect(cs.surface, const Color(0xFFF6F7F9));
      expect(cs.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(cs.surfaceContainerLow, const Color(0xFFEDF0F4));
      expect(cs.outlineVariant, const Color(0xFFE1E5EC));
      expect(cs.onSurface, const Color(0xFF0B1B3A));
      expect(cs.onSurfaceVariant, const Color(0xFF56607A));
      expect(cs.primary, const Color(0xFF1F5BFF));
      expect(cs.secondary, const Color(0xFF1C4FE6));
      expect(cs.error, const Color(0xFFB23F0E));
      expect(cs.tertiaryContainer, const Color(0xFFFDEBE2));
      expect(
        AppTheme.lightTheme.scaffoldBackgroundColor,
        const Color(0xFFF6F7F9),
      );
    });

    test('Night maps the v2 palette onto Material roles', () {
      final cs = AppTheme.darkTheme.colorScheme;
      expect(cs.brightness, Brightness.dark);
      expect(cs.surface, const Color(0xFF0A0F1A));
      expect(cs.surfaceContainerLowest, const Color(0xFF121A29));
      expect(cs.surfaceContainerLow, const Color(0xFF1B2436));
      expect(cs.outlineVariant, const Color(0xFF243049));
      expect(cs.onSurface, const Color(0xFFEEF2F8));
      expect(cs.onSurfaceVariant, const Color(0xFF9AA6BC));
      expect(cs.primary, const Color(0xFF4C8DFF));
      expect(cs.onPrimary, const Color(0xFF06122B));
      expect(cs.secondary, const Color(0xFF7FB0FF));
      expect(cs.error, const Color(0xFFFF8A5B));
    });

    test('semantic extension exposes Ember, Iris, Line and hero roles', () {
      final light = AppTheme.lightTheme.extension<AppSemanticColors>()!;
      final dark = AppTheme.darkTheme.extension<AppSemanticColors>()!;
      expect(light.ember, AedifyPaletteLight.ember);
      expect(light.iris, AedifyPaletteLight.iris);
      expect(light.line, AedifyPaletteLight.line);
      expect(light.hero, AedifyPaletteLight.ink);
      expect(dark.emberSoft, AedifyPaletteDark.emberSoft);
      expect(dark.irisSoft, AedifyPaletteDark.irisSoft);
      expect(dark.surface2, AedifyPaletteDark.surface2);
      expect(light.lerp(dark, 1).ember, dark.ember);
    });

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final mode = theme.brightness.name;
      test('text pairs meet 4.5:1 in $mode', () {
        final cs = theme.colorScheme;
        final s = theme.extension<AppSemanticColors>()!;
        final pairs = <(Color, Color)>[
          (cs.onSurface, cs.surface),
          (cs.onSurface, cs.surfaceContainerLowest),
          (cs.onSurfaceVariant, cs.surface),
          (cs.onSurfaceVariant, s.surface2),
          (cs.onPrimary, cs.primary),
          (cs.secondary, cs.surface),
          (cs.secondary, cs.surfaceContainerLowest),
          (cs.onError, cs.error),
          (s.ember, s.emberSoft),
          (s.iris, s.irisSoft),
          (s.onHero, s.hero),
        ];
        for (final (fg, bg) in pairs) {
          expect(
            _contrast(fg, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$fg on $bg',
          );
        }
      });
    }
  });

  group('Design system v2 type, shape and components', () {
    test('type scale uses Inter Tight for display and Inter for text', () {
      expect(AppTextStyles.headlineXl.fontFamily, AppTextStyles.interTight);
      expect(AppTextStyles.headlineXl.fontSize, 40);
      expect(AppTextStyles.headlineLgMobile.fontSize, 28);
      expect(AppTextStyles.titleLg.fontSize, 20);
      expect(AppTextStyles.titleMd.fontFamily, AppTextStyles.inter);
      expect(AppTextStyles.titleMd.fontSize, 17);
      expect(AppTextStyles.bodyMd.fontSize, 15);
      expect(AppTextStyles.labelSm.fontSize, 13);
      expect(AppTextStylesDark.bodyMd, AppTextStyles.bodyMd);
    });

    test('radii follow 8 tag · 12 input · 20 card · 28 sheet', () {
      expect(AppRadius.tag, 8);
      expect(AppRadius.input, 12);
      expect(AppRadius.card, 20);
      expect(AppRadius.sheet, 28);
      expect(AppSpacing.marginMobile, 20);
    });

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final mode = theme.brightness.name;
      test('cards are flat with a 1 px line in $mode', () {
        final card = theme.cardTheme;
        expect(card.elevation, 0);
        expect(card.color, theme.colorScheme.surfaceContainerLowest);
        final shape = card.shape! as RoundedRectangleBorder;
        expect(shape.borderRadius, BorderRadius.circular(AppRadius.card));
        expect(shape.side.color, theme.colorScheme.outlineVariant);
      });

      test('primary actions are 52 px blue pills in $mode', () {
        final style = theme.filledButtonTheme.style!;
        expect(
          style.backgroundColor!.resolve(<WidgetState>{}),
          theme.colorScheme.primary,
        );
        expect(
          style.minimumSize!.resolve(<WidgetState>{})!.height,
          AppTheme.actionHeight,
        );
        expect(style.shape!.resolve(<WidgetState>{}), isA<StadiumBorder>());
      });

      test('sheets and dialogs use the 28 px sheet radius in $mode', () {
        final dialog = theme.dialogTheme.shape! as RoundedRectangleBorder;
        expect(dialog.borderRadius, BorderRadius.circular(AppRadius.sheet));
        final sheet = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
        expect(
          sheet.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        );
        expect(theme.bottomSheetTheme.modalElevation, 0);
      });
    }

    testWidgets('semanticColors resolves from the active theme', (
      tester,
    ) async {
      late AppSemanticColors resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) {
              resolved = context.semanticColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, AppSemanticColors.dark);
    });
  });
}
