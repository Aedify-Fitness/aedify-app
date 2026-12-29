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
  ExerciseDetailViewData detail(ExerciseLoggingType type) =>
      ExerciseDetailViewData(
        id: 1639,
        name: 'Dead Hang',
        difficulty: null,
        primaryMuscles: const [],
        muscleGroups: const {BodymapBucket.back},
        category: null,
        modality: ExerciseModality.strength,
        equipment: null,
        force: null,
        mechanic: null,
        grips: const [],
        steps: const [],
        videos: const [],
        isFavorite: false,
        isSubstitutedOut: false,
        loggingType: type,
      );

  ExerciseHistorySession session(
    String id,
    int daysAgo,
    List<(int, double?)> sets,
  ) => ExerciseHistorySession(
    sessionId: id,
    workoutName: 'Grip',
    completedAt: now.subtract(Duration(days: daysAgo)),
    exercises: [
      WorkoutHistoryExerciseItem(
        id: 'm-$id',
        exerciseId: 1639,
        exerciseName: 'Dead Hang',
        sortOrder: 0,
        sets: [
          for (final (i, (seconds, kg)) in sets.indexed)
            WorkoutHistorySetItem(
              id: '$id-$i',
              setIndex: i,
              setType: SetType.working,
              completed: true,
              skipped: false,
              actualDurationSeconds: seconds,
              actualWeightKg: kg,
              loggingType: kg == null
                  ? ExerciseLoggingType.duration
                  : ExerciseLoggingType.durationWeight,
            ),
        ],
      ),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    ExerciseLoggingType type,
    List<ExerciseHistorySession> history,
  ) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.exerciseDetailControllerProvider.overrideWith(
            (ref, id) async => detail(type),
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
          home: const AnalyticsExerciseHistoryScreen(exerciseId: 1639),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String tile(WidgetTester tester, int i) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(ValueKey('exercise_history_best_$i')),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data)
      .join('|');

  testWidgets('holds chart the longest hold and show hold records', (
    tester,
  ) async {
    await pump(tester, ExerciseLoggingType.duration, [
      session('a', 14, [(30, null), (75, null)]),
      session('b', 7, [(60, null), (60, null), (60, null)]),
    ]);
    final chart = tester.widget<ExerciseHistoryChart>(
      find.byType(ExerciseHistoryChart),
    );
    expect(chart.primary.map((p) => p.value), [75, 60]);
    expect(chart.secondary.map((p) => p.value), [105, 180]);
    expect(chart.metric.format(75), '1:15');
    expect(find.text(ExerciseHistoryStrings.bestEstimatedMax), findsNothing);
    expect(find.byType(AnalyticsPlateauPanel), findsNothing);
    expect(
      tile(tester, 0),
      startsWith('${ExerciseHistoryStrings.longestHold}|1:15|'),
    );
    expect(
      tile(tester, 1),
      startsWith('${ExerciseHistoryStrings.longestSession}|3:00|'),
    );
    expect(
      tile(tester, 2),
      startsWith('${ExerciseHistoryStrings.mostHolds}|3 holds|'),
    );
    expect(
      tile(tester, 3),
      '${ExerciseHistoryStrings.totalTime}|4:45|'
      '${ExerciseHistoryStrings.sessionCount(2)}',
    );
    // Session rows list each hold and end with the longest one.
    expect(find.text('0:30 · 1:15'), findsOneWidget);
    expect(find.text('1:00 · 1:00 · 1:00'), findsOneWidget);
  });

  testWidgets('weighted holds show the weight and a heaviest hold record', (
    tester,
  ) async {
    await pump(tester, ExerciseLoggingType.durationWeight, [
      session('a', 7, [(60, 10), (40, 25)]),
    ]);
    expect(
      tile(tester, 0),
      startsWith('${ExerciseHistoryStrings.longestHold}|10 kg × 1:00|'),
    );
    expect(
      tile(tester, 2),
      startsWith('${ExerciseHistoryStrings.heaviestHold}|25 kg × 0:40|'),
    );
    expect(find.text('10×1:00 · 25×0:40'), findsOneWidget);
  });

  testWidgets('a strength exercise logged by reps keeps the strength page', (
    tester,
  ) async {
    await pump(tester, ExerciseLoggingType.repsOnly, const []);
    expect(find.text(ExerciseHistoryStrings.bestEstimatedMax), findsOneWidget);
    expect(find.text(ExerciseHistoryStrings.longestHold), findsNothing);
  });
}
