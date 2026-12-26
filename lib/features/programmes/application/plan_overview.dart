import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/shared/domain/week_type.dart';

/// Where a programme week sits relative to today.
enum PlanWeekState { done, current, upcoming }

/// One pill in the Plan tab's week strip.
class PlanWeekChip {
  const PlanWeekChip({
    required this.weekNumber,
    required this.state,
    required this.isDeload,
  });

  final int weekNumber;
  final PlanWeekState state;
  final bool isDeload;
}

/// Status of one calendar day in the current programme week.
enum PlanDayStatus { done, today, planned, skipped, rest }

/// One row of the Plan tab's current-week list.
class PlanDay {
  const PlanDay({
    required this.date,
    required this.status,
    this.workoutId,
    this.title = '',
    this.exerciseCount = 0,
    this.durationMinutes,
  });

  final DateTime date;
  final PlanDayStatus status;

  /// Null on rest days.
  final String? workoutId;
  final String title;
  final int exerciseCount;
  final int? durationMinutes;

  bool get isRest => status == PlanDayStatus.rest;
}

/// Everything the Plan tab shows for the active programme, derived from the
/// programme aggregate and today's resolution. Local data only.
class PlanOverview {
  const PlanOverview({
    required this.completion,
    required this.weeks,
    required this.days,
    this.currentWeek,
  });

  /// Completed workouts over scheduled (not skipped) workouts, 0–1.
  final double completion;
  final List<PlanWeekChip> weeks;

  /// The seven days of [currentWeek]; empty when today is outside the
  /// programme.
  final List<PlanDay> days;
  final int? currentWeek;

  /// [days] without the rest days before the first and after the last
  /// session; rest days between sessions stay.
  List<PlanDay> get visibleDays {
    final first = days.indexWhere((day) => !day.isRest);
    if (first < 0) return days;
    final last = days.lastIndexWhere((day) => !day.isRest);
    return days.sublist(first, last + 1);
  }

  DateTime? get weekStart => days.isEmpty ? null : days.first.date;
  DateTime? get weekEnd => days.isEmpty ? null : days.last.date;

  static const int daysPerWeek = 7;

  /// Programme days are flat-indexed (week × 7 + day). The resolver treats
  /// [TodayWorkoutResolution.todayFlatIndex] as today, so the other days of
  /// the current week are offsets from today's date.
  static PlanOverview build({
    required ProgrammeAggregate aggregate,
    required TodayWorkoutResolution resolution,
    required DateTime now,
  }) {
    final completed = resolution.completedWorkoutIds;
    final activeWeekIds = aggregate.weeks
        .where(
          (week) =>
              week.weekNumber <=
              (aggregate.program.weeksTotal ?? aggregate.weeks.length),
        )
        .map((week) => week.id)
        .toSet();
    final activeWorkouts = aggregate.workouts.where(
      (workout) =>
          workout.status != 'removed' &&
          activeWeekIds.contains(workout.programWeekId),
    );
    final scheduled = activeWorkouts
        .where(
          (workout) =>
              workout.status != 'skipped' || completed.contains(workout.id),
        )
        .length;
    final done = activeWorkouts
        .where((workout) => completed.contains(workout.id))
        .length;
    final completion = scheduled == 0 ? 0.0 : done / scheduled;

    final todayIndex = resolution.todayFlatIndex;
    final currentWeek = todayIndex == null
        ? null
        : todayIndex ~/ daysPerWeek + 1;
    final sortedWeeks =
        aggregate.weeks
            .where((week) => activeWeekIds.contains(week.id))
            .toList()
          ..sort((a, b) => a.weekNumber.compareTo(b.weekNumber));
    final weeks = [
      for (final week in sortedWeeks)
        PlanWeekChip(
          weekNumber: week.weekNumber,
          isDeload: week.weekType == WeekType.deload.dbValue,
          state: _weekState(week.weekNumber, currentWeek, completion),
        ),
    ];

    return PlanOverview(
      completion: completion,
      weeks: weeks,
      currentWeek: currentWeek,
      days: todayIndex == null
          ? const []
          : _days(aggregate, resolution, todayIndex, now),
    );
  }

  static PlanWeekState _weekState(int week, int? current, double completion) {
    if (current == null) {
      return completion >= 1 ? PlanWeekState.done : PlanWeekState.upcoming;
    }
    if (week < current) return PlanWeekState.done;
    if (week == current) return PlanWeekState.current;
    return PlanWeekState.upcoming;
  }

  static List<PlanDay> _days(
    ProgrammeAggregate aggregate,
    TodayWorkoutResolution resolution,
    int todayIndex,
    DateTime now,
  ) {
    final weekNumber = todayIndex ~/ daysPerWeek + 1;
    final dayInWeek = todayIndex % daysPerWeek;
    final weeks = aggregate.weeks.where(
      (week) => week.weekNumber == weekNumber,
    );
    if (weeks.isEmpty) return const [];
    final weekId = weeks.first.id;
    final today = DateTime(now.year, now.month, now.day);

    return List<PlanDay>.generate(daysPerWeek, (dayIndex) {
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
      if (workouts.isEmpty) {
        return PlanDay(date: date, status: PlanDayStatus.rest);
      }
      final workout = workouts.first;
      final PlanDayStatus status;
      if (resolution.completedWorkoutIds.contains(workout.id)) {
        status = PlanDayStatus.done;
      } else if (workout.status == 'skipped') {
        status = PlanDayStatus.skipped;
      } else if (dayIndex == dayInWeek) {
        status = PlanDayStatus.today;
      } else {
        status = PlanDayStatus.planned;
      }
      final templates = aggregate.templates.where(
        (template) => template.id == workout.workoutTemplateId,
      );
      return PlanDay(
        date: date,
        status: status,
        workoutId: workout.id,
        title: workout.name,
        exerciseCount: aggregate.exercises
            .where((exercise) => exercise.programWorkoutId == workout.id)
            .length,
        durationMinutes: templates.isEmpty
            ? null
            : templates.first.estimatedDurationMinutes,
      );
    });
  }
}
