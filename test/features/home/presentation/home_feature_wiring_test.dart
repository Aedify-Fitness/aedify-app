import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:aedify/features/analytics/presentation/widgets/analytics_measurement_dialog.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_providers.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_set_log.dart';
import 'package:aedify/features/analytics/domain/analytics_query_failure.dart';
import 'package:aedify/features/home/home_strings.dart';
import 'package:aedify/features/lift_log/application/workout_history_controller.dart';
import 'package:aedify/features/lift_log/application/workout_history_state.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/home/presentation/home_screen.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:aedify/features/profile/application/profile_controller.dart';
import 'package:aedify/features/programmes/application/programme_library_controller.dart';
import 'package:aedify/features/programmes/application/programme_library_state.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  final now = DateTime(2026, 11, 6, 12);
  final captureKey = GlobalKey();
  late AppDatabase db;
  late ProviderContainer container;
  late GoRouter router;
  AsyncValue<PreferredUnit> units = const AsyncData(PreferredUnit.metric);
  Object? failure;

  AnalyticsSetLog log(double weight, {DateTime? date}) => AnalyticsSetLog(
    id: 'synthetic-set',
    sessionId: 'synthetic-session',
    sessionExerciseId: 'synthetic-member',
    exerciseId: 1,
    source: SessionSource.standalone,
    performedAt: date ?? now,
    completedAt: now,
    setIndex: 0,
    updatedAt: now,
    actualWeightKg: weight,
    actualReps: 5,
    loggingType: ExerciseLoggingType.repsWeight,
    modality: ExerciseModality.strength,
  );
  PlateauEvaluation evaluation(PlateauOutcome outcome) => PlateauEvaluation(
    exerciseId: 1,
    outcome: outcome,
    qualifyingSessions: 4,
    recentSessions: [],
  );
  Future<void> pump(
    WidgetTester tester, {
    List<AnalyticsSetLog> logs = const [],
    Stream<List<AnalyticsSetLog>>? logStream,
    Stream<List<PlateauEvaluation>>? plateauStream,
    bool loading = false,
    bool dark = false,
    double width = 390,
    double scale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWithValue(db),
        AppProviders.profileControllerProvider.overrideWith(_Profile.new),
        AppProviders.programmeLibraryControllerProvider.overrideWith(
          _Programmes.new,
        ),
        // One past session keeps Home out of the first-run layout.
        AppProviders.workoutHistoryControllerProvider.overrideWith(
          _History.new,
        ),
        AppProviders.activeWorkoutSessionProvider.overrideWith(
          (ref) async => null,
        ),
        PlateauProviders.clockProvider.overrideWithValue(() => now),
        AnalyticsViewProviders.unitsProvider.overrideWith((ref) => units),
        AnalyticsProviders.completedWorkingSetsProvider.overrideWith(
          (ref, query) => loading
              ? const Stream.empty()
              : failure != null
              ? Stream.error(failure!)
              : logStream ?? Stream.value(logs),
        ),
        PlateauProviders.evaluationsProvider.overrideWith(
          (ref) => loading
              ? const Stream.empty()
              : failure != null
              ? Stream.error(failure!)
              : plateauStream ?? Stream.value([]),
        ),
      ],
    );
    router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home().path,
          name: AppRoutes.home().name,
          builder: (_, _) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.analytics().path,
          name: AppRoutes.analytics().name,
          builder: (_, _) => const Scaffold(body: Text(HomeStrings.viewStats)),
        ),
        GoRoute(
          path: AppRoutes.progressCapture().path,
          name: AppRoutes.progressCapture().name,
          builder: (_, _) =>
              const Scaffold(body: Text(AppStrings.progressPhoto)),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      container.dispose();
      await db.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(key: captureKey, child: child!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    await tester.scrollUntilVisible(
      target,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> preview(WidgetTester tester, String name) async {
    const destination = String.fromEnvironment('HOME_WIRING_PREVIEWS');
    if (destination.isEmpty) return;
    await tester.runAsync(() async {
      final boundary =
          captureKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final picture = await boundary.toImage();
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      await Directory(destination).create(recursive: true);
      await File(
        '$destination/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  setUpAll(() async {
    for (final family in ['InterTight', 'Inter']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'SemiBold', 'Bold']) {
        loader.addFont(
          rootBundle.load(
            'assets/fonts/$family/${family == 'Inter' ? 'Inter_18pt' : family}-$weight.ttf',
          ),
        );
      }
      await loader.load();
    }
  });
  setUp(() {
    units = const AsyncData(PreferredUnit.metric);
    failure = null;
  });

  testWidgets(
    'weekly volume is live, excludes older weeks and uses saved display units',
    (tester) async {
      final updates = StreamController<List<AnalyticsSetLog>>();
      addTearDown(updates.close);
      await pump(tester, logStream: updates.stream);
      updates.add([
        log(100),
        log(900, date: now.subtract(const Duration(days: 14))),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('500 kg × reps'), findsOneWidget);
      expect(find.text(AppStrings.comingSoon), findsNothing);
      units = const AsyncData(PreferredUnit.imperial);
      container.invalidate(AnalyticsViewProviders.unitsProvider);
      await tester.pumpAndSettle();
      expect(find.text('1,102 lbs × reps'), findsOneWidget);
      updates.add([log(200)]);
      await tester.pumpAndSettle();
      expect(find.text('2,205 lbs × reps'), findsOneWidget);
      await tap(tester, 'home_volume_signal');
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.analytics().path,
      );
    },
  );
  testWidgets(
    'plateau card follows active and dismissed evaluations and opens Stats',
    (tester) async {
      final updates = StreamController<List<PlateauEvaluation>>();
      addTearDown(updates.close);
      await pump(tester, plateauStream: updates.stream);
      updates.add([evaluation(PlateauOutcome.plateau)]);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.plateauAlert), findsOneWidget);
      expect(find.text(HomeStrings.plateauCount(1)), findsOneWidget);
      updates.add([evaluation(PlateauOutcome.dismissed)]);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.plateauAlert), findsNothing);
      expect(find.text(HomeStrings.noPlateauAlerts), findsOneWidget);
      await tap(tester, 'home_plateau_signal');
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.analytics().path,
      );
    },
  );
  testWidgets(
    'empty and loading states avoid false plateau alerts and placeholder claims',
    (tester) async {
      await pump(tester, loading: true);
      expect(find.text(AppStrings.loading), findsNWidgets(2));
      expect(find.text(AppStrings.plateauAlert), findsNothing);
      expect(find.text(AppStrings.comingSoon), findsNothing);
    },
  );
  testWidgets(
    'safe load failures can be retried independently from each Home card',
    (tester) async {
      failure = StateError('PRIVATE_FAILURE');
      await pump(tester);
      expect(find.text(AppErrorStrings.plateauLoadFailed), findsOneWidget);
      expect(find.text(AppErrorStrings.analyticsLoadFailed), findsOneWidget);
      expect(find.textContaining('PRIVATE_FAILURE'), findsNothing);
      failure = null;
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('home_plateau_signal')),
          matching: find.text(AppStrings.retry),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AnalyticsStrings.plateauMinimum), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('home_volume_signal')),
          matching: find.text(AppStrings.retry),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0 kg × reps'), findsOneWidget);
      expect(find.text(HomeStrings.noVolumeThisWeek), findsOneWidget);
    },
  );
  testWidgets(
    'Home bodyweight cancel, validation and explicit save use the real local measurement store',
    (tester) async {
      units = const AsyncData(PreferredUnit.imperial);
      await pump(tester);
      await tap(tester, 'home_log_bodyweight_action');
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('measurement_bodyweightKg')),
        '165.3467',
      );
      units = const AsyncData(PreferredUnit.metric);
      container.invalidate(AnalyticsViewProviders.unitsProvider);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AnalyticsMeasurementDialog),
          matching: find.textContaining('lbs'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(await db.select(db.bodyMeasurements).get(), isEmpty);
      units = const AsyncData(PreferredUnit.imperial);
      container.invalidate(AnalyticsViewProviders.unitsProvider);
      await tap(tester, 'home_log_bodyweight_action');
      await tester.enterText(
        find.byKey(const ValueKey('measurement_bodyweightKg')),
        '0',
      );
      await tester.tap(find.byKey(const ValueKey('measurement_save')));
      await tester.pumpAndSettle();
      expect(
        find.text(AppErrorStrings.analyticsMeasurementInvalid),
        findsOneWidget,
      );
      expect(await db.select(db.bodyMeasurements).get(), isEmpty);
      await tester.enterText(
        find.byKey(const ValueKey('measurement_bodyweightKg')),
        '165.3467',
      );
      await tester.tap(find.byKey(const ValueKey('measurement_save')));
      await tester.pumpAndSettle();
      expect(find.byType(AnalyticsMeasurementDialog), findsNothing);
      final record = (await db.select(db.bodyMeasurements).get()).single;
      expect(record.bodyweightKg, closeTo(75, 0.001));
      expect(record.measuredAt.toUtc(), now.toUtc());
      expect(record.waistCm, isNull);
    },
  );
  testWidgets(
    'bodyweight storage failure retains the input and retries without exposing source errors',
    (tester) async {
      await pump(tester);
      await db.customStatement(
        "CREATE TRIGGER reject_measurement BEFORE INSERT ON body_measurements BEGIN SELECT RAISE(ABORT, 'PRIVATE_SQL'); END",
      );
      await tap(tester, 'home_log_bodyweight_action');
      await tester.enterText(
        find.byKey(const ValueKey('measurement_bodyweightKg')),
        '75',
      );
      await tester.tap(find.byKey(const ValueKey('measurement_save')));
      await tester.pumpAndSettle();
      expect(
        find.text(AppErrorStrings.analyticsMeasurementFailed),
        findsOneWidget,
      );
      expect(find.textContaining('PRIVATE_SQL'), findsNothing);
      expect(await db.select(db.bodyMeasurements).get(), isEmpty);
      await db.customStatement('DROP TRIGGER reject_measurement');
      await tester.tap(find.byKey(const ValueKey('measurement_save')));
      await tester.pumpAndSettle();
      expect(
        (await db.select(db.bodyMeasurements).get()).single.bodyweightKg,
        75,
      );
    },
  );
  testWidgets('bodyweight unit failure presents retry before allowing entry', (
    tester,
  ) async {
    units = AsyncError(AnalyticsQueryFailure.unavailable, StackTrace.empty);
    await pump(tester);
    await tap(tester, 'home_log_bodyweight_action');
    expect(find.byType(TextField), findsNothing);
    units = const AsyncData(PreferredUnit.imperial);
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.retry).last);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('measurement_bodyweightKg')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AnalyticsMeasurementDialog),
        matching: find.textContaining('lbs'),
      ),
      findsOneWidget,
    );
  });
  testWidgets(
    'Progress Photo opens the named capture route as an enabled action',
    (tester) async {
      await pump(tester);
      await tap(tester, 'home_progress_photo_action');
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        AppRoutes.progressCapture().path,
      );
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      '320px at 2x text has usable cards and bodyweight entry in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        await pump(
          tester,
          logs: [log(100)],
          plateauStream: Stream.value([evaluation(PlateauOutcome.plateau)]),
          width: 320,
          scale: 2,
          dark: dark,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_plateau_signal')),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await preview(tester, dark ? 'signals_dark' : 'signals_light');
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_volume_signal')),
          -120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await preview(tester, dark ? 'volume_dark' : 'volume_light');
        await tap(tester, 'home_log_bodyweight_action');
        await preview(tester, dark ? 'bodyweight_dark' : 'bodyweight_light');
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();
        await tap(tester, 'home_progress_photo_action');
        expect(
          router.routerDelegate.currentConfiguration.last.matchedLocation,
          AppRoutes.progressCapture().path,
        );
      },
    );
  }
}

class _Profile extends ProfileController {
  @override
  Future<ProfileState> build() async => const ProfileState(isLoading: false);
}

class _Programmes extends ProgrammeLibraryController {
  @override
  Future<ProgrammeLibraryState> build() async =>
      const ProgrammeLibraryState(items: [], isLoading: false);
}

class _History extends WorkoutHistoryController {
  @override
  Future<WorkoutHistoryState> build() async => WorkoutHistoryState(
    items: [
      WorkoutHistoryListItem(
        sessionId: 'history-session',
        name: 'Workout',
        source: SessionSource.standalone,
        completedAt: DateTime(2026, 11, 1, 12),
        durationSeconds: null,
        exerciseCount: 1,
      ),
    ],
    isLoading: false,
  );
}
