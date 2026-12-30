import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/rest_timer_sheet.dart';
import 'package:aedify/features/workout_execution/presentation/workout_sheet_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'sound when rest ends is on by default and saves when turned off',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = PreferencesService();
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            AppProviders.preferencesServiceProvider.overrideWithValue(
              preferences,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: RestTimerSheet(currentSeconds: 90, inSuperset: false),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sound = find.byKey(const ValueKey('rest_timer_sound'));
      expect(find.text(WorkoutSheetStrings.sound), findsOneWidget);
      expect(
        tester
            .widget<Switch>(
              find.descendant(of: sound, matching: find.byType(Switch)),
            )
            .value,
        isTrue,
      );
      await tester.ensureVisible(sound);
      await tester.tap(sound);
      await tester.pumpAndSettle();
      expect(await preferences.getBool(PreferenceKey.soundOnRestEnd), isFalse);
      expect(await preferences.getBool(PreferenceKey.vibrateOnRestEnd), isNull);
    },
  );
}
