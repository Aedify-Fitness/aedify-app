import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/home/application/home_rest_day_plan.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Friday. Dec 7 and Dec 14, 2026 are Mondays.
  final now = DateTime(2026, 12, 18, 9);
  final created = DateTime(2026, 12, 1);

  // Two weeks of Mon / Wed / Fri: slots 0, 2, 4 and 7, 9, 11.
  ProgramWorkout workout(String id, String week, int day) => ProgramWorkout(
    id: id,
    programId: 'p',
    programWeekId: week,
    occurrenceRef: id,
    name: id,
    scheduledDayIndex: day,
    status: 'planned',
    createdAt: created,
    updatedAt: created,
  );
  final aggregate = ProgrammeAggregate(
    program: Program(
      id: 'p',
      name: 'Programme',
      source: 'manual',
      creationMethod: 'manual',
      status: 'active',
      active: true,
      weeksTotal: 2,
      daysPerWeek: 3,
      goalTagsJson: '[]',
      equipmentJson: '[]',
      imported: false,
      sourceFileRetained: false,
      createdAt: created,
      updatedAt: created,
    ),
    templates: const [],
    weeks: const [
      ProgramWeek(id: 'week-2', programId: 'p', weekNumber: 2),
      ProgramWeek(id: 'week-1', programId: 'p', weekNumber: 1),
    ],
    workouts: [
      workout('1a', 'week-1', 0),
      workout('1b', 'week-1', 2),
      workout('1c', 'week-1', 4),
      workout('2a', 'week-2', 0),
      workout('2b', 'week-2', 2),
      workout('2c', 'week-2', 4),
    ],
    exercises: const [],
    sets: const [],
    revisions: const [],
  );

  final onSchedule = {
    '1a': DateTime(2026, 12, 7, 18),
    '1b': DateTime(2026, 12, 9, 18),
    '1c': DateTime(2026, 12, 11, 18),
    '2a': DateTime(2026, 12, 14, 18),
    '2b': DateTime(2026, 12, 16, 18),
  };

  int streak(
    Map<String, DateTime> completed, {
    Map<String, DateTime> skipped = const {},
    List<DateTime> extra = const [],
    List<TrainingDay> trainingDays = const [],
  }) {
    final plan = HomeRestDayPlan.programme(
      aggregate: aggregate,
      resolution: TodayWorkoutResolution(
        completedWorkoutIds: completed.keys.toSet(),
        completedAtByWorkoutId: completed,
        skippedAtByWorkoutId: skipped,
      ),
      trainingDays: trainingDays,
    );
    return HomeStreakSummary.fromCompletions(
      [...completed.values, ...extra],
      now,
      restDays: plan,
    ).streak;
  }

  group('programme rest days', () {
    test('rest days between workouts keep the streak and add nothing', () {
      // Weekend (Dec 12–13), Tue, Thu off: all planned rest.
      expect(streak(onSchedule), 5);
    });

    test('a workout done late breaks the streak on the missed day', () {
      final late = {...onSchedule, '2b': DateTime(2026, 12, 17, 18)};
      // Wed Dec 16 was 2b's day and nothing was done.
      expect(streak(late), 1);
    });

    test('a skipped workout ends the streak on the day it was skipped', () {
      final completed = {...onSchedule}..remove('2b');
      // Skipped Wed Dec 16; Thu is still planned rest.
      expect(streak(completed, skipped: {'2b': DateTime(2026, 12, 16, 8)}), 0);
    });

    test('a workout done on the day of a skip still counts', () {
      // Wed: 2b done, then Friday's 2c skipped ahead.
      expect(
        streak(onSchedule, skipped: {'2c': DateTime(2026, 12, 16, 19)}),
        1,
      );
    });

    test('skipping today ends the streak', () {
      expect(streak(onSchedule, skipped: {'2c': DateTime(2026, 12, 18, 8)}), 0);
    });

    test('workouts outside the programme add to the streak', () {
      expect(streak(onSchedule, extra: [DateTime(2026, 12, 12, 10)]), 6);
    });

    test('today counts once trained and never breaks it', () {
      final withToday = {...onSchedule, '2c': DateTime(2026, 12, 18, 8)};
      expect(streak(withToday), 6);
    });

    test('before the programme, the profile training days decide', () {
      // Fri Dec 4 before the programme; Sat–Sun are not training days.
      final days = [
        TrainingDay.monday,
        TrainingDay.wednesday,
        TrainingDay.friday,
      ];
      final before = [DateTime(2026, 12, 4, 18)];
      expect(streak(onSchedule, extra: before, trainingDays: days), 6);
      // With no days picked, the weekend before the programme breaks it.
      expect(streak(onSchedule, extra: before), 5);
    });

    test('after the last slot, the profile training days decide', () {
      final plan = HomeRestDayPlan.programme(
        aggregate: aggregate,
        resolution: TodayWorkoutResolution(
          completedWorkoutIds: const {'2c'},
          completedAtByWorkoutId: {'2c': DateTime(2026, 12, 18, 8)},
        ),
        trainingDays: const [TrainingDay.monday],
      );
      // Slot 11 on Dec 18; Dec 21 (Mon) is past the 14 slots.
      expect(plan.isRest(DateTime.utc(2026, 12, 21)), isFalse);
      expect(plan.isRest(DateTime.utc(2026, 12, 22)), isTrue);
    });
  });

  group('7-day bar', () {
    test('shows programme rest days, today included, and skips as missed', () {
      final completed = {...onSchedule}..remove('2b');
      final summary = HomeStreakSummary.fromCompletions(
        completed.values,
        now,
        restDays: HomeRestDayPlan.programme(
          aggregate: aggregate,
          resolution: TodayWorkoutResolution(
            completedWorkoutIds: completed.keys.toSet(),
            completedAtByWorkoutId: completed,
            skippedAtByWorkoutId: {'2b': DateTime(2026, 12, 16, 8)},
          ),
          trainingDays: const [],
        ),
      );
      const t = HomeStreakDay.trained;
      const r = HomeStreakDay.rest;
      const m = HomeStreakDay.missed;
      // Sat Dec 12 … Fri Dec 18. Wed was skipped; today is 2c's day.
      expect(summary.lastSevenDays, [r, r, t, r, m, r, m]);
      expect(summary.trainedDays, 1);
      expect(summary.restDays, 4);
    });

    test('a workout on a rest day shows as a workout day', () {
      final summary = HomeStreakSummary.fromCompletions(
        [...onSchedule.values, DateTime(2026, 12, 17, 10)],
        now,
        restDays: HomeRestDayPlan.weekdays(const [
          TrainingDay.monday,
          TrainingDay.wednesday,
          TrainingDay.friday,
        ]),
      );
      const t = HomeStreakDay.trained;
      const r = HomeStreakDay.rest;
      const m = HomeStreakDay.missed;
      // Sat Dec 12 … Fri Dec 18; Thu Dec 17 is a rest day with a workout.
      expect(summary.lastSevenDays, [r, r, t, r, t, t, m]);
      expect(summary.streak, 6);
    });

    test('days before the user started are neither rest nor missed', () {
      // Like the report: started Thu Dec 17 with a workout; today is Sat.
      // Profile days Mon–Fri, so the Sunday before reads as rest without
      // a start date.
      final summary = HomeStreakSummary.fromCompletions(
        [DateTime(2026, 12, 17, 18)],
        DateTime(2026, 12, 19, 9),
        restDays: HomeRestDayPlan.weekdays(const [
          TrainingDay.monday,
          TrainingDay.tuesday,
          TrainingDay.wednesday,
          TrainingDay.thursday,
          TrainingDay.friday,
        ]),
        startedAt: DateTime(2026, 12, 17, 8),
      );
      const n = HomeStreakDay.notStarted;
      const t = HomeStreakDay.trained;
      const m = HomeStreakDay.missed;
      const r = HomeStreakDay.rest;
      // Sun Dec 13 … Sat Dec 19.
      expect(summary.lastSevenDays, [n, n, n, n, t, m, r]);
      expect(summary.restDays, 1);
    });

    test('a past workout logged before the profile moves the start back', () {
      final summary = HomeStreakSummary.fromCompletions(
        [DateTime(2026, 12, 14, 18)],
        DateTime(2026, 12, 18, 9),
        restDays: HomeRestDayPlan.weekdays(const [TrainingDay.monday]),
        startedAt: DateTime(2026, 12, 17, 8),
      );
      const r = HomeStreakDay.rest;
      const n = HomeStreakDay.notStarted;
      const t = HomeStreakDay.trained;
      // Sat Dec 12 … Fri Dec 18: starts at the Monday workout.
      expect(summary.lastSevenDays, [n, n, t, r, r, r, r]);
    });

    test('today shows as rest on a planned rest day', () {
      final summary = HomeStreakSummary.fromCompletions(
        onSchedule.values,
        DateTime(2026, 12, 17, 9),
        restDays: HomeRestDayPlan.weekdays(const [
          TrainingDay.monday,
          TrainingDay.wednesday,
          TrainingDay.friday,
        ]),
      );
      expect(summary.lastSevenDays.last, HomeStreakDay.rest);
    });
  });

  group('profile training days, no programme', () {
    final days = [
      TrainingDay.monday,
      TrainingDay.wednesday,
      TrainingDay.friday,
    ];

    test('other weekdays are rest', () {
      expect(
        HomeStreakSummary.fromCompletions(
          onSchedule.values,
          now,
          restDays: HomeRestDayPlan.weekdays(days),
        ).streak,
        5,
      );
    });

    test('a missed training day breaks the streak', () {
      final missed = onSchedule.values.toList()..removeLast();
      expect(
        HomeStreakSummary.fromCompletions(
          missed,
          now,
          restDays: HomeRestDayPlan.weekdays(days),
        ).streak,
        0,
      );
    });

    test('with no days picked, every day off breaks it', () {
      expect(
        HomeStreakSummary.fromCompletions(
          onSchedule.values,
          now,
          restDays: HomeRestDayPlan.weekdays(const []),
        ).streak,
        0,
      );
    });
  });
}
