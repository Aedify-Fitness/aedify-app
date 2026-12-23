import 'package:intl/intl.dart';

/// Copy for the programme calendar (ProgrammeCal.dc.html).
abstract final class ProgrammeCalendarStrings {
  static const completed = 'Completed';
  static const current = 'Current';
  static const ends = 'Ends';
  static const none = '—';
  static const done = 'Done';
  static const today = 'Today';
  static const planned = 'Planned';
  static const deload = 'Deload';
  static const missed = 'Missed';
  static const rest = 'Rest';
  static const restDay = 'Rest day';
  static const open = 'Open';
  static const resume = 'Resume';
  static const dayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static String completion(int done, int total) => '$done / $total';
  static String week(int number) => 'Week $number';
  static String weekShort(int number) => 'W$number';
  static String editWeek(int number) => 'Week $number, choose a day to edit';

  // Select day sheet (design `ShSelectDay`).
  static String weekTitle(int number, String? block) =>
      block == null || block.isEmpty ? 'Week $number' : 'Week $number · $block';
  static String editDay(String day) => 'Edit $day';
  static String date(DateTime date) => DateFormat('d MMM').format(date);
  static String todayLabel(DateTime now) =>
      '$today · ${DateFormat('EEE d').format(now)}';
  static String cell(int week, String day, String content) =>
      'Week $week, $day, $content';
  static String cellState(String title, String state) => '$title, $state';
}
