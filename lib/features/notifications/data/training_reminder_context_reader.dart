import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/home/application/home_overview.dart';
import 'package:aedify/features/home/application/home_rest_day_plan.dart';
import 'package:aedify/features/notifications/domain/training_reminder.dart';
import 'package:aedify/features/profile/data/profile_repository.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/shared/domain/training_day.dart';
import 'package:aedify/shared/domain/week_type.dart';
import 'package:drift/drift.dart';

/// Reads what reminders depend on, with the same schedule and streak rules
/// that Home shows.
class TrainingReminderContextReader {
  const TrainingReminderContextReader({
    required AppDatabase database,
    required ProgrammeRepository programmes,
    required ProfileRepository profiles,
    required TodayWorkoutResolver resolver,
  }) : _db = database,
       _programmes = programmes,
       _profiles = profiles,
       _resolver = resolver;

  final AppDatabase _db;
  final ProgrammeRepository _programmes;
  final ProfileRepository _profiles;
  final TodayWorkoutResolver _resolver;

  /// Fires when something reminders depend on is saved.
  Stream<void> watchChanges() => _db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          _db.appSettings,
          _db.programs,
          _db.programWeeks,
          _db.programWorkouts,
          _db.userProfile,
          _db.workoutSessions,
        ]),
      )
      .map((_) {});

  Future<bool> notificationsAllowed() async {
    final row = await _db.select(_db.appSettings).getSingleOrNull();
    return row?.notificationsEnabled ?? true;
  }

  Future<TrainingReminderContext> read(DateTime now) async {
    final sessions = _db.workoutSessions;
    final completed =
        await (_db.selectOnly(sessions)
              ..addColumns([sessions.completedAt])
              ..where(
                sessions.status.equals('completed') &
                    sessions.completedAt.isNotNull(),
              ))
            .map((row) => row.read(sessions.completedAt)!)
            .get();
    final profile = await _profiles.getProfile();
    final trainingDays = profile?.trainingDays ?? const <TrainingDay>[];

    final activeRow =
        await (_db.select(_db.programs)
              ..where((row) => row.active.equals(true) & row.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    final active = activeRow == null
        ? null
        : await _programmes.getProgramme(activeRow.id);
    final resolution = active == null
        ? null
        : await _resolver.resolve(aggregate: active, now: now);

    final restDays = active == null || resolution == null
        ? HomeRestDayPlan.weekdays(trainingDays)
        : HomeRestDayPlan.programme(
            aggregate: active,
            resolution: resolution,
            trainingDays: trainingDays,
          );
    final summary = HomeStreakSummary.fromCompletions(
      completed,
      now,
      restDays: restDays,
      startedAt: profile?.createdAt,
    );
    final today = DateTime.utc(now.year, now.month, now.day);
    final schedule = active == null || resolution == null
        ? const _Schedule()
        : _Schedule.of(active, resolution, today);
    return TrainingReminderContext(
      workoutDays: schedule.workoutDays,
      deloadStarts: schedule.deloadStarts,
      streak: summary.streak,
      trainedToday: completed.any((at) => HomeRestDayPlan.dateOf(at) == today),
      isRestDay: (day) => day.isAfter(today)
          ? schedule.isRest(day, fallback: restDays.isRest)
          : restDays.isRest(day),
    );
  }
}

/// The active programme's remaining workouts on calendar days, counted from
/// the resolver's position for today.
class _Schedule {
  const _Schedule({
    this.workoutDays = const {},
    this.deloadStarts = const [],
    this.lastDay,
  });

  factory _Schedule.of(
    ProgrammeAggregate aggregate,
    TodayWorkoutResolution resolution,
    DateTime today,
  ) {
    if (resolution.isFinished) return const _Schedule();
    final weeks = [...aggregate.weeks]
      ..sort((a, b) => a.weekNumber.compareTo(b.weekNumber));
    final todayIndex =
        resolution.todayFlatIndex ??
        _indexBeforeStart(aggregate, weeks, resolution.startsOn, today);
    if (todayIndex == null) return const _Schedule();
    final limit = aggregate.program.weeksTotal ?? weeks.length;
    final workoutDays = <DateTime>{};
    final deloadStarts = <DateTime>[];
    for (final (index, week) in weeks.take(limit).indexed) {
      final days = <DateTime>[];
      for (final workout in aggregate.workouts) {
        final day = workout.scheduledDayIndex;
        if (workout.programWeekId != week.id ||
            day == null ||
            workout.status == 'removed' ||
            workout.status == 'skipped' ||
            resolution.completedWorkoutIds.contains(workout.id)) {
          continue;
        }
        final offset = index * DateTime.daysPerWeek + day - todayIndex;
        if (offset < 0) continue;
        days.add(DateTime.utc(today.year, today.month, today.day + offset));
      }
      workoutDays.addAll(days);
      final started = todayIndex > index * DateTime.daysPerWeek;
      if (week.weekType == WeekType.deload.dbValue &&
          !started &&
          days.isNotEmpty) {
        deloadStarts.add(days.reduce((a, b) => a.isBefore(b) ? a : b));
      }
    }
    return _Schedule(
      workoutDays: workoutDays,
      deloadStarts: deloadStarts,
      lastDay: DateTime.utc(
        today.year,
        today.month,
        today.day + limit * DateTime.daysPerWeek - 1 - todayIndex,
      ),
    );
  }

  final Set<DateTime> workoutDays;
  final List<DateTime> deloadStarts;
  final DateTime? lastDay;

  /// Today's position for a programme that hasn't begun: its first workout
  /// falls on the start date, so today sits that many days earlier.
  static int? _indexBeforeStart(
    ProgrammeAggregate aggregate,
    List<ProgramWeek> weeks,
    DateTime? startsOn,
    DateTime today,
  ) {
    if (startsOn == null || weeks.isEmpty) return null;
    final firstDays = [
      for (final workout in aggregate.workouts)
        if (workout.programWeekId == weeks.first.id &&
            workout.status != 'removed')
          ?workout.scheduledDayIndex,
    ];
    if (firstDays.isEmpty) return null;
    final first = firstDays.reduce((a, b) => a < b ? a : b);
    final start = DateTime.utc(startsOn.year, startsOn.month, startsOn.day);
    return first - start.difference(today).inDays;
  }

  bool isRest(DateTime day, {required bool Function(DateTime) fallback}) {
    final last = lastDay;
    if (last == null || day.isAfter(last)) return fallback(day);
    return !workoutDays.contains(day);
  }
}
