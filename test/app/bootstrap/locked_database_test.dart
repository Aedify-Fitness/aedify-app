import 'package:aedify/app/app_restart.dart';
import 'package:aedify/app/bootstrap/app_bootstrap.dart';
import 'package:aedify/app/bootstrap/bootstrap_screen.dart';
import 'package:aedify/app/bootstrap/controllers/bootstrap_controller.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:aedify/core/firebase/firebase_bootstrap.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/features/settings/application/app_data_controller.dart';
import 'package:aedify/features/settings/data/app_data_eraser.dart';
import 'package:aedify/features/settings/data_settings_strings.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:drift/drift.dart' show LazyDatabase, driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Firebase implements FirebaseBootstrap {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> get isInitialized async => true;
}

class _Eraser implements AppDataEraser {
  _Eraser({this.fail = false});

  final bool fail;
  int unreadable = 0;

  @override
  Future<void> eraseAll() => throw StateError('needs a readable database');

  @override
  Future<void> eraseUnreadable() async {
    unreadable++;
    if (fail) throw StateError('busy');
  }
}

/// Creates its router per start, as the app does.
class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  final _router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const BootstrapScreen())],
  );

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: _router);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late int opened;

  /// Opening a database finishes outside the test's fake clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> pump(WidgetTester tester, Object error, _Eraser eraser) async {
    opened = 0;
    await tester.pumpWidget(
      AppRestart(
        overrides: [
          AppProviders.firebaseBootstrapProvider.overrideWithValue(_Firebase()),
          AppProviders.appDatabaseProvider.overrideWith((ref) {
            final db = AppDatabase(
              LazyDatabase(() {
                opened++;
                throw error;
              }),
            );
            ref.onDispose(() => db.close().ignore());
            return db;
          }),
          AppDataController.eraserProvider.overrideWithValue(eraser),
        ],
        child: const _App(),
      ),
    );
    await settle(tester);
  }

  final startOver = find.byKey(const ValueKey('bootstrap-start-over'));
  final confirm = find.byKey(const ValueKey('bootstrap-start-over-confirm'));

  for (final error in [
    const DatabaseUnreadable(),
    const SecureStorageFailure(code: 'locked', message: 'locked'),
  ]) {
    testWidgets('${error.runtimeType} offers a retry and starting over', (
      tester,
    ) async {
      final eraser = _Eraser();
      await pump(tester, error, eraser);
      expect(find.text(AppErrorStrings.databaseUnreadableMessage), findsOne);
      expect(opened, 1);

      await tester.tap(find.text(AppStrings.retry));
      await settle(tester);
      expect(opened, 2, reason: 'A retry must open the database again.');

      await tester.tap(startOver);
      await settle(tester);
      await tester.tap(find.text(AppStrings.cancel));
      await settle(tester);
      expect(eraser.unreadable, 0, reason: 'Nothing goes without a yes.');

      await tester.tap(startOver);
      await settle(tester);
      await tester.tap(confirm);
      await settle(tester);
      expect(eraser.unreadable, 1);
      expect(opened, 3);
    });
  }

  testWidgets('a failed start over says so', (tester) async {
    await pump(tester, const DatabaseUnreadable(), _Eraser(fail: true));
    await tester.tap(startOver);
    await settle(tester);
    await tester.tap(confirm);
    await settle(tester);
    expect(find.text(DataSettingsStrings.deleteFailed), findsOne);
    expect(opened, 1);
  });

  testWidgets('other database errors never offer to delete data', (
    tester,
  ) async {
    await pump(tester, const DatabaseEncryptionFailed('open'), _Eraser());
    expect(startOver, findsNothing);
    await tester.tap(find.text(AppStrings.retry));
    await settle(tester);
    expect(opened, 2);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BootstrapScreen)),
    );
    expect(
      container.read(AppBootstrap.controllerProvider).phase,
      StartupPhase.failure,
    );
  });
}
