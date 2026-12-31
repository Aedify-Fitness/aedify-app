import 'package:aedify/ai/reference/reference_file.dart';
import 'package:aedify/app/app_restart.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/features/ai_infrastructure/application/reference_files_controller.dart';
import 'package:aedify/features/settings/application/app_data_controller.dart';
import 'package:aedify/features/settings/data/app_data_eraser.dart';
import 'package:aedify/features/settings/data_settings_strings.dart';
import 'package:aedify/features/settings/presentation/reference_files_screen.dart';
import 'package:aedify/features/settings/presentation/widgets/data_rows.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Eraser implements AppDataEraser {
  _Eraser({this.fail = false});

  final bool fail;
  int calls = 0;

  @override
  Future<void> eraseAll() async {
    calls++;
    if (fail) throw StateError('locked');
  }

  @override
  Future<void> eraseUnreadable() => eraseAll();
}

void main() {
  ProviderContainer containerFor(_Eraser? eraser) {
    final container = ProviderContainer(
      overrides: [
        if (eraser != null)
          AppDataController.eraserProvider.overrideWithValue(eraser),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Widget app(Widget child, {_Eraser? eraser}) => UncontrolledProviderScope(
    container: containerFor(eraser),
    child: MaterialApp.router(
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(body: child),
          ),
        ],
      ),
    ),
  );

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('delete needs both confirmations, then restarts the app', (
    tester,
  ) async {
    final eraser = _Eraser();
    var starts = 0;
    await tester.pumpWidget(
      AppRestart(
        child: Builder(
          builder: (_) {
            starts++;
            return app(const DeleteDataRow(), eraser: eraser);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(starts, 1);

    await tap(tester, 'settings-delete-data');
    await tap(tester, 'settings-delete-continue');
    expect(find.text(DataSettingsStrings.deleteFinalTitle), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(eraser.calls, 0);

    await tap(tester, 'settings-delete-data');
    await tap(tester, 'settings-delete-continue');
    await tap(tester, 'settings-delete-final');
    expect(eraser.calls, 1);
    expect(starts, 2);
  });

  testWidgets('a failed delete says so and can be tried again', (tester) async {
    final eraser = _Eraser(fail: true);
    await tester.pumpWidget(app(const DeleteDataRow(), eraser: eraser));
    await tester.pumpAndSettle();
    for (var attempt = 1; attempt <= 2; attempt++) {
      await tap(tester, 'settings-delete-data');
      await tap(tester, 'settings-delete-continue');
      await tap(tester, 'settings-delete-final');
      expect(eraser.calls, attempt);
    }
    expect(find.text(DataSettingsStrings.deleteFailed), findsOneWidget);
  });

  testWidgets('a reference file stays off after reopening', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(app(const ReferenceFilesScreen()));
    await tester.pumpAndSettle();
    await tap(tester, 'reference_file_nutrition');

    final container = ProviderContainer(
      overrides: [
        AppProviders.preferencesServiceProvider.overrideWithValue(
          PreferencesService(),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(ReferenceFilesController.provider.future), {
      ReferenceFile.nutrition,
    });
    expect(ReferenceFilesController.decode('broken'), isEmpty);
  });
}
