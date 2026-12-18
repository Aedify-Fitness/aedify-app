import 'package:aedify/features/programmes/application/plan_overview.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

import '../plan_fixtures.dart';

void main() {
  final now = DateTime(2026, 12, 17);

  test('completion counts done workouts over non-skipped workouts', () {
    final overview = PlanOverview.build(
      aggregate: PlanFixtures.sync().aggregate,
      resolution: PlanFixtures.sync().resolution,
      now: now,
    );

    // 10 completed of 32 scheduled, minus one skipped session.
    expect(overview.completion, closeTo(10 / 31, 1e-9));
    expect(overview.currentWeek, 3);
  });

  test('weeks are done, current or upcoming and flag deloads', () {
    final overview = PlanOverview.build(
      aggregate: PlanFixtures.sync().aggregate,
      resolution: PlanFixtures.sync().resolution,
      now: now,
    );

    expect(overview.weeks.map((week) => week.state), [
      PlanWeekState.done,
      PlanWeekState.done,
      PlanWeekState.current,
      for (var i = 0; i < 5; i++) PlanWeekState.upcoming,
    ]);
    expect(overview.weeks.where((week) => week.isDeload).single.weekNumber, 8);
  });

  test('current week maps seven calendar days around today', () {
    final overview = PlanOverview.build(
      aggregate: PlanFixtures.sync().aggregate,
      resolution: PlanFixtures.sync().resolution,
      now: now,
    );

    expect(overview.weekStart, DateTime(2026, 12, 14));
    expect(overview.weekEnd, DateTime(2026, 12, 20));
    expect(overview.days.map((day) => day.status), [
      PlanDayStatus.done,
      PlanDayStatus.done,
      PlanDayStatus.rest,
      PlanDayStatus.today,
      PlanDayStatus.planned,
      PlanDayStatus.rest,
      PlanDayStatus.rest,
    ]);
    expect(overview.visibleDays.length, 5);
    final today = overview.days[3];
    expect(today.workoutId, PlanFixtures.workoutId(3, 3));
    expect(today.title, 'Upper A · Strength');
    expect(today.exerciseCount, 6);
    expect(today.durationMinutes, 60);
  });

  test('outside the schedule there is no current week or day list', () {
    final sync = PlanFixtures.sync();
    final overview = PlanOverview.build(
      aggregate: sync.aggregate,
      resolution: TodayWorkoutResolution(
        completedWorkoutIds: sync.resolution.completedWorkoutIds,
      ),
      now: now,
    );

    expect(overview.currentWeek, isNull);
    expect(overview.days, isEmpty);
    expect(
      overview.weeks.every((week) => week.state == PlanWeekState.upcoming),
      isTrue,
    );
  });

  test('a skipped session shows as skipped, not as rest', () {
    final sync = PlanFixtures.sync();
    final overview = PlanOverview.build(
      aggregate: sync.aggregate,
      resolution: TodayWorkoutResolution(
        todayFlatIndex: 4 * 7 + 1,
        completedWorkoutIds: sync.resolution.completedWorkoutIds,
      ),
      now: now,
    );

    expect(overview.days.first.status, PlanDayStatus.skipped);
  });
}
