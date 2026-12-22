/// Copy for the Finish early sheet (ExitSheet.dc.html).
abstract final class FinishWorkoutStrings {
  static const title = 'Finish early?';
  static const allLoggedTitle = 'Finish workout?';
  static const time = 'Time';
  static const sets = 'Sets';
  static const volume = 'Volume';
  static const reason = 'Why are you finishing?';
  static const finishAndSave = 'Finish and save';
  static const keepTraining = 'Keep training';
  static const discard = 'Discard workout';
  static const pause = 'Pause and leave';
  static const allLoggedMessage =
      "You've logged every set. Save it to your history?";

  static String message(int logged, int total) =>
      "You've logged $logged of $total sets. Unlogged sets are skipped. "
      'Completed sets still count towards records.';
}
