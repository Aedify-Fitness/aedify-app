import 'package:aedify/app/bootstrap/app_bootstrap.dart';
import 'package:aedify/app/bootstrap/bootstrap_screen.dart';
import 'package:aedify/app/bootstrap/controllers/bootstrap_controller.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

class _Held extends BootstrapController {
  _Held(this.held);

  final BootstrapState held;

  @override
  BootstrapState build() => held;

  @override
  Future<void> start() async {}
}

void main() {
  Future<void> pumpSplash(
    WidgetTester tester, {
    BootstrapState state = const BootstrapState.initializing(),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppBootstrap.controllerProvider.overrideWith(() => _Held(state)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const BootstrapScreen(),
        ),
      ),
    );
    await tester.pump();
  }

  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'the logo sits in the exact centre, where the launch screens put it '
      '(text x$textScale)',
      (tester) async {
        await pumpSplash(
          tester,
          state: const BootstrapState(
            phase: StartupPhase.initializing,
            isOffline: true,
          ),
          textScale: textScale,
        );
        expect(
          tester.getCenter(find.byType(SvgPicture)),
          const Offset(195, 422),
        );
        final logoBottom = tester.getBottomLeft(find.byType(SvgPicture)).dy;
        expect(
          tester.getTopLeft(find.text(AppStrings.appTitle)).dy,
          greaterThan(logoBottom),
        );
        expect(find.text(AppStrings.startingApp), findsOneWidget);
        expect(find.text(AppStrings.offlineModeInfo), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
