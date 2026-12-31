import 'package:aedify/features/notifications/domain/training_reminder.dart';

/// Works out which reminders to schedule. Plateau alerts aren't scheduled:
/// they are shown when a new plateau is found.
abstract final class TrainingReminderPlanner {
  /// Reminders are planned again whenever the app opens or training changes,
  /// so two weeks is enough and stays well inside iOS's limit of 64.
  static const horizonDays = 14;

  /// Late enough that a normal training day is over, early enough to act.
  static const streakMinutes = 19 * 60;

  /// The evening before a deload week begins.
  static const deloadMinutes = 18 * 60;

  /// One missed day only matters once there is a run to keep.
  static const minimumStreak = 2;

  static List<PlannedReminder> plan({
    required TrainingReminderSettings settings,
    required TrainingReminderContext context,
    required DateTime now,
  }) {
    final today = DateTime.utc(now.year, now.month, now.day);
    final last = today.add(const Duration(days: horizonDays - 1));
    final planned = <PlannedReminder>[];
    void add(TrainingReminderType type, DateTime day, int minutes) {
      // Built from parts, so a clock change doesn't shift the time of day.
      final at = DateTime(day.year, day.month, day.day, 0, minutes);
      if (at.isAfter(now) && !day.isAfter(last)) {
        planned.add(PlannedReminder(type: type, at: at));
      }
    }

    if (settings.enabled.contains(TrainingReminderType.workout)) {
      for (final day in context.workoutDays.toList()..sort()) {
        if (day == today && context.trainedToday) continue;
        add(TrainingReminderType.workout, day, settings.minutes);
      }
    }
    if (settings.enabled.contains(TrainingReminderType.streak) &&
        context.streak >= minimumStreak) {
      final day = _nextStreakDay(context, today, last);
      if (day != null) add(TrainingReminderType.streak, day, streakMinutes);
    }
    if (settings.enabled.contains(TrainingReminderType.deload)) {
      for (final start in context.deloadStarts) {
        add(
          TrainingReminderType.deload,
          DateTime.utc(start.year, start.month, start.day - 1),
          deloadMinutes,
        );
      }
    }
    return planned..sort((a, b) => a.at.compareTo(b.at));
  }

  /// The first day that would end the streak if nothing is logged on it.
  static DateTime? _nextStreakDay(
    TrainingReminderContext context,
    DateTime today,
    DateTime last,
  ) {
    var day = context.trainedToday ? _next(today) : today;
    while (!day.isAfter(last)) {
      if (!context.isRestDay(day)) return day;
      day = _next(day);
    }
    return null;
  }

  static DateTime _next(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day + 1);
}
