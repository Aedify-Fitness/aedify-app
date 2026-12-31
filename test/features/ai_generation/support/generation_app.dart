import 'dart:io';
import 'dart:ui' as ui;

import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/presentation/beginner_path_screen.dart';
import 'package:aedify/features/ai_generation/presentation/generated_review_screen.dart';
import 'package:aedify/features/ai_generation/presentation/generation_flow.dart';
import 'package:aedify/features/ai_generation/presentation/generation_form_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'generation_harness.dart';

/// The generator's real screens and routes. Other pages are stubs.
class GenerationApp {
  GenerationApp(this.tester, this.harness);

  final WidgetTester tester;
  final GenerationHarness harness;
  final visited = <String>[];
  final _boundary = GlobalKey();

  /// Where [capture] writes, for looking at a run on the iOS simulator.
  static const _shots = String.fromEnvironment('M8_SHOTS');

  Future<void> capture(String name) async {
    if (_shots.isEmpty) return;
    final image =
        await (_boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File('$_shots/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  }

  late GoRouter _router;

  void push(String name) => _router.pushNamed(name);

  Future<void> open({
    GenerationScope scope = GenerationScope.today,
    bool dark = false,
    double scale = 1,
  }) async {
    GoRoute stub(AppRoutes route) => GoRoute(
      path: route.path,
      name: route.name,
      builder: (_, state) {
        visited.add(route.name);
        return Scaffold(appBar: AppBar(), body: Text(route.name));
      },
    );
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => GenerationFlow.openForm(context, scope: scope),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.generate().path,
          name: AppRoutes.generate().name,
          builder: (_, state) => GenerationFormScreen(scope: scope),
        ),
        GoRoute(
          path: AppRoutes.generateBeginnerPath().path,
          name: AppRoutes.generateBeginnerPath().name,
          builder: (_, state) =>
              BeginnerPathScreen(request: state.extra! as GenerationRequest),
        ),
        GoRoute(
          path: AppRoutes.generateReview().path,
          name: AppRoutes.generateReview().name,
          builder: (_, _) => const GeneratedReviewScreen(),
        ),
        stub(AppRoutes.profile()),
        stub(AppRoutes.byokSettings()),
        stub(AppRoutes.programmeCalendar()),
        stub(AppRoutes.workoutRunnerSavedWorkout()),
      ],
    );
    _router = router;
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: harness.container,
        child: RepaintBoundary(
          key: _boundary,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tap('open');
  }

  /// Database work needs real time, animations need pumps.
  Future<void> waitFor(Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(finder, findsWidgets);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expectNoError();
  }

  void expectNoError() {
    final error = tester.takeException();
    expect(error is FlutterError ? error.toStringDeep() : error, isNull);
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> tap(String value) async {
    await waitFor(key(value));
    await reveal(key(value));
    await tester.tap(key(value));
    await tester.pump();
  }

  Future<void> reveal(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> scrollBack(String page) async {
    await tester.drag(key(page), const Offset(0, 5000));
    await tester.pumpAndSettle();
  }

  /// Scrolls a lazily built page until [finder] exists.
  Future<void> scrollTo(Finder finder, String page) async {
    await tester.dragUntilVisible(
      finder,
      key(page),
      const Offset(0, -150),
      maxIteration: 100,
    );
    await reveal(finder);
    expect(tester.takeException(), isNull);
  }

  /// Agrees to the provider terms, then opens the checked draft.
  Future<void> passSheet() async {
    await tap('ai-consent');
    await tap('ai-review');
    await waitFor(key('generated_review'));
  }
}
