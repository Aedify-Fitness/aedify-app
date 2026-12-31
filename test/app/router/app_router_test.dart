import 'package:aedify/features/workout_builder/presentation/workout_builder_screen.dart';
import 'package:aedify/features/workout_builder/application/workout_builder_state.dart';
import 'package:aedify/app/bootstrap/app_bootstrap.dart';
import 'package:aedify/app/bootstrap/controllers/bootstrap_controller.dart';
import 'package:aedify/app/feature_flags/feature_flags.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/domain/stats_tab.dart';
import 'package:aedify/features/analytics/presentation/analytics_screen.dart';
import 'package:aedify/app/guard/guard_state.dart';
import 'package:aedify/app/router/app_router.dart';
import 'package:aedify/app/router/bottom_nav_shell.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_execution/presentation/log_workout_screen.dart';
import 'package:aedify/features/workout_execution/presentation/workout_runner_screen.dart';
import 'package:aedify/features/workout_execution/domain/workout_launch_strings.dart';
import 'package:aedify/features/programmes/presentation/programme_builder_screen.dart';
import 'package:aedify/features/programmes/presentation/programme_calendar_screen.dart';
import 'package:aedify/features/programmes/presentation/programmes_screen.dart';
import 'package:aedify/features/programmes/presentation/workout_detail_screen.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('AppRouter redirects', () {
    late AppDatabase testDatabase;

    setUp(() {
      testDatabase = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await testDatabase.close();
    });

    /// Builds the app inside a ProviderScope with overrides and returns
    /// the GoRouter instance so tests can call [router.go] and assert.
    Future<GoRouter> pumpApp({
      required WidgetTester tester,
      required OnboardingStatus onboarding,
      required AiAvailability ai,
      required DraftGuard draft,
      FeatureFlags flags = FeatureFlags.defaultFlags,
      bool withHistory = false,
    }) async {
      GoRouter? router;
      if (withHistory) {
        // One completed session moves Home past its first-run layout.
        final completedAt = DateTime(2026, 11, 1, 12);
        await tester.runAsync(
          () => testDatabase
              .into(testDatabase.workoutSessions)
              .insert(
                WorkoutSessionsCompanion.insert(
                  id: 'history-session',
                  source: 'standalone',
                  name: 'Workout',
                  startedAt: completedAt.subtract(const Duration(hours: 1)),
                  completedAt: Value(completedAt),
                  status: 'completed',
                  createdAt: completedAt,
                  updatedAt: completedAt,
                ),
              ),
        );
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            AppBootstrap.controllerProvider.overrideWith(
              () => _CompleteBootstrapController(),
            ),
            AppProviders.appDatabaseProvider.overrideWithValue(testDatabase),
            AppProviders.featureFlagsProvider.overrideWithValue(flags),
            AppProviders.onboardingStatusProvider.overrideWithValue(
              AsyncData(onboarding),
            ),
            AppProviders.aiAvailabilityProvider.overrideWith((ref) => ai),
            AppProviders.draftGuardProvider.overrideWith((ref) => draft),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              router = ref.watch(AppRouter.appRouterProvider);
              return MaterialApp.router(routerConfig: router!);
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      return router!;
    }

    testWidgets('redirects completed onboarding from startup to home', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.home().path),
      );
    });

    testWidgets(
      'first-run Just log a workout starts a persisted standalone session',
      (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );
        await tester.pumpAndSettle();
        final manualLog = find.byKey(const Key('home_just_log_workout_button'));
        await tester.scrollUntilVisible(
          manualLog,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(manualLog);
        await tester.pumpAndSettle();
        await tester.tap(manualLog);
        await tester.pumpAndSettle();
        expect(find.byType(LogWorkoutScreen), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('log_workout_empty')));
        await tester.pumpAndSettle();
        expect(find.byType(WorkoutRunnerScreen), findsOneWidget);
        expect(router.canPop(), isTrue);
        expect(find.text(WorkoutLaunchStrings.emptyTitle), findsOneWidget);
        expect(find.text(WorkoutLaunchStrings.addExercises), findsOneWidget);
        expect(find.byType(WorkoutBuilderScreen), findsNothing);
        final sessions = await testDatabase
            .select(testDatabase.workoutSessions)
            .get();
        expect(sessions, hasLength(1));
        expect(sessions.single.source, 'standalone');
        expect(sessions.single.status, 'in_progress');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Home volume card opens the real Stats branch', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        withHistory: true,
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const Key('home_volume_signal'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.analytics().path,
      );
      expect(find.byType(AnalyticsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Close the live query store before unmounting its listeners; Drift's
      // delayed stream-cache eviction otherwise outlives this widget fixture.
      await testDatabase.close();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('the old lift log path opens Stats on the History tab', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );
      router.goNamed(AppRoutes.liftLog().name);
      await tester.pumpAndSettle();
      final uri = router.routeInformationProvider.value.uri;
      expect(uri.path, AppRoutes.analytics().path);
      expect(
        uri.queryParameters[AppRoutes.statsTabQuery],
        AppRoutes.statsHistoryTab,
      );
      expect(
        tester.widget<AnalyticsScreen>(find.byType(AnalyticsScreen)).initialTab,
        StatsTab.history,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Home Progress Photo still respects the production feature guard',
      (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: const FeatureFlags(progressMediaEnabled: false),
          withHistory: true,
        );
        await tester.pumpAndSettle();
        final tile = find.byKey(const Key('home_progress_photo_action'));
        await tester.scrollUntilVisible(
          tile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.last.matchedLocation,
          AppRoutes.progressDisabled().path,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('redirects unresolved onboarding status to startup', (
      tester,
    ) async {
      GoRouter? router;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            AppBootstrap.controllerProvider.overrideWith(
              () => _CompleteBootstrapController(),
            ),
            AppProviders.appDatabaseProvider.overrideWithValue(testDatabase),
            AppProviders.featureFlagsProvider.overrideWithValue(
              FeatureFlags.defaultFlags,
            ),
            AppProviders.onboardingStatusProvider.overrideWithValue(
              const AsyncLoading<OnboardingStatus>(),
            ),
            AppProviders.aiAvailabilityProvider.overrideWith(
              (ref) => AiAvailability.available,
            ),
            AppProviders.draftGuardProvider.overrideWith(
              (ref) => DraftGuard.clear,
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              router = ref.watch(AppRouter.appRouterProvider);
              return MaterialApp.router(routerConfig: router!);
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(
        router!.routeInformationProvider.value.uri.path,
        equals(AppRoutes.startup().path),
      );
    });

    testWidgets('redirects incomplete onboarding to onboarding', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.incomplete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.onboarding().path),
      );
    });

    testWidgets('chat with missing key stays on the AI tab', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.missingKey,
        draft: DraftGuard.clear,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.chat().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.chat().path),
      );
    });

    testWidgets('chat with unsupported model stays on the AI tab', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.unsupported,
        draft: DraftGuard.clear,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.chat().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.chat().path),
      );
    });

    testWidgets('guarded route with unsaved draft redirects to draft blocked', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.blockedByUnsavedDraft,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.workout().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.draftBlocked().path),
      );
    });

    testWidgets('settings is accessible even when draft guard is blocked', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.blockedByUnsavedDraft,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.settings().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.settings().path),
      );
    });

    testWidgets('chat passes through when AI is available', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.chat().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.chat().path),
      );
    });

    testWidgets('guarded route passes through when draft guard is clear', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.workout().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.workout().path),
      );
    });

    testWidgets(
      'programme template workout editor opens outside the bottom navigation shell',
      (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );
        router.goNamed(AppRoutes.programmeWorkoutBuilderCreate().name);
        await tester.pumpAndSettle();
        expect(find.byType(BottomNavShell), findsNothing);
        expect(
          tester
              .widget<WorkoutBuilderScreen>(find.byType(WorkoutBuilderScreen))
              .mode,
          WorkoutBuilderMode.programmeTemplate,
        );
      },
    );

    for (final route in [
      AppRoutes.programmeBuilderCreate(),
      AppRoutes.programmeBuilderEdit(),
      AppRoutes.programmeBuilderDuplicate(),
    ]) {
      testWidgets('${route.name} opens outside the bottom navigation shell', (
        tester,
      ) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );
        final location = router.namedLocation(
          route.name,
          pathParameters: route.name == AppRoutes.programmeBuilderCreate().name
              ? const {}
              : const {'id': 'programme-1'},
        );
        router.go(location);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, location);
        expect(find.byType(ProgrammeBuilderScreen), findsOneWidget);
        expect(find.byType(BottomNavShell), findsNothing);
      });
    }

    testWidgets('programme builder restores the Plan navigation on return', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );
      router.goNamed(AppRoutes.programmes().name);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavShell), findsOneWidget);
      router.pushNamed(AppRoutes.programmeBuilderCreate().name);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavShell), findsNothing);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavShell), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.programmes().path,
      );
    });

    for (final detail in [
      (
        route: AppRoutes.programmeCalendar(),
        parameters: const {'id': 'programme-1'},
        programmeId: 'programme-1',
        workoutId: null,
      ),
      (
        route: AppRoutes.programmeWorkoutDetail(),
        parameters: const {
          'programId': 'programme-1',
          'workoutId': 'workout-1',
        },
        programmeId: 'programme-1',
        workoutId: 'workout-1',
      ),
      (
        route: AppRoutes.workoutDetail(),
        parameters: const {'workoutId': 'workout-1'},
        programmeId: null,
        workoutId: 'workout-1',
      ),
    ]) {
      testWidgets('${detail.route.name} opens without floating navigation', (
        tester,
      ) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );

        router.goNamed(detail.route.name, pathParameters: detail.parameters);
        await tester.pumpAndSettle();

        expect(
          router.routeInformationProvider.value.uri.path,
          router.namedLocation(
            detail.route.name,
            pathParameters: detail.parameters,
          ),
        );
        if (detail.workoutId == null) {
          final screen = tester.widget<ProgrammeCalendarScreen>(
            find.byType(ProgrammeCalendarScreen),
          );
          expect(screen.programmeId, detail.programmeId);
        } else {
          final screen = tester.widget<WorkoutDetailScreen>(
            find.byType(WorkoutDetailScreen),
          );
          expect(screen.programId, detail.programmeId);
          expect(screen.workoutId, detail.workoutId);
        }
        expect(find.byType(BottomNavShell), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
      });

      testWidgets('${detail.route.name} restores Plan navigation on return', (
        tester,
      ) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );
        router.goNamed(AppRoutes.programmes().name);
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammesScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);

        router.pushNamed(detail.route.name, pathParameters: detail.parameters);
        await tester.pumpAndSettle();
        expect(find.byType(BottomNavShell), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);

        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammesScreen), findsOneWidget);
        expect(find.byType(BottomNavShell), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          2,
        );
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.programmes().path,
        );
      });
    }

    testWidgets(
      'calendar and workout detail keep navigation hidden until Plan',
      (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
        );
        router.goNamed(AppRoutes.programmes().name);
        await tester.pumpAndSettle();

        router.pushNamed(
          AppRoutes.programmeCalendar().name,
          pathParameters: const {'id': 'programme-1'},
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammeCalendarScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        router.pushNamed(
          AppRoutes.programmeWorkoutDetail().name,
          pathParameters: const {
            'programId': 'programme-1',
            'workoutId': 'workout-1',
          },
        );
        await tester.pumpAndSettle();
        expect(find.byType(WorkoutDetailScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammeCalendarScreen), findsOneWidget);
        expect(find.byType(WorkoutDetailScreen), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);

        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(ProgrammesScreen), findsOneWidget);
        expect(find.byType(BottomNavShell), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          2,
        );
      },
    );

    testWidgets('program workout runner opens outside bottom nav shell', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );

      final location = router.namedLocation(
        AppRoutes.workoutRunnerProgramWorkout().name,
        pathParameters: const {
          'programId': 'program-1',
          'workoutId': 'workout-1',
        },
      );
      router.go(location);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, equals(location));
      expect(find.byType(WorkoutRunnerScreen), findsOneWidget);
      expect(find.byType(BottomNavShell), findsNothing);
    });

    testWidgets('onboarding guard beats AI and draft guards', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.incomplete,
        ai: AiAvailability.missingKey,
        draft: DraftGuard.blockedByUnsavedDraft,
      );

      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.chat().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.onboarding().path),
      );
    });

    testWidgets('AI disabled redirects chat to ai disabled screen', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(aiEnabled: false),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.chat().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.aiDisabled().path),
      );
    });

    for (final route in [
      AppRoutes.generate(),
      AppRoutes.generateBeginnerPath(),
      AppRoutes.generateReview(),
    ]) {
      testWidgets('AI disabled redirects ${route.path}', (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: const FeatureFlags(aiEnabled: false),
        );
        router.go(AppRoutes.home().path);
        await tester.pump();
        router.go(route.path);
        await tester.pump();
        expect(
          router.routeInformationProvider.value.uri.path,
          equals(AppRoutes.aiDisabled().path),
        );
      });
    }

    testWidgets('imports disabled redirects import routes', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(importsEnabled: false),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.import().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.importDisabled().path),
      );
    });

    testWidgets('sharing disabled redirects share route', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(sharingEnabled: false),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.share().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.shareDisabled().path),
      );
    });

    testWidgets('progress disabled redirects progress route', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(progressMediaEnabled: false),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.progress().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.progressDisabled().path),
      );
    });

    for (final route in [
      AppRoutes.progressCapture(),
      AppRoutes.progressCompare(),
      AppRoutes.progressReminders(),
      AppRoutes.progressStorage(),
      AppRoutes.progressSession(),
    ]) {
      testWidgets('progress flag guards ${route.name} deep link', (
        tester,
      ) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: const FeatureFlags(progressMediaEnabled: false),
        );
        router.go(route.path.replaceFirst(':id', 'not-a-private-path'));
        await tester.pump();
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.progressDisabled().path,
        );
      });
      testWidgets('draft guard covers ${route.name} deep link', (tester) async {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.blockedByUnsavedDraft,
        );
        router.go(route.path.replaceFirst(':id', 'not-a-private-path'));
        await tester.pump();
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.draftBlocked().path,
        );
      });
    }

    testWidgets('diagnostics disabled redirects diagnostics route home', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(diagnosticsEnabled: false),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.diagnostics().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.home().path),
      );
    });

    testWidgets('AI fixtures are reachable only with diagnostics on', (
      tester,
    ) async {
      for (final enabled in [false, true]) {
        final router = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: FeatureFlags(diagnosticsEnabled: enabled),
        );
        router.go(AppRoutes.aiFixtures().path);
        await tester.pump();
        expect(
          router.routeInformationProvider.value.uri.path,
          enabled ? AppRoutes.aiFixtures().path : AppRoutes.home().path,
        );
      }
    });

    testWidgets('diagnostics enabled allows diagnostics route', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
        flags: const FeatureFlags(diagnosticsEnabled: true),
      );
      router.go(AppRoutes.home().path);
      await tester.pump();
      router.go(AppRoutes.diagnostics().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.diagnostics().path),
      );
    });

    testWidgets('bodymap route is reachable when enabled', (tester) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );
      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.bodymap().path);
      await tester.pump();

      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.bodymap().path),
      );
    });

    testWidgets('settings and BYOK settings routes reachable post-onboarding', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.missingKey,
        draft: DraftGuard.clear,
      );
      router.go(AppRoutes.home().path);
      await tester.pump();

      // Settings should be reachable even with missing AI key
      router.go(AppRoutes.settings().path);
      await tester.pump();
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.settings().path),
      );

      // BYOK settings should be reachable
      router.go(AppRoutes.byokSettings().path);
      await tester.pump();
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.byokSettings().path),
      );
    });

    testWidgets('exercise library route reachable post-onboarding', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.clear,
      );
      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.exercises().path);
      await tester.pump();
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.exercises().path),
      );
    });

    testWidgets(
      'import-image route blocked by importsDisabled flag, reachable when enabled',
      (tester) async {
        // Blocked when disabled
        final disabledRouter = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: const FeatureFlags(importsEnabled: false),
        );
        disabledRouter.go(AppRoutes.home().path);
        await tester.pump();
        disabledRouter.go(AppRoutes.importImage().path);
        await tester.pump();
        expect(
          disabledRouter.routeInformationProvider.value.uri.path,
          equals(AppRoutes.importDisabled().path),
        );

        // Reachable when enabled
        final enabledRouter = await pumpApp(
          tester: tester,
          onboarding: OnboardingStatus.complete,
          ai: AiAvailability.available,
          draft: DraftGuard.clear,
          flags: const FeatureFlags(importsEnabled: true),
        );
        enabledRouter.go(AppRoutes.home().path);
        await tester.pump();
        enabledRouter.go(AppRoutes.importImage().path);
        await tester.pump();
        expect(
          enabledRouter.routeInformationProvider.value.uri.path,
          equals(AppRoutes.importImage().path),
        );
      },
    );

    testWidgets('draft guard blocks import and import-image routes', (
      tester,
    ) async {
      final router = await pumpApp(
        tester: tester,
        onboarding: OnboardingStatus.complete,
        ai: AiAvailability.available,
        draft: DraftGuard.blockedByUnsavedDraft,
      );
      router.go(AppRoutes.home().path);
      await tester.pump();

      router.go(AppRoutes.import().path);
      await tester.pump();
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.draftBlocked().path),
      );

      router.go(AppRoutes.importImage().path);
      await tester.pump();
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.draftBlocked().path),
      );
    });
  });
}

class _CompleteBootstrapController extends BootstrapController {
  @override
  BootstrapState build() {
    return const BootstrapState.success();
  }
}
