import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/features/programmes/domain/programme_list_item.dart';
import 'package:aedify/shared/domain/program_status.dart';

/// Synthetic 8-week programme for Plan tab tests: four sessions a week on
/// days 0, 1, 3 and 4; week 8 is a deload. Today is week 3, day 3.
abstract final class PlanFixtures {
  static const programmeId = 'programme-1';
  static const todayFlatIndex = 2 * 7 + 3;
  static final _timestamp = DateTime(2026, 12, 1);

  static const _schedule = {
    0: 'Lower A · Strength',
    1: 'Upper B · Hypertrophy',
    3: 'Upper A · Strength',
    4: 'Lower B · Hypertrophy',
  };

  static ProgrammeListItem active() => ProgrammeListItem(
    id: programmeId,
    name: 'Powerbuilding 8-week',
    status: ProgramStatus.active,
    active: true,
    weeksTotal: 8,
    daysPerWeek: 4,
    updatedAt: _timestamp,
  );

  static ProgrammeListItem draft() => ProgrammeListItem(
    id: 'programme-2',
    name: 'Summer cut · 3 days',
    status: ProgramStatus.draft,
    active: false,
    weeksTotal: 6,
    daysPerWeek: 3,
    updatedAt: _timestamp,
  );

  static String workoutId(int week, int day) => 'w$week-d$day';

  /// Weeks 1–2 complete, week 3 days 0–1 complete; one week-5 session
  /// skipped.
  static ProgrammeSync sync() {
    final weeks = [
      for (var week = 1; week <= 8; week++)
        ProgramWeek(
          id: 'week-$week',
          programId: programmeId,
          weekNumber: week,
          weekType: week == 8 ? 'deload' : 'normal',
        ),
    ];
    final templates = [
      for (final (index, name) in _schedule.values.indexed)
        ProgramWorkoutTemplate(
          id: 'template-$index',
          programId: programmeId,
          templateKey: 'template-$index',
          name: name,
          goalTagsJson: '[]',
          estimatedDurationMinutes: 50 + index * 5,
          sortOrder: index,
          createdAt: _timestamp,
          updatedAt: _timestamp,
        ),
    ];
    final workouts = [
      for (var week = 1; week <= 8; week++)
        for (final (index, entry) in _schedule.entries.indexed)
          ProgramWorkout(
            id: workoutId(week, entry.key),
            programId: programmeId,
            programWeekId: 'week-$week',
            workoutTemplateId: 'template-$index',
            occurrenceRef: 'week-$week-day-${entry.key}',
            name: entry.value,
            scheduledDayIndex: entry.key,
            status: week == 5 && entry.key == 0 ? 'skipped' : 'planned',
            createdAt: _timestamp,
            updatedAt: _timestamp,
          ),
    ];
    final exercises = [
      for (final workout in workouts)
        for (
          var order = 0;
          order < 5 + (workout.scheduledDayIndex! % 2);
          order++
        )
          ProgramExercise(
            id: '${workout.id}-e$order',
            programWorkoutId: workout.id,
            exerciseId: order + 1,
            sortOrder: order,
          ),
    ];
    return ProgrammeSync(
      aggregate: ProgrammeAggregate(
        program: Program(
          id: programmeId,
          name: 'Powerbuilding 8-week',
          source: 'manual',
          creationMethod: 'manual',
          status: 'active',
          active: true,
          weeksTotal: 8,
          daysPerWeek: 4,
          goalTagsJson: '[]',
          equipmentJson: '[]',
          imported: false,
          sourceFileRetained: false,
          createdAt: _timestamp,
          updatedAt: _timestamp,
        ),
        templates: templates,
        weeks: weeks,
        workouts: workouts,
        exercises: exercises,
        sets: const [],
        revisions: const [],
      ),
      resolution: TodayWorkoutResolution(
        todayWorkoutId: workoutId(3, 3),
        todayFlatIndex: todayFlatIndex,
        completedWorkoutIds: {
          for (var week = 1; week <= 2; week++)
            for (final day in _schedule.keys) workoutId(week, day),
          workoutId(3, 0),
          workoutId(3, 1),
        },
      ),
    );
  }
}
