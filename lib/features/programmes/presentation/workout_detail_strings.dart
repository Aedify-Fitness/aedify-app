import 'package:aedify/shared/constants/app_strings.dart';

/// Copy for the v2 workout detail page (design `WorkoutDetail`).
abstract final class WorkoutDetailStrings {
  static const supersetNote = 'superset';
  static const shareWorkout = 'Share workout';
  static const _letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  static String groupLetter(int index) => _letters[index % _letters.length];

  static String exercises(int count) =>
      '$count ${count == 1 ? 'exercise' : 'exercises'}';
  static String minutes(int value) => '~$value ${AppStrings.durationUnit}';
  static String workingSets(int count) =>
      '$count working ${count == 1 ? 'set' : 'sets'}';
  static String setCount(int count) => '$count ${count == 1 ? 'set' : 'sets'}';
  static String setsBy(int count, String target) => '$count × $target';
  static String warmups(int count) => '+$count warm-up';
  static String clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  static String rest(int seconds) => '${clock(seconds)} rest';
  static String restAfterPair(int seconds) =>
      '${clock(seconds)} rest after pair';

  static String joined(Iterable<String> parts) =>
      parts.where((part) => part.isNotEmpty).join(' · ');
}
