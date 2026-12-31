import 'package:aedify/features/ai_generation/domain/generated_draft.dart';

/// Raised when an edited draft may not be stored.
class UnsavableDraft implements Exception {
  const UnsavableDraft();

  @override
  String toString() => 'UnsavableDraft';
}

/// Last local check before a save. The answer was validated before review;
/// this covers what the user may have changed since.
abstract final class GeneratedDraftCheck {
  static void ensureSavable(GeneratedDraft draft) {
    if (!isSavable(draft)) throw const UnsavableDraft();
  }

  static bool isSavable(GeneratedDraft draft) =>
      draft.name.trim().isNotEmpty &&
      draft.workouts.isNotEmpty &&
      draft.workouts.every(isComplete) &&
      (draft is! GeneratedProgrammeDraft || _isSchedulable(draft));

  static bool isComplete(GeneratedWorkout workout) {
    if (workout.exercises.isEmpty) return false;
    final groups = <String, List<int>>{};
    for (final (index, exercise) in workout.exercises.indexed) {
      if (exercise.sets.isEmpty) return false;
      if (exercise.block.isTraining && exercise.workingSets.isEmpty) {
        return false;
      }
      if (exercise.superset case final group?) {
        groups.putIfAbsent(group.key, () => []).add(index);
      }
    }
    return groups.values.every((members) {
      final counts = {
        for (final index in members)
          workout.exercises[index].workingSets.length,
      };
      return members.length > 1 &&
          members.last - members.first == members.length - 1 &&
          counts.length == 1;
    });
  }

  static bool _isSchedulable(GeneratedProgrammeDraft draft) {
    final keys = {for (final item in draft.templates) item.key};
    final days = draft.request.trainingDays.length;
    return draft.weeks.isNotEmpty &&
        draft.weeks.every(
          (week) =>
              week.days.length == days &&
              week.days.every((day) => keys.contains(day.workoutKey)),
        );
  }
}
