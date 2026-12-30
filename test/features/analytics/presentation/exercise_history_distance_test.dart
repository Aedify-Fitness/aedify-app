import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/analytics/application/analytics_view_providers.dart';
import 'package:aedify/features/analytics/application/strength_baseline_providers.dart';
import 'package:aedify/features/analytics/exercise_history_strings.dart';
import 'package:aedify/features/analytics/presentation/analytics_exercise_history_screen.dart';
import 'package:aedify/features/analytics/presentation/widgets/analytics_plateau_panel.dart';
import 'package:aedify/features/analytics/presentation/widgets/exercise_history_chart.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/plateau_detection/application/plateau_providers.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  const detail = ExerciseDetailViewData(
    id: 1112,
    name: 'Row erg',
    difficulty: null,
    primaryMuscles: [],
    muscleGroups: {BodymapBucket.back},
    category: null,
    modality: ExerciseModality.cardio,
    equipment: null,
    force: null,
    mechanic: null,
    grips: [],
    steps: [],
    videos: [],
    isFavorite: false,
    isSubstitutedOut: false,
    loggingType: ExerciseLoggingType.distance,
  );

  ExerciseHistorySession session(
    String id,
    int daysAgo,
    List<(double, int?)> sets,
  ) => ExerciseHistorySession(
    sessionId: id,
    workoutName: 'Erg',
    completedAt: now.subtract(Duration(days: daysAgo)),
    exercises: [
      WorkoutHistoryExerciseItem(
        id: 'm-$id',
        exerciseId: 1112,
        exerciseName: 'Row erg',
        sortOrder: 0,
        sets: [
          for (final (i, (metres, seconds)) in sets.indexed)
            WorkoutHistorySetItem(
              id: '$id-$i',
              setIndex: i,
              setType: SetType.working,
              completed: true,
              skipped: false,
              actualDistanceMeters: metres,
              actualDurationSeconds: seconds,
              loggingType: ExerciseLoggingType.distance,
            ),
        ],
      ),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    List<ExerciseHistorySession> history,
  ) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        AppProviders.exerciseDetailControllerProvider.overrideWith(
          (ref, id) async => detail,
        ),
        AnalyticsViewProviders.historyProvider.overrideWith(
          (ref, id) async => history,
        ),
        AnalyticsViewProviders.unitsProvider.overrideWithValue(
          const AsyncData(PreferredUnit.metric),
        ),
        StrengthBaselineProviders.baselines.overrideWith(
          (ref) => Stream.value(const []),
        ),
        PlateauProviders.clockProvider.overrideWithValue(() => now),
        PlateauProviders.evaluationsProvider.overrideWith(
          (ref) => Stream.value(const []),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AnalyticsExerciseHistoryScreen(exerciseId: 1112),
      ),
    ),
  );

  testWidgets('distance exercises chart distance and show distance bests', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pump(tester, [
      session('a', 14, [(500, null), (2000, 480)]),
      session('b', 7, [(1000, 230), (1000, null), (1000, null)]),
    ]);
    await tester.pumpAndSettle();

    final chart = tester.widget<ExerciseHistoryChart>(
      find.byType(ExerciseHistoryChart),
    );
    expect(chart.primary.map((p) => p.value), [2500, 3000]);
    expect(chart.secondary.map((p) => p.value), [2000, 1000]);
    expect(chart.reference, isNull);
    expect(find.text(ExerciseHistoryStrings.sessionDistance), findsOneWidget);
    expect(find.text(ExerciseHistoryStrings.bestEstimatedMax), findsNothing);
    expect(find.byType(AnalyticsPlateauPanel), findsNothing);

    String tile(int i) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(ValueKey('exercise_history_best_$i')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .join('|');
    expect(tile(0), startsWith('${ExerciseHistoryStrings.longestSet}|2 km|'));
    expect(
      tile(1),
      startsWith('${ExerciseHistoryStrings.longestSession}|3 km|'),
    );
    expect(tile(2), startsWith('${ExerciseHistoryStrings.bestPace}|3:50 /km|'));
    expect(
      tile(3),
      '${ExerciseHistoryStrings.totalDistance}|5.5 km|'
      '${ExerciseHistoryStrings.sessionCount(2)}',
    );
    // Session rows list each set and end with the session total.
    expect(find.text('500 m · 2 km (8:00)'), findsOneWidget);
    expect(find.text('2.5 km'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without any timed set, best pace asks for a time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pump(tester, [
      session('a', 3, [(400, null)]),
    ]);
    await tester.pumpAndSettle();
    expect(find.text(ExerciseHistoryStrings.paceNeedsTime), findsOneWidget);
  });
}
