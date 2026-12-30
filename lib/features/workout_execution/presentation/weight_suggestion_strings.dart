import 'package:aedify/shared/formatters/weight_formatter.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/workout_execution/domain/weight_suggestion.dart';

abstract final class WeightSuggestionStrings {
  static const estimateWeight = 'Estimate weight';
  static const useWeight = 'Use';
  static const why = 'How this was estimated';
  static const changeTarget = 'Edit estimate';
  static const calculate = 'Show estimate';
  static const reps = 'Target reps';
  static const rpe = 'Target RPE';
  static const noHistory =
      'Log a working set with weight, reps and RPE to get an estimate, or add a known 1RM in your profile.';
  static const enterTarget =
      'Choose reps and RPE for an optional weight estimate.';
  static const noChange =
      'Changing this estimate target only changes the suggestion.';
  static const checking = 'Checking recent working sets…';
  static String number(num value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
  static String target(WeightSuggestionTarget value) =>
      '${value.reps} reps @ RPE ${number(value.rpe)}';
  static String suggested(double weightKg, PreferredUnit unit) =>
      'Suggested ${WeightFormatter.label(weightKg, unit)}';
  static String setTarget(
    String exercise,
    int index,
    WeightSuggestionTarget value,
  ) => '$exercise · Set ${index + 1} · ${target(value)}';
}
