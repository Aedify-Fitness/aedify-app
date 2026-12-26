import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';

/// Consecutive training days plus the last seven calendar days, oldest first.
class HomeStreakSummary {
  const HomeStreakSummary({required this.streak, required this.lastSevenDays});

  static const int windowDays = 7;

  /// Builds the summary from completed-session timestamps.
  ///
  /// A streak still counts through yesterday when today has no session yet.
  factory HomeStreakSummary.fromCompletions(
    Iterable<DateTime> completedAt,
    DateTime now,
  ) {
    final completedDays = completedAt.map((value) {
      final local = value.toLocal();
      return DateTime.utc(local.year, local.month, local.day);
    }).toSet();
    final today = DateTime.utc(now.year, now.month, now.day);

    var day = completedDays.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (completedDays.contains(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }

    final lastSevenDays = List<bool>.generate(
      windowDays,
      (index) => completedDays.contains(
        today.subtract(Duration(days: windowDays - 1 - index)),
      ),
    );
    return HomeStreakSummary(streak: streak, lastSevenDays: lastSevenDays);
  }

  final int streak;
  final List<bool> lastSevenDays;

  int get trainedDays => lastSevenDays.where((trained) => trained).length;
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
