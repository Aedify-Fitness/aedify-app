import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for the Plan tab (programmes and saved workouts).
abstract final class PlanStrings {
  static const savedWorkouts = 'Saved workouts';
  static const newProgram = 'New program';
  static const rest = 'Rest';
  static const otherPrograms = 'Other programs';
  static const programOptions = 'Program options';
  static const deactivateProgram = 'Deactivate program';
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

  static String joined(Iterable<String> parts) =>
      parts.where((part) => part.isNotEmpty).join(' · ');
}
