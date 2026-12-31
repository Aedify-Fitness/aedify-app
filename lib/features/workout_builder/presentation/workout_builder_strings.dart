import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for the v2 workout builder and Make superset page.
abstract final class WorkoutBuilderStrings {
  static const newWorkout = 'New workout';
  static const newTemplate = 'New template';
  static const workoutSettings = 'Workout settings';
  static const workoutSettingsHint = 'Focus and rest between exercises';
  static const set = 'Set';
  static const type = 'Type';
  static const time = 'Time';
  static const distanceHintMetric = '400';
  static const distanceHintImperial = '440';
  static const warmupShort = 'W';
  static const addSetShort = '+ Set';
  static const restVaries = 'Rest varies';
  static const restOff = 'No rest';
  static const restTitle = 'Rest';
  static const restSubtitle = 'Applies to every set of this exercise.';
  static const addExercise = '+ Add exercise';
  static const makeSuperset = 'Make superset';
  static const unlink = 'Unlink';
  static const collapse = 'Collapse';
  static const exerciseOptions = 'Exercise options';
  static const dragToReorder = 'Drag to reorder';
  static const moveUp = 'Move up';
  static const moveDown = 'Move down';
  static const setHint =
      'Tap a set number for more options. Swipe left to remove.';
  static const duplicateSet = 'Duplicate set';
  static const insertSet = 'Insert set below';
  static const addSetNote = 'Add note';
  static const editSetNote = 'Edit note';
  static const setNoteTitle = 'Set note';
  static const setNoteHint = 'e.g. pause at the bottom';
  static const setNoteMessage = 'You’ll see it when you do this set.';
  static const estimateWarmup = 'Estimate warm-up weight';
  static const estimateWarmupUnavailable =
      'Add a weight to a working set to estimate this';
  static String setOptions(int number) => 'Set $number options';
  static const supersetIntro =
      'Pick two or more exercises to do back to back. You rest once, after the last one.';
  static const supersetSettings = 'Superset settings';
  static const rounds = 'Rounds';
  static const fewerRounds = 'Fewer rounds';
  static const moreRounds = 'More rounds';
  static const restAfterRound = 'Rest after each round';
  static const restBetween = 'Rest between exercises';
  static const pickTwo = 'Pick at least 2 exercises';
  static const noRest = 'no rest';
  static const restMixed = 'mixed rest';

  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  static String rest(int? seconds) =>
      seconds == null ? restVaries : '$restTitle ${clock(seconds)}';
  static String alreadyIn(String letter) => 'Already in Superset $letter';
  static String link(int count, String letter) =>
      'Link $count as Superset $letter';
  static String supersetName(String letter) => 'Superset $letter';
  static String supersetHeader(
    String letter,
    int rounds,
    int? restAfter,
    int members,
  ) => [
    supersetName(letter),
    '$rounds ${rounds == 1 ? 'round' : 'rounds'}',
    if (restAfter != null && restAfter > 0)
      'rest ${clock(restAfter)} after ${members == 2 ? 'pair' : 'round'}',
  ].join(' · ');
  static String setsSummary(int sets, String? target) =>
      '$sets ${sets == 1 ? 'set' : 'sets'}${target == null ? '' : ' · $target'}';
  static String repsTarget(String reps) => '$reps reps';
  static String noRestBefore(String nextTag) => 'no rest before $nextTag';
  static String restBefore(int seconds, String nextTag) =>
      '${clock(seconds)} rest before $nextTag';
  static String setLabel(int number) => '$set $number';
  static String removeSetLabel(int number) => '${AppStrings.removeSet} $number';
}
