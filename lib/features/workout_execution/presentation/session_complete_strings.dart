/// Copy for the session-complete screens (v2 design).
abstract final class SessionCompleteStrings {
  static const overline = 'Session complete';
  static const savedToHistory = 'Saved to your history';
  static const finishedEarly = 'Finished early';
  static const duration = 'Duration';
  static const volume = 'Volume';
  static const sets = 'Sets';
  static const exercises = 'Exercises';
  static const personalRecords = 'Personal records';
  static const exerciseSummary = 'Exercises';
  static const done = 'Done';
  static const shareSummary = 'Share summary';
  static const skipped = 'Skipped';
  static const partial = 'Partial';

  static String newRecords(int count) =>
      count == 1 ? 'A new record.' : '$count new records.';

  static String exercisesDone(int done, int total) =>
      '$done of $total exercises done.';

  static String setsAndVolume(int sets, String volume) =>
      sets == 1 ? '1 set · $volume' : '$sets sets · $volume';

  static String plannedSets(int sets) =>
      sets == 1 ? '1 set planned' : '$sets sets planned';

  static String fraction(int done, int total) => '$done/$total';

  static String improvement(String delta) => '+$delta';
}
