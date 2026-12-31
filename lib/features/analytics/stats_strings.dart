import 'package:aedify/features/analytics/domain/analytics_view_data.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';

/// Copy for the v2 Stats overview. Shared analytics copy stays in
/// `AnalyticsStrings`.
abstract final class StatsStrings {
  static const overview = 'Overview';

  // History tab.
  static const weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const previousMonth = 'Previous month';
  static const nextMonth = 'Next month';
  static const noWorkoutsThisMonth = 'No workouts this month.';
  static String workoutCount(int count) => switch (count) {
    0 => 'No workouts',
    1 => '1 workout',
    _ => '$count workouts',
  };
  static String newRecordsBadge(int count) =>
      count == 1 ? '1 new record' : '$count new records';
  static String exerciseRecord(String exercise, String kind) =>
      '$exercise · $kind';
  static String calendarDaySemantics(String date, bool trained, bool today) =>
      [date, if (today) 'today', if (trained) 'trained'].join(', ');
  static const rangeLabel = 'Range';
  static const volume = 'Volume';
  static const workingSetsOnDevice = 'Working sets · on this device';
  static const volumeUnitHint = 'kg × reps';
  static const volumeUnitHintImperial = 'lb × reps';
  static const thisWeekBar = 'This week';
  static const warmupsExcluded = 'Warm-ups excluded.';
  static const warmupsIncluded = 'Warm-ups included.';
  static const includeWarmups = 'Include warm-ups';
  static const musclesTrained = 'Muscles trained';
  static const musclesHint =
      'Working sets for each muscle. Darker muscles had the most.';
  static String muscleSets(String muscle, int sets) =>
      '$muscle $sets ${sets == 1 ? 'set' : 'sets'}';
  static const reviewSessions = 'Review sessions';
  static const seeAll = 'See all';
  static const pr = 'PR';
  static const startingStrengthHint =
      "Your profile max lifts. They don't count as logged workouts or records.";
  static const recordAction = '+ Record';
  static const adherenceHint =
      'Scheduled workouts through today. Skipped ones stay in the total; future ones are excluded.';
  static const tonnes = 't';
  static const exportHint = 'sets, measurements, adherence';
  static const today = 'Today';
  static const yesterday = 'Yesterday';
  static const notLogged = 'Not logged yet';

  /// "last 12 weeks" / "all time", for captions.
  static String rangeCaption(AnalyticsRange range) =>
      '$workingSetsOnDevice · ${switch (range) {
        AnalyticsRange.fourWeeks => 'last 4 weeks',
        AnalyticsRange.twelveWeeks => 'last 12 weeks',
        AnalyticsRange.allTime => 'all time',
      }}';

  /// "Last 12 weeks" / "All time", for card subtitles.
  static String rangeTitle(AnalyticsRange range) => switch (range) {
    AnalyticsRange.fourWeeks => 'Last 4 weeks',
    AnalyticsRange.twelveWeeks => 'Last 12 weeks',
    AnalyticsRange.allTime => 'All time',
  };
  static String volumeComparison(String comparison, {bool warmups = false}) =>
      '$comparison. ${warmups ? warmupsIncluded : warmupsExcluded}';
  static String reviewTitle(String review, String exercise) =>
      '$review · $exercise';
  static String flatFor(int weeks) => 'flat $weeks wk';
  static String userEnteredOn(String label, String date) => '$label · $date';
  static String startToNow(String start, String now) => '$start → $now';
  static String exportCaption(String range) => '$range · $exportHint';
  static String lastRecorded(String date, String units) =>
      'Last recorded $date · $units';
  static String sinceDate(String change, String date) => '$change since $date';
  static String workoutMeta(List<String> parts) => parts.join(' · ');
  static String minutes(int minutes) => '$minutes min';
  static String sets(int sets) => sets == 1 ? '1 set' : '$sets sets';
  static String recordCardValue(String weight, int reps) => '$weight × $reps';
  static String recordKind(PersonalRecordType type) => switch (type) {
    PersonalRecordType.estimatedOneRepMax => 'e1RM',
    PersonalRecordType.maxWeight => 'Heaviest set',
    PersonalRecordType.maxRepsAtWeight => 'Reps at load',
    PersonalRecordType.maxReps => 'Most reps',
    PersonalRecordType.volume => 'Best set',
  };
  static String volumeChartSemantics(int weeks, String latest) =>
      'Weekly volume for $weeks weeks. This week: $latest.';
  static String adherenceStripSemantics(int completed, int missed) =>
      '$completed completed, $missed missed';
  static const savedUnits = 'in your saved units';

  // Weekly volume.
  static const deloadWeek = 'Deload week';
  static String deloadWeeks(int count) =>
      count == 1 ? 'Includes 1 deload week.' : 'Includes $count deload weeks.';

  // Sheets and dialogs.
  static const close = 'Close';
  static const plateauSubtitle = 'Spotted from your own logs, not AI.';
  static const seeFullHistory = 'See full history';
  static const heldPrefix = 'Best e1RM has held at ';
  static String heldSuffix(int weeks, int sessions) =>
      ' for ${weeks == 1 ? '1 week' : '$weeks weeks'} across $sessions sessions.';
  static String plateauBarsSemantics(int sessions, String best) =>
      'Estimated 1RM for the last $sessions sessions, best $best.';
  static const exportSubtitle = 'You choose where the file is saved.';
  static const exportIncludedTitle = 'Included';
  static const exportIncluded =
      'Working-set results, exercise names, body measurements and programme adherence, in kg, cm and percent.';
  static const exportLeftOutTitle = 'Left out';
  static const exportLeftOut = 'Notes, photos, videos and AI conversations.';
  static const csvBadge = 'CSV';
  static const saveCsv = 'Save CSV';
  static String exportCounts(int sets, int measurements, int scheduled) =>
      '$sets ${sets == 1 ? 'set' : 'sets'} · $measurements ${measurements == 1 ? 'measurement' : 'measurements'} · $scheduled scheduled ${scheduled == 1 ? 'workout' : 'workouts'}';
  static const addMeasurement = 'Add measurement';
  static const measurementSubtitle =
      "Saved with today's date and shown in Stats.";
  static const chooseLift = 'Choose a lift to see its strength history.';
}
