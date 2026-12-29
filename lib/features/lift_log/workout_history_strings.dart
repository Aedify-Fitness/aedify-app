import 'package:aedify/features/lift_log/domain/session_feel.dart';

/// Copy owned by local training history and corrections.
class WorkoutHistoryStrings {
  WorkoutHistoryStrings._();

  static const correctSet = 'Correct set';
  static const correctionHint =
      'Update the actual results. The original workout and planned targets stay intact.';
  static const saveCorrection = 'Save correction';
  static const seconds = 'Duration (seconds)';

  /// Internal key of the distance correction field.
  static const meters = 'Distance (meters)';
  static String distanceIn(String unit) => 'Distance ($unit)';
  static const refreshHistory = 'Refresh history';
  static const repeatWorkout = 'Repeat workout';
  static const historyHint = 'Tap an exercise to review its logged sets.';
  static const loggedSets = 'Logged sets';
  static const results = 'Results';
  static const effort = 'Effort';
  static const rpeRange = '1–10';
  static const notLogged = 'Not logged';

  static String setCount(int logged, int total) => '$logged/$total sets logged';
  static String exerciseCount(int count) => '$count exercises';

  static String exerciseReference(int id) => 'Exercise ID $id';

  static const feelQuestion = 'How did it feel?';
  static const optional = '(optional)';
  static const feel = 'Feel';
  static const pr = 'PR';
  static const correctHint = 'Tap a logged set to correct it.';
  static const warmupIndex = 'W';
  static const soon = 'Soon';
  static const shareComingSoon = 'Sharing a workout is coming soon';
  static String rpe(String value) => 'RPE $value';
  static String reps(int reps) => reps == 1 ? '1 rep' : '$reps reps';
  static String measured(String value, String unit) => '$value $unit';
  static String planned(String value) => 'Planned $value';
  static String dateTimeRange(String date, String start, String end) =>
      '$date · $start–$end';
  static String dateTime(String date, String time) => '$date · $time';
  static String weightTimesReps(String weight, String unit, String reps) =>
      '$weight $unit × $reps';

  /// A weighted hold such as "20 kg × 45 s".
  static String weightTimesTime(String weight, String unit, String time) =>
      '$weight $unit × $time';

  static String feelLabel(SessionFeel feel) => switch (feel) {
    SessionFeel.easy => 'Easy',
    SessionFeel.good => 'Good',
    SessionFeel.hard => 'Hard',
    SessionFeel.brutal => 'Brutal',
  };
}
