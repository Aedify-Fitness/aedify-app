import 'package:aedify/app/feature_flags/feature_flags.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/application/log_workout_providers.dart';
import 'package:aedify/features/workout_execution/domain/log_workout_overview.dart';
import 'package:aedify/features/workout_execution/presentation/log_workout_screen.dart';
import 'package:aedify/features/workout_execution/presentation/log_workout_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Fixtures {
  _Fixtures._();

  static const scheduled = LogWorkoutScheduled(
    programId: 'p1',
    workoutId: 'w1',
    name: 'Upper A · Strength',
  );
  static final recent = [
    LogWorkoutRecent(
      sessionId: 's1',
      name: 'Lower B · Hypertrophy',
      completedAt: DateTime(2026, 12, 15, 18),
      durationSeconds: 58 * 60,
    ),
  ];

  static GoRouter router(List<String> visited) {
    GoRoute stub(AppRoutes route) => GoRoute(
      path: route.path,
      name: route.name,
      builder: (_, state) {
        visited.add(state.uri.path);
        return Scaffold(body: Text(route.name));
      },
    );
    return GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, _) => Scaffold(
            body: TextButton(
              key: const ValueKey('open_log'),
              onPressed: () => context.pushNamed(AppRoutes.logWorkout().name),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.logWorkout().path,
          name: AppRoutes.logWorkout().name,
          builder: (_, _) => const LogWorkoutScreen(),
        ),
        stub(AppRoutes.workoutRunnerStandalone()),
        stub(AppRoutes.workoutRunnerActive()),
        stub(AppRoutes.workoutRunnerProgramWorkout()),
        stub(AppRoutes.workoutRunnerRepeat()),
        stub(AppRoutes.savedWorkoutLibrary()),
        stub(AppRoutes.generate()),
      ],
    );
  }

  static Future<GoRouter> pump(
    WidgetTester tester,
    LogWorkoutOverview overview, {
    List<String>? visited,
    double width = 390,
    double scale = 1,
    bool dark = false,
    bool aiEnabled = true,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = _Fixtures.router(visited ?? []);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.featureFlagsProvider.overrideWithValue(
            FeatureFlags(aiEnabled: aiEnabled),
          ),
          LogWorkoutProviders.overview.overrideWith((ref) async => overview),
          AppProviders.activeWorkoutSessionProvider.overrideWith(
            (ref) async => null,
          ),
        ],
        child: MaterialApp.router(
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
    );
    await tester.tap(find.byKey(const ValueKey('open_log')));
    await tester.pumpAndSettle();
    return router;
  }
}

void main() {
  testWidgets('shows today, options and recent sessions', (tester) async {
    await _Fixtures.pump(
      tester,
      LogWorkoutOverview(
        scheduled: _Fixtures.scheduled,
        savedWorkoutCount: 8,
        recent: _Fixtures.recent,
      ),
    );
    expect(find.text(AppStrings.logWorkout), findsOneWidget);
    expect(
      find.text(LogWorkoutStrings.fromProgram.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text('Upper A · Strength'), findsOneWidget);
    expect(find.text(LogWorkoutStrings.startScheduled), findsOneWidget);
    expect(find.text(LogWorkoutStrings.templates(8)), findsOneWidget);
    expect(find.text(LogWorkoutStrings.aiSubtitle), findsOneWidget);
    expect(find.text(LogWorkoutStrings.recentTitle), findsOneWidget);
    expect(find.text('Tue 15 Dec · 58 min'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an active session replaces today with Resume', (tester) async {
    await _Fixtures.pump(
      tester,
      const LogWorkoutOverview(
        activeSession: LogWorkoutActiveSession(sessionId: 'a', name: 'Push'),
        scheduled: _Fixtures.scheduled,
      ),
    );
    expect(find.byKey(const ValueKey('log_workout_resume')), findsOneWidget);
    expect(find.byKey(const ValueKey('log_workout_scheduled')), findsNothing);
    expect(find.text('Push'), findsOneWidget);
    expect(find.text(LogWorkoutStrings.savedFallback), findsOneWidget);
    expect(find.text(LogWorkoutStrings.recentTitle), findsNothing);
  });

  testWidgets('AI opens the generator', (tester) async {
    final visited = <String>[];
    await _Fixtures.pump(tester, const LogWorkoutOverview(), visited: visited);
    await tester.tap(find.byKey(const ValueKey('log_workout_ai')));
    await tester.pumpAndSettle();
    expect(visited, [AppRoutes.generate().path]);
  });

  testWidgets('AI cannot be tapped while it is switched off', (tester) async {
    final visited = <String>[];
    await _Fixtures.pump(
      tester,
      const LogWorkoutOverview(),
      visited: visited,
      aiEnabled: false,
    );
    expect(find.text(LogWorkoutStrings.aiOff), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('log_workout_ai')));
    await tester.pumpAndSettle();
    expect(visited, isEmpty);
    expect(find.byType(LogWorkoutScreen), findsOneWidget);
  });

  for (final (key, path, replaces) in [
    ('log_workout_scheduled', '/programmes/p1/workouts/w1/run', true),
    ('log_workout_empty', '/workout/new', true),
    ('log_workout_repeat_s1', '/lift-log/s1/repeat', true),
    ('log_workout_saved', '/workouts', false),
  ]) {
    testWidgets('$key opens $path', (tester) async {
      final visited = <String>[];
      final router = await _Fixtures.pump(
        tester,
        LogWorkoutOverview(
          scheduled: _Fixtures.scheduled,
          savedWorkoutCount: 2,
          recent: _Fixtures.recent,
        ),
        visited: visited,
      );
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(visited, [path]);
      router.pop();
      await tester.pumpAndSettle();
      // Starting a workout replaces Log a workout; browsing returns to it.
      expect(
        find.byType(LogWorkoutScreen),
        replaces ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets('resume opens the active session', (tester) async {
    final visited = <String>[];
    await _Fixtures.pump(
      tester,
      const LogWorkoutOverview(
        activeSession: LogWorkoutActiveSession(sessionId: 'a', name: 'Push'),
      ),
      visited: visited,
    );
    await tester.tap(find.byKey(const ValueKey('log_workout_resume')));
    await tester.pumpAndSettle();
    expect(visited, ['/workout/active']);
  });

  for (final dark in [false, true]) {
    testWidgets('fits 320px at 2x text, dark=$dark', (tester) async {
      await _Fixtures.pump(
        tester,
        LogWorkoutOverview(
          scheduled: _Fixtures.scheduled,
          savedWorkoutCount: 8,
          recent: _Fixtures.recent,
        ),
        width: 320,
        scale: 2,
        dark: dark,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('log_workout_repeat_s1')),
        200,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
