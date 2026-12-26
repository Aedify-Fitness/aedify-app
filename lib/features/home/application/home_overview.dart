import 'package:aedify/features/home/application/home_rest_day_plan.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';

/// How a day shows on the streak bar.
/// [notStarted]: before the user started (profile created or first
/// workout, whichever came first); shown plain, neither rest nor missed.
enum HomeStreakDay { trained, rest, missed, notStarted }

/// Workout days in a row plus the last seven calendar days, oldest first.
class HomeStreakSummary {
  const HomeStreakSummary({required this.streak, required this.lastSevenDays});

  static const int windowDays = 7;

  /// Builds the summary from completed-session timestamps.
  ///
  /// Walking back from today, each workout day adds one. A planned rest day
  /// (from [restDays]) is passed over without breaking the streak or adding
  /// to it; any other day without a workout ends it. Today without a workout
  /// doesn't end it, since the day isn't over. A skipped programme workout
  /// ends it on the day it was skipped, after counting that day's workout.
  factory HomeStreakSummary.fromCompletions(
    Iterable<DateTime> completedAt,
    DateTime now, {
    HomeRestDayPlan? restDays,
    DateTime? startedAt,
  }) {
    final completedDays = completedAt.map(HomeRestDayPlan.dateOf).toSet();
    final today = DateTime.utc(now.year, now.month, now.day);
    final firstWorkout = completedDays.isEmpty
        ? null
        : completedDays.reduce((a, b) => a.isBefore(b) ? a : b);
    final profileStart = startedAt == null
        ? null
        : HomeRestDayPlan.dateOf(startedAt);
    final start = switch ((firstWorkout, profileStart)) {
      (final DateTime a, final DateTime b) => a.isBefore(b) ? a : b,
      (final DateTime a, null) => a,
      (null, final DateTime b) => b,
      (null, null) => null,
    };

    var streak = 0;
    if (completedDays.isNotEmpty) {
      final first = completedDays.reduce((a, b) => a.isBefore(b) ? a : b);
      for (
        var day = today;
        !day.isBefore(first);
        day = day.subtract(const Duration(days: 1))
      ) {
        if (completedDays.contains(day)) streak++;
        if (restDays?.isSkipDay(day) ?? false) break;
        if (completedDays.contains(day) || day == today) continue;
        if (restDays == null || !restDays.isRest(day)) break;
      }
    }

    final lastSevenDays = List<HomeStreakDay>.generate(windowDays, (index) {
      final day = today.subtract(Duration(days: windowDays - 1 - index));
      if (completedDays.contains(day)) return HomeStreakDay.trained;
      if (start == null || day.isBefore(start)) return HomeStreakDay.notStarted;
      if (restDays != null && restDays.isRest(day)) return HomeStreakDay.rest;
      return HomeStreakDay.missed;
    });
    return HomeStreakSummary(streak: streak, lastSevenDays: lastSevenDays);
  }

  final int streak;

  /// The last seven days, oldest first; today is last. A planned rest day
  /// shows as rest, today included. Days before the user started are
  /// [HomeStreakDay.notStarted].
  final List<HomeStreakDay> lastSevenDays;

  int get trainedDays =>
      lastSevenDays.where((day) => day == HomeStreakDay.trained).length;

  int get restDays =>
      lastSevenDays.where((day) => day == HomeStreakDay.rest).length;
}

enum HomeWeekDayStatus { done, today, planned, rest, restToday }

class HomeWeekDay {
  const HomeWeekDay({required this.date, required this.status});

  final DateTime date;
  final HomeWeekDayStatus status;
}

/// Maps the current programme week onto calendar days around today.
///
/// Programme days are flat-indexed (week × 7 + day); the resolver treats
/// [TodayWorkoutResolution.todayFlatIndex] as today, so the other days of that
/// week are offsets from today's date.
class HomeWeekStrip {
  HomeWeekStrip._();

  static List<HomeWeekDay> build({
    required ProgrammeAggregate aggregate,
    required TodayWorkoutResolution resolution,
    required DateTime now,
  }) {
    final todayIndex = resolution.todayFlatIndex;
    if (todayIndex == null) return const [];
    final weekNumber = todayIndex ~/ 7 + 1;
    final dayInWeek = todayIndex % 7;
    final weeks = aggregate.weeks.where(
      (week) => week.weekNumber == weekNumber,
    );
    if (weeks.isEmpty) return const [];
    final weekId = weeks.first.id;
    final today = DateTime(now.year, now.month, now.day);

    return List<HomeWeekDay>.generate(7, (dayIndex) {
      final date = DateTime(
        today.year,
        today.month,
        today.day + dayIndex - dayInWeek,
      );
      final workouts = aggregate.workouts.where(
        (workout) =>
            workout.programWeekId == weekId &&
            workout.scheduledDayIndex == dayIndex &&
            workout.status != 'removed',
      );
      final isToday = dayIndex == dayInWeek;
      if (workouts.isEmpty) {
        return HomeWeekDay(
          date: date,
          status: isToday
              ? HomeWeekDayStatus.restToday
              : HomeWeekDayStatus.rest,
        );
      }
      final workout = workouts.first;
      final HomeWeekDayStatus status;
      if (resolution.completedWorkoutIds.contains(workout.id)) {
        status = HomeWeekDayStatus.done;
      } else if (workout.status == 'skipped') {
        status = isToday ? HomeWeekDayStatus.restToday : HomeWeekDayStatus.rest;
      } else if (isToday) {
        status = HomeWeekDayStatus.today;
      } else {
        status = HomeWeekDayStatus.planned;
      }
      return HomeWeekDay(date: date, status: status);
    });
  }
}
