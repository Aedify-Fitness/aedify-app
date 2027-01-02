import 'package:aedify/shared/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Copy for the Plan tab (programmes and saved workouts).
abstract final class PlanStrings {
  static const savedWorkouts = 'Saved workouts';
  static const newProgram = 'New program';
  static const rest = 'Rest';
  static const otherPrograms = 'Other programs';
  static const programOptions = 'Program options';
  static const deactivateProgram = 'Deactivate program';
  static const markCompleted = 'Mark as completed';
  static const markCompletedTitle = 'Mark this program as completed?';
  static const markCompletedMessage =
      'It stays in your library marked Completed. Your logged workouts are kept.';
  static const programCompleted = 'Program marked as completed.';
  static const repeatProgram = 'Repeat this program';
  static const duplicateProgram = 'Duplicate';
  static const programRepeated = 'Program set to start again next week.';
  static const changeFailed = 'Could not update the program. Try again.';
  static const restDay = 'Rest day';
  static const recovery = 'Recovery';
  static const done = 'Done';
  static const deload = 'Deload';
  static const completedLabel = 'complete';

  static String deactivationWarning(String activeName) =>
      '${AppStrings.activeProgrammeWarning} $activeName will be deactivated.';
  static String weekRange(String start, String end) => '$start–$end';
  static String weekChip(int week, {required bool isDeload}) =>
      isDeload ? 'W$week · $deload' : 'W$week';
  static String week(int week) => 'Week $week';
  static String daysAWeek(int days) =>
      '$days ${days == 1 ? 'day' : 'days'} a week';
  static String weeksLong(int weeks) =>
      '$weeks ${weeks == 1 ? 'week' : 'weeks'}';
  static String percent(int value) => '$value%';
  static String completionSemantics(int value) => '$value% $completedLabel';
  static String exerciseMeta(int exercises, int? minutes) {
    final count = '$exercises ${exercises == 1 ? 'exercise' : 'exercises'}';
    return minutes == null || minutes <= 0
        ? count
        : '$count · $minutes ${AppStrings.durationUnit}';
  }

  // Create template sheet (design `ShQuickTemplate`).
  static const startFrom = 'Start from';
  static const emptyWorkoutHint = 'Add exercises in the builder';
  static const copyWorkout = 'Copy a saved workout';
  static const noWorkoutsToCopy = 'No saved workouts yet';
  static const chooseWorkout = 'Choose a workout to copy';
  static const openInBuilder = 'Open in builder';
  static const templateNameHint = 'Push day';
  static String workoutsToChoose(int count) =>
      count == 1 ? '1 to choose from' : '$count to choose from';
  static const duplicateWorkout = 'Duplicate workout';
  static const workoutDuplicated = 'Workout duplicated';
  static const workoutDuplicateFailed =
      'Couldn’t duplicate the workout. Try again.';
  static String copyName(String name) => '$name (copy)';

  // Saved workouts (design `SavedWorkouts`).
  static const favourites = 'Favourites';
  static const favourite = 'Favourite';
  static const archived = 'Archived';
  static const addToFavourites = 'Add to favourites';
  static const removeFromFavourites = 'Remove from favourites';
  static const restoreWorkout = 'Restore workout';
  static const workoutRestored = 'Workout restored.';
  static const noFavouritesYet = 'No favourites yet';
  static const noFavouritesHint =
      'Open a workout\'s options and choose Add to favourites.';
  static const noArchivedWorkouts = 'No archived workouts';
  static const noArchivedHint = 'Workouts you archive are kept here.';
  static const noAiWorkouts = 'No AI-generated workouts yet';
  static const noAiWorkoutsHint = 'Workouts you generate and save show here.';
  static const noCustomWorkouts = 'No custom workouts yet';
  static const noCustomWorkoutsHint = 'Workouts you build yourself show here.';
  static const filterWorkouts = 'Filter saved workouts';

  static String lastRunDay(DateTime at, DateTime now) {
    final local = at.toLocal();
    final days = DateUtils.dateOnly(
      now.toLocal(),
    ).difference(DateUtils.dateOnly(local)).inDays;
    if (days == 0) return 'today';
    if (days > 0 && days < 7) return DateFormat.E().format(local);
    return DateFormat('d MMM').format(local);
  }

  static String savedWorkoutMeta({
    required int exercises,
    required int supersets,
    required int? minutes,
    required String? lastRun,
  }) => joined([
    '$exercises ${exercises == 1 ? 'exercise' : 'exercises'}',
    if (supersets > 0)
      '$supersets ${supersets == 1 ? 'superset' : 'supersets'}',
    if (minutes != null && minutes > 0) '~$minutes ${AppStrings.durationUnit}',
    if (lastRun != null) 'last run $lastRun',
  ]);

  static String joined(Iterable<String> parts) =>
      parts.where((part) => part.isNotEmpty).join(' · ');
}
