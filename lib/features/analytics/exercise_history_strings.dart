import 'package:aedify/features/analytics/domain/exercise_history_overview.dart';

/// Copy for one exercise's history page (ExerciseHistory design).
abstract final class ExerciseHistoryStrings {
  static String title(String exerciseName) => '$exerciseName history';

  static String range(ExerciseHistoryRange range) => switch (range) {
    ExerciseHistoryRange.oneMonth => '1M',
    ExerciseHistoryRange.threeMonths => '3M',
    ExerciseHistoryRange.sixMonths => '6M',
    ExerciseHistoryRange.allTime => 'All',
  };

  static String rangeLabel(ExerciseHistoryRange range) => switch (range) {
    ExerciseHistoryRange.oneMonth => 'Last month',
    ExerciseHistoryRange.threeMonths => 'Last 3 months',
    ExerciseHistoryRange.sixMonths => 'Last 6 months',
    ExerciseHistoryRange.allTime => 'All time',
  };

  static const estimatedMax = 'e1RM';
  static const topSet = 'Top set';
  static const profileMax = 'Profile 1RM';
  static const bestEstimatedMax = 'Best e1RM';
  static const heaviestSet = 'Heaviest set';
  static const mostReps = 'Most reps';
  static const bestVolume = 'Best volume';
  static const empty = 'No sessions in this range yet.';
  static const sessionDistance = 'Session distance';
  static const longestSet = 'Longest set';
  static const longestSession = 'Most in a session';
  static const bestPace = 'Best pace';
  static const totalDistance = 'Total distance';
  static const paceNeedsTime = 'Log a time to see pace';
  static const distanceChartEmpty = 'Log distance sets to see your trend.';
  static String distanceChartSummary(String first, String last) =>
      'Session distance went from $first to $last';
  static String sessionCount(int count) =>
      count == 1 ? '1 session' : '$count sessions';
  static String distanceSet(String distance, String time) =>
      '$distance ($time)';
  static const chartEmpty =
      'Log weighted sets of 1–10 reps to see your estimated 1RM.';
  static const workingSetsOnly =
      'Working sets only. Open a session to see warm-ups.';

  static String chartSummary(String first, String last) =>
      'Estimated 1RM went from $first to $last';
  static String sessionLabel(String date, String sets, String e1rm) =>
      '$date. $sets. $e1rm';
  static String weightTimesReps(String weight, int reps) => '$weight × $reps';
  static String compactSet(String weight, int reps) => '$weight×$reps';
  static String repsOnly(int reps) => '$reps reps';
  static String seconds(int seconds) => '$seconds s';

  /// A loaded hold: "20×0:45" in set lists, "20 kg × 1:15" in records.
  static String compactHold(String weight, String time) => '$weight×$time';
  static String weightedHold(String weight, String time) => '$weight × $time';
  static const longestHold = 'Longest hold';
  static const heaviestHold = 'Heaviest hold';
  static const mostHolds = 'Most holds';
  static const totalTime = 'Total time';
  static const sessionTime = 'Session time';
  static const holdChartEmpty = 'Log timed holds to see your trend.';
  static String holdChartSummary(String first, String last) =>
      'Longest hold went from $first to $last';
  static String holdCount(int count) => count == 1 ? '1 hold' : '$count holds';
  static String meters(String meters) => '$meters m';
  static const setSeparator = ' · ';
}
