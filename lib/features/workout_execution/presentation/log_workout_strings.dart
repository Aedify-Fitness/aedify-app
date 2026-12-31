import 'package:intl/intl.dart';

/// Copy for the Log a workout page (Launch.dc.html).
abstract final class LogWorkoutStrings {
  static const fromProgram = 'From your program';
  static const inProgress = 'In progress';
  static const startScheduled = 'Start scheduled workout';
  static const resume = 'Resume';
  static const emptyTitle = 'Empty workout';
  static const emptySubtitle = 'Add exercises as you go';
  static const savedTitle = 'From a saved workout';
  static const savedFallback = 'Pick one of your templates';
  static const aiTitle = 'Generate with AI';
  static const aiSubtitle = 'Uses your own API key';
  static const aiOff = 'AI is switched off in this version';
  static const recentTitle = 'Repeat a recent session';
  static const repeat = 'Repeat';

  static String templates(int count) =>
      '$count ${count == 1 ? 'template' : 'templates'}';
  static String recentMeta(DateTime date, int? seconds) {
    final day = DateFormat('EEE d MMM').format(date.toLocal());
    if (seconds == null || seconds < 60) return day;
    return '$day · ${seconds ~/ 60} min';
  }

  static String repeatLabel(String name) => '$repeat $name';
}
