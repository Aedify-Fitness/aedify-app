import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for the workout screen's exercise options, rest timer and weight
/// suggestion sheets.
abstract final class WorkoutSheetStrings {
  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  // Exercise options
  static const swap = 'Swap exercise';
  static String suggested(Iterable<String> names) =>
      'Suggested: ${names.join(', ')}';
  static const reorder = AppStrings.reorderExercises;
  static const addNote = 'Add a note';
  static const editNote = 'Edit note';
  static const noteHint = 'Shown next time you do this lift';
  static const setNote = 'Note on this set';
  static const restTimer = 'Rest timer';
  static String restAfter(int seconds) => '${clock(seconds)} after each set';
  static String restNext(int seconds) => '${clock(seconds)} after the next set';
  static const guide = 'Exercise guide';
  static const guideHint = 'Form cues and audio';
  static const skipSet = 'Skip this set';
  static const remove = 'Remove from this workout';
  static const removeHint = 'Logged sets are kept';
  static String setProgress(int number, int total, String? target) =>
      'Set $number of $total${target == null ? '' : ' · target $target'}';
  static String repsTarget(String reps, String? rpe) =>
      rpe == null ? '$reps reps' : '$reps at RPE $rpe';

  // Remove confirmation
  static String removeTitle(String name) => 'Remove $name?';
  static String removeBody(int logged) =>
      'Your $logged logged ${logged == 1 ? 'set stays' : 'sets stay'} in '
      'this workout and your history. The sets you have not done are removed.';
  static const removeConfirm = 'Remove';
  static const keepExercise = 'Keep';

  // Swap
  static const swapTitle = 'Swap exercise';
  static const swapSubtitle = 'Same main muscle, same equipment first';
  static const searchAll = 'Search all exercises';
  static const noSimilar = 'No similar exercises found.';

  // Reorder
  static const reorderTitle = AppStrings.reorderExercises;
  static const reorderSubtitle = 'Drag to change the order';
  static String supersetPair(String names) => 'Superset · $names';
  static String moveHandle(String name) => 'Move $name';

  // Note
  static const noteTitle = 'Note for next time';
  static const noteLabel = 'Note';
  static const noteSaveFailed = 'Could not save the note. Try again.';

  // Rest timer
  static const applyAll = 'Apply to every set of this exercise';
  static const applyAllSuperset = 'Superset pairs rest after the second lift';
  static const vibrate = 'Vibrate when rest ends';
  static const sound = 'Sound when rest ends';
  static String restOption(int seconds) => '${clock(seconds)} rest';

  // Weight suggestion
  static String whyTitle(String weight) => 'Why $weight?';
  static String forTarget(int reps, String rpe) =>
      'for $reps ${reps == 1 ? 'rep' : 'reps'} at RPE $rpe';
  static const estimate = 'Estimated 1RM';
  static const knownMax = 'Your known 1RM';
  static const basedOn = 'Based on';
  static String recentSets(int count) =>
      count == 1 ? 'Your most recent set' : 'Middle of your last $count sets';
  static const thisWorkout = 'Your last set today';
  static const roundedTo = 'Rounded down to';
  static const profile = 'Your known 1RM in Profile';
  static const referenceSet = 'Reference set';
  static String setLine(String weight, int reps, String rpe, String? day) =>
      '$weight × $reps at RPE $rpe${day == null ? '' : ' · $day'}';
  static String plates(String step) => '$step steps';
  static String explanation(String? lower) =>
      'Suggestions come from your own logged sets. If the bar moves slower '
      'than expected, ${lower == null ? 'drop the weight' : 'drop to $lower'} '
      'and keep the reps.';
  static String keep(String weight) => 'Keep $weight';
  static const notNow = 'Not now';
  static String use(String weight) => 'Use $weight';
}
