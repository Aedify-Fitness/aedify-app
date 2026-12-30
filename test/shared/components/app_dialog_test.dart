import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/shared/components/app_dialog.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/svg_assets_outlined.dart';
import 'package:aedify/shared/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Future<bool?> openConfirm(
    WidgetTester tester, {
    required Future<void> Function() act,
    bool destructive = false,
    double scale = 1,
  }) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () async => result = await AppDialog.confirm(
                    context,
                    icon: OutlinedSvgAssets.trash,
                    tone: AppDialogTone.ember,
                    destructive: destructive,
                    title: 'Delete this?',
                    message: 'It cannot be undone.',
                    confirmLabel: 'Delete',
                    confirmKey: const ValueKey('confirm'),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await act();
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('confirm resolves true from the confirm button', (tester) async {
    final result = await openConfirm(
      tester,
      act: () => tester.tap(find.byKey(const ValueKey('confirm'))),
    );
    expect(result, isTrue);
  });

  testWidgets('confirm resolves false from Cancel and from the barrier', (
    tester,
  ) async {
    expect(
      await openConfirm(
        tester,
        act: () => tester.tap(find.text(AppStrings.cancel)),
      ),
      isFalse,
    );
    expect(
      await openConfirm(tester, act: () => tester.tapAt(const Offset(4, 4))),
      isFalse,
    );
  });

  testWidgets('destructive confirm uses ember and shows the title as header', (
    tester,
  ) async {
    await openConfirm(tester, destructive: true, act: () async {});
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('confirm')),
    );
    expect(
      button.style!.backgroundColor!.resolve({}),
      AedifyPaletteLight.ember,
    );
    expect(
      tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text('Delete this?'),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .header,
      isTrue,
    );
  });

  testWidgets('a disabled action cannot be tapped', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AppDialog(
            icon: OutlinedSvgAssets.trash,
            title: 'Title',
            actions: [
              const AppDialogAction(
                key: ValueKey('off'),
                label: 'Off',
                onPressed: null,
                style: AppDialogActionStyle.destructive,
              ),
              AppDialogAction(label: 'On', onPressed: () => taps++),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('off')));
    await tester.tap(find.text('On'));
    expect(taps, 1);
  });

  testWidgets('fits 320 px at 2x text without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openConfirm(tester, scale: 2, act: () async {});
    expect(tester.takeException(), isNull);
    expect(find.byType(AppDialog), findsOneWidget);
  });
}
