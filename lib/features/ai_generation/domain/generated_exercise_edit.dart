import 'package:aedify/ai/validation/warmup_rule_validator.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/exercise_facts.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/load_rounding.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/weight_prescription_type.dart';

/// Simple changes a user makes while reviewing. Everything returns a copy.
abstract final class GeneratedExerciseEdit {
  static const maxSets = 10;
  static const maxReps = 50;
  static const restStep = 15;
  static const secondsStep = 5;
  static const minRest = 30;
  static const maxRest = 600;
  static const maxWarmupShare = WarmupRuleValidator.maxPercent / 100;

  static GeneratedExercise _working(
    GeneratedExercise exercise,
    SetPrescriptionDraft Function(SetPrescriptionDraft set) change,
  ) => exercise.copyWith(
    sets: [
      for (final set in exercise.sets)
        set.setType == SetType.working ? change(set) : set,
    ],
  );

  /// Adds copies of the last working set or drops from the end.
  static GeneratedExercise setCount(GeneratedExercise exercise, int count) {
    final working = exercise.workingSets.toList();
    if (working.isEmpty) return exercise;
    final wanted = count.clamp(1, maxSets);
    final sets = [
      for (final set in exercise.sets)
        if (set.setType == SetType.warmup) set,
      for (var i = 0; i < wanted; i++)
        i < working.length ? working[i] : working.last,
    ];
    return lightWarmups(
      exercise.copyWith(
        sets: [
          for (var i = 0; i < sets.length; i++) sets[i].copyWith(setIndex: i),
        ],
      ),
    );
  }

  /// Lowers any warm-up above its share of the heaviest working weight.
  static GeneratedExercise lightWarmups(GeneratedExercise exercise) {
    final top = topWeight(exercise);
    if (top == null) return exercise;
    final limit = LoadRounding.down(top * maxWarmupShare);
    return exercise.copyWith(
      sets: [
        for (final set in exercise.sets)
          if (set.setType == SetType.warmup &&
              (set.prescribedWeightKg ?? 0) > top * maxWarmupShare)
            set.copyWith(prescribedWeightKg: limit)
          else
            set,
      ],
    );
  }

  /// Moves every working set's reps by [delta], keeping ranges as wide.
  static GeneratedExercise shiftReps(GeneratedExercise exercise, int delta) {
    int? move(int? reps) => reps == null ? null : reps + delta;
    final reps = exercise.workingSets
        .expand(
          (set) => [
            set.prescribedRepsExact,
            set.prescribedRepsMin,
            set.prescribedRepsMax,
          ],
        )
        .nonNulls;
    if (reps.any((value) => value + delta < 1 || value + delta > maxReps)) {
      return exercise;
    }
    return _working(
      exercise,
      (set) => set.copyWith(
        prescribedRepsExact: move(set.prescribedRepsExact),
        prescribedRepsMin: move(set.prescribedRepsMin),
        prescribedRepsMax: move(set.prescribedRepsMax),
      ),
    );
  }

  static GeneratedExercise shiftSeconds(
    GeneratedExercise exercise,
    int delta,
  ) => _working(exercise, (set) {
    final seconds = set.durationSeconds;
    return seconds == null || seconds + delta < secondsStep
        ? set
        : set.copyWith(durationSeconds: seconds + delta);
  });

  static GeneratedExercise rest(GeneratedExercise exercise, int seconds) =>
      _working(
        exercise,
        (set) => set.copyWith(restSeconds: seconds.clamp(minRest, maxRest)),
      );

  /// Sets the heaviest working weight. Lighter working sets and warm-ups keep
  /// their share of it. Null clears every weight.
  static GeneratedExercise weight(
    GeneratedExercise exercise,
    double? kilograms,
  ) {
    if (kilograms == null || kilograms <= 0) return _withoutWeights(exercise);
    final top = topWeight(exercise);
    double scale(double? old, {required bool isWarmup}) {
      // Without an old working weight there is no share to keep.
      if (isWarmup && top == null && old != null) return old;
      final value = top == null || old == null
          ? kilograms
          : old / top * kilograms;
      if (value == kilograms) return kilograms;
      return isWarmup ? LoadRounding.down(value) : LoadRounding.nearest(value);
    }

    return lightWarmups(
      exercise.copyWith(
        sets: [
          for (final set in exercise.sets)
            if (set.setType == SetType.warmup && set.prescribedWeightKg == null)
              set
            else
              set.copyWith(
                weightPrescriptionType: WeightPrescriptionType.absolute,
                prescribedWeightKg: scale(
                  set.prescribedWeightKg,
                  isWarmup: set.setType == SetType.warmup,
                ),
                prescribedWeightPct1rm: null,
                bodyweightMultiplier: null,
                loadSelectionNote: null,
                isCalibrationEstimate: false,
              ),
        ],
      ),
    );
  }

  static double? topWeight(GeneratedExercise exercise) {
    final loads = exercise.workingSets
        .map((set) => set.prescribedWeightKg)
        .nonNulls
        .where((value) => value > 0);
    return loads.isEmpty ? null : loads.reduce((a, b) => a > b ? a : b);
  }

  static GeneratedExercise _withoutWeights(
    GeneratedExercise exercise, {
    String? note,
  }) => exercise.copyWith(
    sets: [
      for (final set in exercise.sets)
        set.copyWith(
          weightPrescriptionType: null,
          prescribedWeightKg: null,
          prescribedWeightPct1rm: null,
          bodyweightMultiplier: null,
          loadSelectionNote: note,
          isCalibrationEstimate: note != null,
        ),
    ],
  );

  /// Puts another exercise in the slot. Its old weight says nothing about the
  /// new one, so weights are cleared and marked for calibration.
  static GeneratedExercise swap(
    GeneratedExercise exercise, {
    required int exerciseId,
    required ExerciseFacts facts,
  }) => _withoutWeights(exercise, note: AiGenerationStrings.swapped).copyWith(
    exerciseId: exerciseId,
    name: facts.name,
    loggingType: facts.loggingType,
    isLowerBody: facts.isLowerBody,
    tempo: null,
    cues: const [],
    substitutionNote: null,
    progressionNote: null,
  );

  /// Puts [exercise] back into [workout]. Members of a superset share their
  /// number of rounds.
  static GeneratedWorkout replace(
    GeneratedWorkout workout,
    GeneratedExercise exercise,
  ) {
    final group = exercise.superset?.key;
    final rounds = exercise.workingSets.length;
    return workout.copyWith(
      exercises: [
        for (final item in workout.exercises)
          if (item.id == exercise.id)
            exercise
          else if (group != null && item.superset?.key == group)
            setCount(item, rounds)
          else
            item,
      ],
    );
  }

  /// Removes an exercise. A superset left with one member is dissolved.
  static GeneratedWorkout remove(GeneratedWorkout workout, String id) {
    final left = [
      for (final item in workout.exercises)
        if (item.id != id) item,
    ];
    bool isAlone(GeneratedExercise item) =>
        left
            .where((other) => other.superset?.key == item.superset?.key)
            .length ==
        1;
    return workout.copyWith(
      exercises: [
        for (final item in left)
          item.superset != null && isAlone(item) ? _single(item) : item,
      ],
    );
  }

  static GeneratedExercise _single(GeneratedExercise exercise) {
    final after = exercise.superset?.restAfterSeconds;
    final single = exercise.copyWith(superset: null);
    return after == null ? single : rest(single, after);
  }
}
