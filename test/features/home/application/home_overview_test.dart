import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 17, 9);

  group('HomeStreakSummary', () {
    test('counts through yesterday and marks the last seven days', () {
      final summary = HomeStreakSummary.fromCompletions([
        DateTime(2026, 12, 16, 18),
        DateTime(2026, 12, 16, 7),
        DateTime(2026, 12, 15, 12),
        DateTime(2026, 12, 13, 12),
        DateTime(2026, 12, 1, 12),
      ], now);

      expect(summary.streak, 2);
      // Oldest first: Dec 11 … Dec 17.
      const t = HomeStreakDay.trained;
      const m = HomeStreakDay.missed;
      expect(summary.lastSevenDays, [m, m, t, m, t, t, m]);
      expect(summary.restDays, 0);
      expect(summary.trainedDays, 3);
    });

    test('is empty without history', () {
      final summary = HomeStreakSummary.fromCompletions(const [], now);
      expect(summary.streak, 0);
      expect(summary.lastSevenDays, everyElement(HomeStreakDay.notStarted));
    });
  });

  group('HomeWeekStrip', () {
    final timestamp = DateTime(2026, 12, 1);
    ProgramWorkout workout(String id, int day, {String status = 'planned'}) =>
        ProgramWorkout(
          id: id,
          programId: 'p',
          programWeekId: 'week-2',
          occurrenceRef: id,
          name: id,
          scheduledDayIndex: day,
          status: status,
          createdAt: timestamp,
          updatedAt: timestamp,
        );
    final aggregate = ProgrammeAggregate(
      program: Program(
        id: 'p',
        name: 'Programme',
        source: 'manual',
        creationMethod: 'manual',
        status: 'active',
        active: true,
        weeksTotal: 4,
        daysPerWeek: 4,
        goalTagsJson: '[]',
        equipmentJson: '[]',
        imported: false,
        sourceFileRetained: false,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
      templates: const [],
      weeks: const [
        ProgramWeek(id: 'week-1', programId: 'p', weekNumber: 1),
        ProgramWeek(id: 'week-2', programId: 'p', weekNumber: 2),
      ],
      workouts: [
        workout('a', 0),
        workout('b', 1),
        workout('c', 3),
        workout('d', 4, status: 'skipped'),
        workout('e', 5),
      ],
      exercises: const [],
      sets: const [],
      revisions: const [],
    );

    test('maps the current programme week onto dates around today', () {
      // Flat index 10 = week 2, day 3.
      final days = HomeWeekStrip.build(
        aggregate: aggregate,
        resolution: const TodayWorkoutResolution(
          todayWorkoutId: 'c',
          todayFlatIndex: 10,
          completedWorkoutIds: {'a', 'b'},
        ),
        now: now,
      );

      expect(days.map((day) => day.date.day), [14, 15, 16, 17, 18, 19, 20]);
      expect(days.map((day) => day.status), [
        HomeWeekDayStatus.done,
        HomeWeekDayStatus.done,
        HomeWeekDayStatus.rest,
        HomeWeekDayStatus.today,
        HomeWeekDayStatus.rest,
        HomeWeekDayStatus.planned,
        HomeWeekDayStatus.rest,
      ]);
    });

    test('marks a rest day today and returns nothing when unresolved', () {
      final restToday = HomeWeekStrip.build(
        aggregate: aggregate,
        resolution: const TodayWorkoutResolution(
          todayFlatIndex: 9,
          completedWorkoutIds: {},
        ),
        now: now,
      );
      expect(restToday[2].status, HomeWeekDayStatus.restToday);

      expect(
        HomeWeekStrip.build(
          aggregate: aggregate,
          resolution: const TodayWorkoutResolution(completedWorkoutIds: {}),
          now: now,
        ),
        isEmpty,
      );
    });
  });
}
