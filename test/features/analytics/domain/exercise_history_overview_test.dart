import 'package:aedify/features/analytics/domain/exercise_history_overview.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);

  WorkoutHistorySetItem set(
    double? kg,
    int? reps, {
    SetType type = SetType.working,
    bool completed = true,
    bool skipped = false,
    int index = 0,
  }) => WorkoutHistorySetItem(
    id: 'set-$index-$kg-$reps',
    setIndex: index,
    setType: type,
    completed: completed,
    skipped: skipped,
    actualWeightKg: kg,
    actualReps: reps,
    loggingType: kg == null
        ? ExerciseLoggingType.repsOnly
        : ExerciseLoggingType.repsWeight,
  );

  ExerciseHistorySession session(
    String id,
    DateTime date,
    List<WorkoutHistorySetItem> sets,
  ) => ExerciseHistorySession(
    sessionId: id,
    workoutName: 'Push',
    completedAt: date,
    exercises: [
      WorkoutHistoryExerciseItem(
        id: 'member-$id',
        exerciseId: 4,
        exerciseName: 'Bench press',
        sortOrder: 0,
        sets: sets,
      ),
    ],
  );

  test('counts completed working sets only', () {
    final overview = ExerciseHistoryOverview.from(
      [
        session('a', now, [
          set(40, 10, type: SetType.warmup),
          set(80, 8, index: 1),
          set(85, 5, index: 2, skipped: true),
          set(90, null, index: 3, completed: false),
        ]),
      ],
      range: ExerciseHistoryRange.allTime,
      now: now,
    );

    final only = overview.sessions.single;
    expect(only.sets, hasLength(1));
    expect(only.topSetKg, 80);
    expect(only.volumeKg, 640);
    expect(only.bestEstimatedMaxKg, closeTo(80 * (1 + 8 / 30), 1e-9));
  });

  test('e1RM ignores sets over 10 reps but they still count as reps', () {
    final overview = ExerciseHistoryOverview.from(
      [
        session('a', now, [set(60, 12)]),
      ],
      range: ExerciseHistoryRange.allTime,
      now: now,
    );

    expect(overview.bestEstimatedMax, isNull);
    expect(overview.estimatedMaxTrend, isEmpty);
    expect(overview.topSetTrend.single.value, 60);
    expect(overview.mostReps!.reps, 12);
    expect(overview.mostReps!.weightKg, 60);
  });

  test('finds each best with its date and keeps the earliest on ties', () {
    final early = now.subtract(const Duration(days: 20));
    final mid = now.subtract(const Duration(days: 10));
    final overview = ExerciseHistoryOverview.from(
      [
        session('late', now, [set(85, 3), set(80, 8, index: 1)]),
        session('early', early, [set(85, 3), set(70, 12, index: 1)]),
        session('mid', mid, [set(85, 4), set(60, 10, index: 1)]),
      ],
      range: ExerciseHistoryRange.allTime,
      now: now,
    );

    expect(overview.sessions.map((s) => s.sessionId), ['late', 'mid', 'early']);
    expect(overview.heaviestSet!.weightKg, 85);
    expect(overview.heaviestSet!.reps, 4);
    expect(overview.heaviestSet!.date, mid);
    expect(overview.mostReps!.reps, 12);
    expect(overview.mostReps!.date, early);
    expect(overview.bestVolume!.valueKg, 85 * 3 + 70 * 12);
    expect(overview.bestVolume!.date, early);
    expect(overview.bestEstimatedMax!.date, now);
    expect(overview.estimatedMaxTrend.first.date, early);
  });

  test('ranges cut off by calendar month and all time keeps everything', () {
    final history = [
      session('now', now, [set(80, 5)]),
      session('two-months', DateTime(2026, 10, 15), [set(80, 5)]),
      session('five-months', DateTime(2026, 7, 21), [set(80, 5)]),
      session('old', DateTime(2025, 1, 1), [set(80, 5)]),
    ];
    int count(ExerciseHistoryRange range) => ExerciseHistoryOverview.from(
      history,
      range: range,
      now: now,
    ).sessions.length;

    expect(count(ExerciseHistoryRange.oneMonth), 1);
    expect(count(ExerciseHistoryRange.threeMonths), 2);
    expect(count(ExerciseHistoryRange.sixMonths), 3);
    expect(count(ExerciseHistoryRange.allTime), 4);
  });

  test('reps-only sets report reps without weight or e1RM', () {
    final overview = ExerciseHistoryOverview.from(
      [
        session('a', now, [set(null, 15)]),
      ],
      range: ExerciseHistoryRange.allTime,
      now: now,
    );

    expect(overview.mostReps!.reps, 15);
    expect(overview.mostReps!.weightKg, isNull);
    expect(overview.heaviestSet, isNull);
    expect(overview.bestVolume, isNull);
    expect(overview.bestEstimatedMax, isNull);
  });

  test('distance sessions give longest set, session total and best pace', () {
    WorkoutHistorySetItem run(int i, double metres, {int? seconds}) =>
        WorkoutHistorySetItem(
          id: 'r$i',
          setIndex: i,
          setType: SetType.working,
          completed: true,
          skipped: false,
          actualDistanceMeters: metres,
          actualDurationSeconds: seconds,
          loggingType: ExerciseLoggingType.distance,
        );
    ExerciseHistorySession runs(
      String id,
      int day,
      List<WorkoutHistorySetItem> sets,
    ) => ExerciseHistorySession(
      sessionId: id,
      workoutName: 'Row',
      completedAt: DateTime(2026, 12, day),
      exercises: [
        WorkoutHistoryExerciseItem(
          id: 'row-$id',
          exerciseId: 1112,
          exerciseName: 'Row',
          sortOrder: 0,
          sets: sets,
        ),
      ],
    );
    final overview = ExerciseHistoryOverview.from(
      [
        // 2 km in 8:00 is 4:00 /km.
        runs('a', 1, [run(0, 500), run(1, 2000, seconds: 480)]),
        // 1 km in 3:50 is faster; 3 km total but a shorter longest set.
        runs('b', 8, [run(0, 1000, seconds: 230), run(1, 1000), run(2, 1000)]),
      ],
      range: ExerciseHistoryRange.allTime,
      now: DateTime(2026, 12, 20),
    );
    final newest = overview.sessions.first;
    expect(newest.totalDistanceMeters, 3000);
    expect(newest.longestSetMeters, 1000);
    expect(overview.longestSet!.distanceMeters, 2000);
    expect(overview.longestSet!.date, DateTime(2026, 12, 1));
    expect(overview.longestSession!.distanceMeters, 3000);
    expect(overview.bestPace!.secondsPerMetre, closeTo(0.23, 1e-9));
    expect(overview.bestPace!.date, DateTime(2026, 12, 8));
    expect(overview.totalDistanceMeters, 5500);
    expect(overview.totalDistanceTrend.map((p) => p.value), [2500, 3000]);
    expect(overview.longestSetTrend.map((p) => p.value), [2000, 1000]);
    // Strength numbers stay empty for distance work.
    expect(overview.bestEstimatedMax, isNull);
    expect(overview.bestVolume, isNull);
  });

  group('holds', () {
    WorkoutHistorySetItem hold(int i, int seconds, {double? kg}) =>
        WorkoutHistorySetItem(
          id: 'h$i-$seconds-$kg',
          setIndex: i,
          setType: SetType.working,
          completed: true,
          skipped: false,
          actualDurationSeconds: seconds,
          actualWeightKg: kg,
          loggingType: kg == null
              ? ExerciseLoggingType.duration
              : ExerciseLoggingType.durationWeight,
        );

    ExerciseHistoryOverview overview(
      List<(int, List<WorkoutHistorySetItem>)> days,
    ) => ExerciseHistoryOverview.from(
      [
        for (final (day, sets) in days)
          session('s$day', DateTime(2026, 12, day), sets),
      ],
      range: ExerciseHistoryRange.allTime,
      now: now,
    );

    test('longest hold, most time, most holds and totals', () {
      final o = overview([
        (1, [hold(0, 30), hold(1, 75)]),
        (8, [hold(0, 60), hold(1, 60), hold(2, 60)]),
        // A later tie does not replace the earlier record.
        (15, [hold(0, 75)]),
      ]);
      expect(o.longestHold!.seconds, 75);
      expect(o.longestHold!.date, DateTime(2026, 12, 1));
      expect(o.longestHold!.weightKg, isNull);
      expect(o.mostHoldTime!.seconds, 180);
      expect(o.mostHoldTime!.date, DateTime(2026, 12, 8));
      expect(o.mostHolds!.count, 3);
      expect(o.heaviestHold, isNull);
      expect(o.totalHoldSeconds, 360);
      expect(o.longestHoldTrend.map((p) => p.value), [75, 60, 75]);
      expect(o.holdTimeTrend.map((p) => p.value), [105, 180, 75]);
      expect(o.sessions.first.longestHoldSeconds, 75);
      // Strength records stay empty for holds.
      expect(o.bestEstimatedMax, isNull);
      expect(o.heaviestSet, isNull);
      expect(o.mostReps, isNull);
    });

    test('weighted: longest time wins, a tie goes to the heavier hold', () {
      final o = overview([
        (1, [hold(0, 60, kg: 10), hold(1, 40, kg: 25)]),
        (8, [hold(0, 60, kg: 20), hold(1, 45, kg: 25)]),
      ]);
      expect(o.longestHold!.seconds, 60);
      expect(o.longestHold!.weightKg, 20);
      expect(o.longestHold!.date, DateTime(2026, 12, 8));
      // Heaviest weight wins; a tie goes to the longer hold.
      expect(o.heaviestHold!.weightKg, 25);
      expect(o.heaviestHold!.seconds, 45);
      expect(o.heaviestHold!.date, DateTime(2026, 12, 8));
    });
  });
}
