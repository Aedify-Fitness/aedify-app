import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/bodymap/domain/bodymap_body.dart';
import 'package:aedify/features/bodymap/application/bodymap_body_provider.dart';
import 'package:aedify/features/bodymap/presentation/widgets/bodymap_figure.dart';
import 'package:aedify/features/analytics/domain/strength_baseline.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'dart:async';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/analytics/analytics_strings.dart';
import 'package:aedify/features/analytics/application/analytics_providers.dart';
import 'package:aedify/features/analytics/application/analytics_insights_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_insights.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/domain/analytics_set_log.dart';
import 'package:aedify/features/analytics/presentation/analytics_screen.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_components.dart';
import 'package:aedify/features/analytics/presentation/analytics_exercise_history_screen.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/stats_strings.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/plateau_detection/domain/plateau_evaluation.dart';
import 'package:go_router/go_router.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/analytics/domain/exercise_history_overview.dart';
import 'package:aedify/features/analytics/exercise_history_strings.dart';
import 'package:aedify/features/analytics/presentation/widgets/exercise_history_chart.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/shared/domain/set_type.dart';

void main() {
  final now = DateTime(2026, 10, 26, 12);
  List<AnalyticsSetLog> logs({int count = 4, bool high = false}) => [
    for (var i = 0; i < count; i++)
      AnalyticsSetLog(
        id: 'set-$i',
        sessionId: 'session-$i',
        sessionExerciseId: 'member-$i',
        exerciseId: 1,
        exerciseName: 'Fixture bench press',
        source: SessionSource.standalone,
        performedAt: now.subtract(Duration(days: count - i - 1)),
        completedAt: now,
        updatedAt: now,
        setIndex: 0,
        modality: ExerciseModality.strength,
        loggingType: ExerciseLoggingType.repsWeight,
        actualWeightKg: i == 0 ? 90 : 100,
        actualReps: high ? 11 : 5,
      ),
  ];
  List<ExerciseHistorySession> sessionsFrom(Iterable<AnalyticsSetLog> logs) => [
    for (final log in logs)
      ExerciseHistorySession(
        sessionId: log.sessionId,
        workoutName: 'Fixture workout',
        completedAt: log.performedAt,
        exercises: [
          WorkoutHistoryExerciseItem(
            id: log.sessionExerciseId,
            exerciseId: log.exerciseId,
            exerciseName: log.exerciseName ?? '',
            sortOrder: 0,
            sets: [
              WorkoutHistorySetItem(
                id: log.id,
                setIndex: log.setIndex,
                setType: SetType.working,
                completed: true,
                skipped: false,
                actualReps: log.actualReps,
                actualWeightKg: log.actualWeightKg,
                exerciseId: log.exerciseId,
                loggingType: log.loggingType,
              ),
            ],
          ),
        ],
      ),
  ];
  Future<void> pump(
    WidgetTester tester, {
    List<AnalyticsSetLog>? evidence,
    List<AnalyticsSetLog> warmups = const [],
    List<StrengthBaseline> baselines = const [],
    Object? baselineFailure,
    bool dark = false,
    double scale = 1,
    double width = 390,
    bool detail = false,
    Object? failure,
    bool loading = false,
    PreferredUnit unit = PreferredUnit.metric,
    List<WorkoutHistoryListItem> workouts = const [],
    List<PlateauEvaluation> plateaus = const [],
  }) async {
    tester.view.resetPhysicalSize();
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        StrengthBaselineProviders.baselines.overrideWith(
          (ref) => baselineFailure == null
              ? Stream.value(baselines)
              : Stream.error(baselineFailure),
        ),
        AnalyticsViewProviders.unitsProvider.overrideWithValue(AsyncData(unit)),
        BodymapBodyProvider.body.overrideWithValue(BodymapBody.female),
        AnalyticsInsightsProviders.data.overrideWith(
          (_, _) async => AnalyticsInsights(measurements: [], adherence: []),
        ),
        PlateauProviders.clockProvider.overrideWithValue(() => now),
        AnalyticsProviders.completedWorkingSetsProvider.overrideWith(
          (ref, query) => loading
              ? const Stream.empty()
              : failure != null
              ? Stream.error(failure)
              : Stream.value(
                  [
                        ...(evidence ?? logs()),
                        if (query.includeWarmups) ...warmups,
                      ]
                      .where(
                        (log) =>
                            query.exerciseId == null ||
                            query.exerciseId == log.exerciseId,
                      )
                      .toList(),
                ),
        ),
        AnalyticsViewProviders.recentWorkoutsProvider.overrideWith(
          (ref) async => workouts,
        ),
        AnalyticsViewProviders.historyProvider.overrideWith(
          (ref, id) async => sessionsFrom(
            (evidence ?? logs()).where((log) => log.exerciseId == id),
          ),
        ),
        AppProviders.exerciseDetailControllerProvider.overrideWith(
          (ref, id) async => null,
        ),
        PlateauProviders.evaluationsProvider.overrideWith(
          (ref) => Stream.value(plateaus),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: detail
          ? '/analytics/exercises/1'
          : AppRoutes.analytics().path,
      routes: [
        GoRoute(
          path: AppRoutes.analytics().path,
          name: AppRoutes.analytics().name,
          builder: (_, _) => const AnalyticsScreen(),
        ),
        GoRoute(
          path: AppRoutes.analyticsExerciseHistory().path,
          name: AppRoutes.analyticsExerciseHistory().name,
          builder: (_, state) => AnalyticsExerciseHistoryScreen(
            exerciseId: int.tryParse(state.pathParameters['id'] ?? ''),
          ),
        ),
        GoRoute(
          path: AppRoutes.logWorkout().path,
          name: AppRoutes.logWorkout().name,
          builder: (_, _) => const Scaffold(body: Text('Test workout entry')),
        ),
        GoRoute(
          path: AppRoutes.workoutHistoryDetail().path,
          name: AppRoutes.workoutHistoryDetail().name,
          builder: (_, state) => Scaffold(
            body: Text('Test detail ${state.pathParameters['sessionId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
        ),
      ),
    );
    if (loading) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows muscles trained and can add warm-ups to volume', (
    tester,
  ) async {
    AnalyticsSetLog set(String id, double weight) => AnalyticsSetLog(
      id: id,
      sessionId: 's',
      sessionExerciseId: 'm',
      exerciseId: 1,
      exerciseName: 'Fixture bench press',
      source: SessionSource.standalone,
      performedAt: now,
      completedAt: now,
      updatedAt: now,
      setIndex: 0,
      modality: ExerciseModality.strength,
      loggingType: ExerciseLoggingType.repsWeight,
      actualWeightKg: weight,
      actualReps: 5,
      muscleGroups: const {BodymapBucket.chest},
    );
    await pump(tester, evidence: [set('w', 100)], warmups: [set('u', 40)]);
    await reveal(tester, find.byKey(const ValueKey('stats_include_warmups')));
    expect(find.text('500'), findsWidgets);
    expect(find.text('700'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('stats_include_warmups')));
    await tester.pumpAndSettle();
    expect(find.text('700'), findsWidgets);
    await reveal(tester, find.byKey(const ValueKey('stats_muscles')));
    expect(find.text(StatsStrings.muscleSets('Chest', 1)), findsOneWidget);
    expect(find.byType(BodymapFigure), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    for (final unit in PreferredUnit.values) {
      testWidgets(
        'profile-only maxes open actual exercise trends, dark=$dark unit=$unit',
        (tester) async {
          final baselines = [
            StrengthBaseline(
              exerciseId: 4,
              exerciseName: 'Barbell Bench Press',
              weightKg: 80,
              recordedAt: now,
            ),
            StrengthBaseline(
              exerciseId: 8,
              exerciseName: 'Barbell Squat',
              weightKg: 120,
              recordedAt: now,
            ),
            StrengthBaseline(
              exerciseId: 39,
              exerciseName: 'Barbell Deadlift',
              weightKg: 140,
              recordedAt: now,
            ),
          ];
          await pump(
            tester,
            evidence: [],
            baselines: baselines,
            unit: unit,
            dark: dark,
            width: 320,
            scale: 2,
          );
          await reveal(tester, find.text(AnalyticsStrings.startingStrength));
          expect(find.text(AnalyticsStrings.startingStrength), findsOneWidget);
          for (final baseline in baselines) {
            final link = find.byKey(
              ValueKey('strength_baseline_${baseline.exerciseId}'),
            );
            await tester.ensureVisible(link);
            await tester.pumpAndSettle();
            await tester.tap(link);
            await tester.pumpAndSettle();
            expect(
              find.text(ExerciseHistoryStrings.title(baseline.exerciseName)),
              findsOneWidget,
            );
            final chartFinder = find.byType(ExerciseHistoryChart);
            await reveal(tester, chartFinder);
            final chart = tester.widget<ExerciseHistoryChart>(chartFinder);
            expect(chart.primary, isEmpty);
            expect(chart.reference!.value, baseline.weightKg);
            expect(chart.metric.display(100), unit.toDisplayWeight(100));
            expect(
              find.text(ExerciseHistoryStrings.profileMax),
              findsOneWidget,
            );
            expect(find.byType(LineChart), findsOneWidget);
            expect(tester.takeException(), isNull);
            final context = tester.element(
              find.byType(AnalyticsExerciseHistoryScreen),
            );
            GoRouter.of(context).pop();
            await tester.pumpAndSettle();
          }
        },
      );
    }
  }
  testWidgets(
    'baseline failures are safe and offer retry without hiding training analytics',
    (tester) async {
      await pump(
        tester,
        evidence: [],
        baselineFailure: StateError('PRIVATE_MAX_SENTINEL'),
      );
      expect(find.text(AppErrorStrings.analyticsLoadFailed), findsOneWidget);
      expect(find.textContaining('PRIVATE_MAX_SENTINEL'), findsNothing);
      expect(find.text(AppStrings.retry), findsOneWidget);
      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('empty dashboard guides into local workout entry', (
    tester,
  ) async {
    await pump(tester, evidence: []);
    expect(find.text(AnalyticsStrings.emptyTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.logWorkout));
    await tester.pumpAndSettle();
    expect(find.text('Test workout entry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('loading and safe retry states never expose raw failure text', (
    tester,
  ) async {
    await pump(tester, loading: true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pump(tester, failure: StateError('PRIVATE_SOURCE_SENTINEL'));
    expect(find.text(AppErrorStrings.analyticsLoadFailed), findsOneWidget);
    expect(find.textContaining('PRIVATE_SOURCE_SENTINEL'), findsNothing);
    expect(find.text(AppStrings.retry), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final dark in [false, true]) {
    testWidgets('dashboard and drilldown fit 320px / 2x text, dark=$dark', (
      tester,
    ) async {
      await pump(tester, dark: dark, scale: 2, width: 320);
      await reveal(tester, find.byKey(const ValueKey('analytics_exercise_1')));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('analytics_exercise_1')));
      await tester.pumpAndSettle();
      expect(
        find.text(ExerciseHistoryStrings.title('Fixture bench press')),
        findsOneWidget,
      );
      await reveal(tester, find.text(ExerciseHistoryStrings.workingSetsOnly));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('history bests and sessions use imperial units', (tester) async {
    await pump(tester, detail: true, unit: PreferredUnit.imperial);
    final best = find.byKey(const ValueKey('exercise_history_best_0'));
    await reveal(tester, best);
    expect(
      find.descendant(of: best, matching: find.textContaining('lb')),
      findsOneWidget,
    );
    expect(find.text(ExerciseHistoryStrings.bestEstimatedMax), findsOneWidget);
    await reveal(
      tester,
      find.byKey(const ValueKey('exercise_history_session_session-3')),
    );
    await tester.tap(
      find.byKey(const ValueKey('exercise_history_session_session-3')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test detail session-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('higher rep sets are left out of the estimated 1RM', (
    tester,
  ) async {
    await pump(tester, detail: true, evidence: logs(high: true));
    expect(find.text(ExerciseHistoryStrings.chartEmpty), findsNothing);
    final chart = tester.widget<ExerciseHistoryChart>(
      find.byType(ExerciseHistoryChart),
    );
    expect(chart.primary, isEmpty);
    expect(chart.secondary, hasLength(4));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'single-point and dense series render without layout/runtime failures',
    (tester) async {
      await pump(tester, detail: true, evidence: logs(count: 1));
      expect(find.byType(LineChart), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, detail: true, evidence: logs(count: 250), width: 768);
      await tester.tap(
        find.byKey(
          ValueKey(
            'exercise_history_range_${ExerciseHistoryRange.allTime.index}',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chart = tester.widget<ExerciseHistoryChart>(
        find.byType(ExerciseHistoryChart),
      );
      expect(chart.primary, hasLength(250));
      expect(tester.takeException(), isNull);
    },
  );

  group('Stats v2 overview', () {
    String text(WidgetTester tester, Key key) => tester
        .widgetList<Text>(
          find.descendant(of: find.byKey(key), matching: find.byType(Text)),
        )
        .map((widget) => widget.data)
        .join(' ');

    testWidgets('one range control drives the tiles and their caption', (
      tester,
    ) async {
      await pump(
        tester,
        evidence: [
          ...logs(),
          // Six weeks ago: inside 12 weeks, outside 4 weeks.
          for (final log in logs(count: 1))
            AnalyticsSetLog(
              id: 'older',
              sessionId: 'older-session',
              sessionExerciseId: 'older-member',
              exerciseId: log.exerciseId,
              exerciseName: log.exerciseName,
              source: log.source,
              performedAt: now.subtract(const Duration(days: 42)),
              completedAt: now,
              updatedAt: now,
              setIndex: 0,
              modality: log.modality,
              loggingType: log.loggingType,
              actualWeightKg: 80,
              actualReps: 5,
            ),
        ],
      );
      // Opens on 4 weeks.
      expect(text(tester, const ValueKey('stats_kpi_sessions')), contains('4'));
      expect(text(tester, const ValueKey('stats_kpi_sets')), contains('4'));
      expect(
        find.text(StatsStrings.rangeCaption(AnalyticsRange.fourWeeks)),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('analytics_range_twelveWeeks')),
      );
      await tester.pumpAndSettle();
      expect(text(tester, const ValueKey('stats_kpi_sessions')), contains('5'));
      expect(
        find.text(StatsStrings.rangeCaption(AnalyticsRange.twelveWeeks)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    WorkoutHistoryListItem workout(String id, DateTime completedAt) =>
        WorkoutHistoryListItem(
          sessionId: id,
          name: 'Fixture $id',
          source: SessionSource.standalone,
          completedAt: completedAt,
          durationSeconds: 3000,
          exerciseCount: 1,
        );
    final history = [
      workout('session-3', now),
      workout('session-1', now.subtract(const Duration(days: 2))),
      workout('session-0', now.subtract(const Duration(days: 3))),
    ];
    Future<void> openHistory(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('stats_history_tab')));
      await tester.pumpAndSettle();
    }

    testWidgets('History switch shows the month and its workouts', (
      tester,
    ) async {
      await pump(tester, workouts: history);
      await openHistory(tester);
      expect(find.byKey(const ValueKey('stats_history_month')), findsOneWidget);
      expect(find.text('October'), findsOneWidget);
      expect(find.text(StatsStrings.workoutCount(3)), findsOneWidget);
      // Overview sections are gone.
      expect(find.byKey(const ValueKey('stats_kpi_sets')), findsNothing);
      final card = find.byKey(
        const ValueKey('stats_history_workout_session-1'),
      );
      await reveal(tester, card);
      for (final part in ['50 min', '0.5 t', '1 set', 'Sat 24']) {
        expect(
          find.descendant(of: card, matching: find.text(part)),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: card, matching: find.byType(AnalyticsTag)),
        findsOneWidget,
      );
      // The first exposure is a baseline, so no record badge.
      final baseline = find.byKey(
        const ValueKey('stats_history_workout_session-0'),
      );
      await reveal(tester, baseline);
      expect(
        find.descendant(of: baseline, matching: find.byType(AnalyticsTag)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('stats_history_workout_session-3')),
          matching: find.text(StatsStrings.today),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('trained days are tappable and today is marked', (
      tester,
    ) async {
      await pump(tester, workouts: history);
      await openHistory(tester);
      final trained = tester.getSemantics(
        find.byKey(const ValueKey('stats_history_day_24')),
      );
      expect(trained.label, contains('trained'));
      final today = tester.getSemantics(
        find.byKey(const ValueKey('stats_history_day_26')),
      );
      expect(today.label, contains('today'));
      final rest = tester.getSemantics(
        find.byKey(const ValueKey('stats_history_day_25')),
      );
      expect(rest.label, isNot(contains('trained')));
      await tester.tap(find.byKey(const ValueKey('stats_history_day_23')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('month arrows step back to older workouts only', (
      tester,
    ) async {
      await pump(
        tester,
        workouts: [...history, workout('old', DateTime(2026, 9, 3, 9))],
      );
      await openHistory(tester);
      IconButton arrow(String key) => tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(IconButton),
        ),
      );
      expect(arrow('stats_history_next').onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('stats_history_previous')));
      await tester.pumpAndSettle();
      expect(find.text('September'), findsOneWidget);
      expect(find.text(StatsStrings.workoutCount(1)), findsOneWidget);
      expect(
        find.byKey(const ValueKey('stats_history_workout_old')),
        findsOneWidget,
      );
      expect(arrow('stats_history_previous').onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('stats_history_next')));
      await tester.pumpAndSettle();
      expect(find.text('October'), findsOneWidget);
    });

    testWidgets('a month with no workouts says so', (tester) async {
      await pump(tester, workouts: [workout('old', DateTime(2026, 9, 3, 9))]);
      await openHistory(tester);
      expect(find.text(StatsStrings.noWorkoutsThisMonth), findsOneWidget);
      expect(find.text(StatsStrings.workoutCount(0)), findsOneWidget);
    });

    testWidgets('no history offers to log a workout', (tester) async {
      await pump(tester);
      await openHistory(tester);
      expect(find.byKey(const ValueKey('stats_history_empty')), findsOneWidget);
      expect(find.text(AppStrings.noWorkoutHistoryYet), findsOneWidget);
    });

    testWidgets('a workout card opens its detail', (tester) async {
      await pump(tester, workouts: history);
      await openHistory(tester);
      final card = find.byKey(
        const ValueKey('stats_history_workout_session-3'),
      );
      await reveal(tester, card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Test detail session-3'), findsOneWidget);
    });

    testWidgets('See all on Overview switches to History', (tester) async {
      await pump(tester, workouts: history);
      final all = find.byKey(const ValueKey('stats_recent_workouts_all'));
      await reveal(tester, all);
      await tester.tap(all);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats_history_month')), findsOneWidget);
      // Each tab starts at the top.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('stats_overview_tab'))).dy,
        lessThan(200),
      );
      await tester.tap(find.byKey(const ValueKey('stats_overview_tab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stats_history_month')), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets('History fits 320 wide at 2x text (dark: $dark)', (
        tester,
      ) async {
        await pump(tester, workouts: history, width: 320, scale: 2, dark: dark);
        await openHistory(tester);
        await reveal(
          tester,
          find.byKey(const ValueKey('stats_history_workout_session-0')),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('exercise rows show the latest estimate and its change', (
      tester,
    ) async {
      await pump(tester);
      final row = find.byKey(const ValueKey('analytics_exercise_1'));
      await reveal(tester, row);
      // 90 kg then three sessions at 100 kg (x5): Epley 105 -> 116.7 kg.
      // The latest only ties the best from two days earlier, so it is flat.
      final rowText = text(tester, const ValueKey('analytics_exercise_1'));
      expect(rowText, contains('116.7 kg'));
      expect(rowText, contains(StatsStrings.flatFor(1)));
    });

    testWidgets('recent workouts show totals and a PR badge', (tester) async {
      WorkoutHistoryListItem workout(String id, int day) =>
          WorkoutHistoryListItem(
            sessionId: id,
            name: 'Fixture $id',
            source: SessionSource.standalone,
            completedAt: now.subtract(Duration(days: day)),
            durationSeconds: 3000,
            exerciseCount: 1,
          );
      await pump(
        tester,
        workouts: [workout('session-1', 2), workout('session-0', 3)],
      );
      final record = find.byKey(const ValueKey('stats_workout_session-1'));
      await reveal(tester, record);
      expect(
        find.descendant(of: record, matching: find.text(StatsStrings.pr)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: record,
          matching: find.text('50 min · 1 set · 0.5 t'),
        ),
        findsOneWidget,
      );
      // The first exposure is a baseline, so no PR badge.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('stats_workout_session-0')),
          matching: find.text(StatsStrings.pr),
        ),
        findsNothing,
      );
    });

    testWidgets('a flagged plateau offers a review of the exercise', (
      tester,
    ) async {
      await pump(
        tester,
        plateaus: [
          PlateauEvaluation(
            exerciseId: 1,
            outcome: PlateauOutcome.plateau,
            qualifyingSessions: 4,
            recentSessions: const [],
          ),
        ],
      );
      final review = find.byKey(const ValueKey('plateau_review_1'));
      await reveal(tester, review);
      expect(
        find.text(
          StatsStrings.reviewTitle(
            AnalyticsStrings.reviewPlateau,
            'Fixture bench press',
          ),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('plateau_dismiss_1')), findsOneWidget);
      await tester.tap(review);
      await tester.pumpAndSettle();
      // Evidence first, without advice; history is one tap further.
      expect(find.byKey(const ValueKey('plateau_sheet')), findsOneWidget);
      expect(find.text(StatsStrings.plateauSubtitle), findsOneWidget);
      expect(find.textContaining(StatsStrings.heldPrefix), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('plateau_sheet_history')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('plateau_sheet')), findsNothing);
      expect(find.byType(AnalyticsExerciseHistoryScreen), findsOneWidget);
    });

    testWidgets('deload weeks get a legend and are announced', (tester) async {
      AnalyticsSetLog deload(int daysAgo) => AnalyticsSetLog(
        id: 'deload-$daysAgo',
        sessionId: 'deload-session-$daysAgo',
        sessionExerciseId: 'deload-member-$daysAgo',
        exerciseId: 1,
        exerciseName: 'Fixture bench press',
        source: SessionSource.standalone,
        performedAt: now.subtract(Duration(days: daysAgo)),
        completedAt: now,
        updatedAt: now,
        setIndex: 0,
        modality: ExerciseModality.strength,
        loggingType: ExerciseLoggingType.repsWeight,
        actualWeightKg: 60,
        actualReps: 5,
        isDeload: true,
      );
      await pump(tester, evidence: [...logs(), deload(14)]);
      expect(find.byKey(const ValueKey('stats_deload_legend')), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(StatsStrings.deloadWeeks(1))),
        ),
        findsOneWidget,
      );
    });

    testWidgets('strength history opens one lift directly', (tester) async {
      await pump(
        tester,
        baselines: [
          StrengthBaseline(
            exerciseId: 1,
            exerciseName: 'Fixture bench press',
            weightKg: 80,
            recordedAt: now,
          ),
        ],
      );
      final link = find.byKey(const ValueKey('strength_history_link'));
      await reveal(tester, link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('strength_history_picker')),
        findsNothing,
      );
      expect(find.byType(AnalyticsExerciseHistoryScreen), findsOneWidget);
    });

    testWidgets('strength history asks which lift when there are several', (
      tester,
    ) async {
      await pump(
        tester,
        baselines: [
          for (final (id, name) in [(1, 'Fixture bench press'), (8, 'Squat')])
            StrengthBaseline(
              exerciseId: id,
              exerciseName: name,
              weightKg: 80,
              recordedAt: now,
            ),
        ],
      );
      final link = find.byKey(const ValueKey('strength_history_link'));
      await reveal(tester, link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('strength_history_picker')),
        findsOneWidget,
      );
      expect(find.text(StatsStrings.chooseLift), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('strength_history_pick_1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('strength_history_picker')),
        findsNothing,
      );
      expect(find.byType(AnalyticsExerciseHistoryScreen), findsOneWidget);
    });
  });
}
