import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';

/// One calendar month of completed workouts for the Stats History tab.
///
/// Weeks start on Monday. Dates are compared in local time.
class StatsHistoryMonth {
  StatsHistoryMonth._({required this.month, required this.workouts})
    : trainedDays = {
        for (final item in workouts) item.completedAt.toLocal().day,
      };

  /// Workouts completed in [month] (any day of it), newest first.
  factory StatsHistoryMonth.of(
    Iterable<WorkoutHistoryListItem> items,
    DateTime month,
  ) {
    final first = monthStart(month);
    final workouts =
        items.where((item) => monthStart(item.completedAt) == first).toList()
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return StatsHistoryMonth._(
      month: first,
      workouts: List.unmodifiable(workouts),
    );
  }

  /// First day of the month, local midnight.
  final DateTime month;
  final List<WorkoutHistoryListItem> workouts;

  /// Days of the month (1-based) with at least one completed workout.
  final Set<int> trainedDays;

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;

  /// Empty cells before day 1 so it sits under its weekday (Monday first).
  int get leadingBlanks => month.weekday - DateTime.monday;

  /// The newest workout on [day], if any.
  WorkoutHistoryListItem? firstOn(int day) => workouts
      .where((item) => item.completedAt.toLocal().day == day)
      .firstOrNull;

  static DateTime monthStart(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month);
  }

  /// [month] moved by [delta] months.
  static DateTime shift(DateTime month, int delta) =>
      DateTime(month.year, month.month + delta);

  /// The oldest month with a workout, or this month when there are none.
  static DateTime earliest(
    Iterable<WorkoutHistoryListItem> items,
    DateTime now,
  ) {
    var earliest = monthStart(now);
    for (final item in items) {
      final month = monthStart(item.completedAt);
      if (month.isBefore(earliest)) earliest = month;
    }
    return earliest;
  }
}
