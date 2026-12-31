import 'dart:io';
import 'dart:ui' as ui;

import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/ai_infrastructure/fixtures/ai_fixture_scenario.dart';
import 'package:aedify/features/ai_infrastructure/presentation/ai_fixtures_screen.dart';
import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:aedify/features/bodymap/domain/bodymap_view_side.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/notifications/application/training_reminder_controller.dart';
import 'package:aedify/features/notifications/data/training_reminder_scheduler.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/notifications/presentation/training_reminders_screen.dart';
import 'package:aedify/features/settings/presentation/reference_files_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs the screens and native calls added when the M0–M7 gaps were closed.
/// Uses canned AI answers, an in-memory database and no network.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('new settings pages, AI fixtures and the native reminder queue', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final root = await (await getTemporaryDirectory()).createTemp('m7_gaps_');
    final db = AppDatabase(NativeDatabase.memory());
    final native = LocalTrainingReminderScheduler();
    final container = ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWithValue(db),
        AppProviders.localFileStoreProvider.overrideWithValue(
          LocalFileStore(basePath: root.path),
        ),
        TrainingReminderProviders.scheduler.overrideWithValue(
          _AllowedScheduler(native),
        ),
      ],
    );
    addTearDown(() async {
      await native.replace(const []);
      container.dispose();
      await db.close();
      await root.delete(recursive: true);
    });

    final boundary = GlobalKey();
    Future<void> show(Widget page, String shot) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              key: ValueKey(shot),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              home: page,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    Future<void> capture(String name) async {
      final image =
          await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final directory = await getApplicationDocumentsDirectory();
      final file = File(p.join(directory.path, 'm7_$name.png'));
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      debugPrint('SHOT ${file.path}');
    }

    await show(const AiFixturesScreen(), 'fixtures');
    for (final scenario in AiFixtureScenario.values) {
      final chip = find.byKey(ValueKey('fixture-${scenario.name}'));
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull, reason: scenario.name);
    }
    await capture('fixtures');

    await show(const ReferenceFilesScreen(), 'references');
    await capture('references');

    await show(
      const Scaffold(
        body: SafeArea(
          child: BodymapFigure(
            body: BodymapBody.female,
            side: BodymapViewSide.front,
          ),
        ),
      ),
      'female',
    );
    await capture('female');

    await show(const TrainingRemindersScreen(), 'reminders');
    // The page reads the native plugin before it shows its switches.
    final workout = find.byKey(const ValueKey('training_reminder_workout'));
    for (var i = 0; i < 50 && workout.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(workout);
    await tester.pumpAndSettle();
    await capture('reminders');

    // iOS refuses to schedule until the user allows notifications.
    if (!await native.permission()) {
      debugPrint('SKIPPED native queue: notifications are not allowed');
      return;
    }
    final at = DateTime.now().add(const Duration(days: 1));
    await native.replace([
      PlannedReminder(type: TrainingReminderType.workout, at: at),
      PlannedReminder(type: TrainingReminderType.streak, at: at),
    ]);
    Future<List<PendingNotificationRequest>> pending() async =>
        (await FlutterLocalNotificationsPlugin().pendingNotificationRequests())
            .where(
              (request) => request.id >= LocalTrainingReminderScheduler.firstId,
            )
            .toList();
    expect((await pending()).map((request) => request.payload).toSet(), {
      'training:workout',
      'training:streak',
    });
    await native.replace(const []);
    expect(await pending(), isEmpty);
  });
}

/// Skips the system permission dialog; scheduling still uses the real plugin.
class _AllowedScheduler implements TrainingReminderScheduler {
  _AllowedScheduler(this._native);

  final LocalTrainingReminderScheduler _native;

  @override
  Stream<TrainingReminderType> get taps => const Stream.empty();

  @override
  Future<bool> permission({bool request = false}) async => true;

  @override
  Future<void> replace(List<PlannedReminder> reminders) =>
      _native.replace(reminders);

  @override
  Future<void> show(TrainingReminderType type) => _native.show(type);
}
