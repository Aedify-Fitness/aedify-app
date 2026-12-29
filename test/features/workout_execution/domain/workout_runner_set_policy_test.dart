import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_policy.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

abstract final class _SetFixtures {
  static WorkoutRunnerSetItem get target => WorkoutRunnerSetItem(
    id: 'set',
    exerciseId: 1,
    setIndex: 0,
    setType: SetType.working,
    performedAt: DateTime(2026),
    completed: false,
    skipped: false,
    prescribedRepsExact: 8,
    prescribedWeightKg: 40,
    prescribedRpeMin: 8,
    prescribedRir: 2,
  );
}

void main() {
  group('withTargets', () {
    test('fills empty reps, weight and effort from the targets', () {
      final filled = WorkoutRunnerSetPolicy.withTargets(_SetFixtures.target);
      expect(filled.actualReps, 8);
      expect(filled.actualWeightKg, 40);
      expect(filled.actualRpe, 8);
      expect(filled.actualRir, 2);
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          filled,
          loggingType: ExerciseLoggingType.repsWeight,
        ),
        isTrue,
      );
    });

    test('ranges use their lower end', () {
      final filled = WorkoutRunnerSetPolicy.withTargets(
        WorkoutRunnerSetItem(
          id: 'range',
          exerciseId: 1,
          setIndex: 0,
          setType: SetType.working,
          performedAt: DateTime(2026),
          completed: false,
          skipped: false,
          prescribedRepsMin: 8,
          prescribedRepsMax: 12,
          prescribedRpeMin: 7,
          prescribedRpeMax: 8,
        ),
      );
      expect(filled.actualReps, 8);
      expect(filled.actualRpe, 7);
      expect(filled.actualRir, 3);
      expect(filled.actualWeightKg, isNull);
    });

    test('an RIR-only target fills effort as its RPE', () {
      final filled = WorkoutRunnerSetPolicy.withTargets(
        WorkoutRunnerSetItem(
          id: 'rir',
          exerciseId: 1,
          setIndex: 0,
          setType: SetType.working,
          performedAt: DateTime(2026),
          completed: false,
          skipped: false,
          prescribedRepsExact: 5,
          prescribedRir: 3,
        ),
      );
      expect(filled.actualRpe, 7);
      expect(filled.actualRir, 3);
    });

    test('fills duration and distance targets', () {
      final set = WorkoutRunnerSetItem(
        id: 'cardio',
        exerciseId: 1,
        setIndex: 0,
        setType: SetType.working,
        performedAt: DateTime(2026),
        completed: false,
        skipped: false,
        prescribedDurationSeconds: 600,
        prescribedDistanceMeters: 2000,
      );
      final filled = WorkoutRunnerSetPolicy.withTargets(set);
      expect(filled.actualDurationSeconds, 600);
      expect(filled.actualDistanceMeters, 2000);
      for (final type in [
        ExerciseLoggingType.duration,
        ExerciseLoggingType.distance,
      ]) {
        expect(
          WorkoutRunnerSetPolicy.canComplete(set, loggingType: type),
          isFalse,
        );
        expect(
          WorkoutRunnerSetPolicy.canComplete(filled, loggingType: type),
          isTrue,
        );
      }
      final typed = WorkoutRunnerSetPolicy.withTargets(
        set.copyWith(actualDurationSeconds: 540, actualDistanceMeters: 1850),
      );
      expect(typed.actualDurationSeconds, 540);
      expect(typed.actualDistanceMeters, 1850);
    });

    test('typed values are kept', () {
      final filled = WorkoutRunnerSetPolicy.withTargets(
        _SetFixtures.target.copyWith(
          actualReps: 6,
          actualWeightKg: 42.5,
          actualRpe: 9.5,
          actualRir: 0,
        ),
      );
      expect(filled.actualReps, 6);
      expect(filled.actualWeightKg, 42.5);
      expect(filled.actualRpe, 9.5);
      expect(filled.actualRir, 0);
    });

    test('nothing prescribed leaves the set unchanged and unloggable', () {
      final set = WorkoutRunnerSetItem(
        id: 'empty',
        exerciseId: 1,
        setIndex: 0,
        setType: SetType.working,
        performedAt: DateTime(2026),
        completed: false,
        skipped: false,
      );
      final filled = WorkoutRunnerSetPolicy.withTargets(set);
      expect(identical(filled, set), isTrue);
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          filled,
          loggingType: ExerciseLoggingType.repsWeight,
        ),
        isFalse,
      );
    });
  });

  test(
    'duration requires time and keeps distance optional even with distance targets',
    () {
      final set = WorkoutRunnerSetItem(
        id: 'distance-only',
        exerciseId: 1,
        setIndex: 0,
        setType: SetType.working,
        performedAt: DateTime(2026),
        completed: false,
        skipped: false,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          set,
          loggingType: ExerciseLoggingType.duration,
        ),
        isFalse,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          set.copyWith(actualDistanceMeters: 1000),
          loggingType: ExerciseLoggingType.duration,
        ),
        isFalse,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          set.copyWith(actualDurationSeconds: 90),
          loggingType: ExerciseLoggingType.duration,
        ),
        isTrue,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          set.copyWith(
            prescribedDurationSeconds: 90,
            actualDistanceMeters: 1000,
          ),
          loggingType: ExerciseLoggingType.duration,
        ),
        isFalse,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          set.copyWith(
            prescribedDistanceMeters: 1000,
            actualDurationSeconds: 90,
          ),
          loggingType: ExerciseLoggingType.duration,
        ),
        isTrue,
      );
    },
  );

  test(
    'substitution keeps completed strength results valid after a timed replacement',
    () {
      final original = _SetFixtures.target.copyWith(
        actualReps: 8,
        actualWeightKg: 40,
        completed: true,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          original,
          loggingType: ExerciseLoggingType.duration,
          currentExerciseId: 2,
        ),
        isTrue,
      );
      expect(
        WorkoutRunnerSetPolicy.canComplete(
          original.copyWith(exerciseId: 2),
          loggingType: ExerciseLoggingType.duration,
          currentExerciseId: 2,
        ),
        isFalse,
      );
    },
  );

  test('prescriptions cannot count as actual logged results', () {
    expect(WorkoutRunnerSetPolicy.canComplete(_SetFixtures.target), isFalse);
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        _SetFixtures.target.copyWith(actualWeightKg: 35, actualReps: 7),
      ),
      isTrue,
    );
  });

  test('bodyweight reps require no actual weight, despite a weight target', () {
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        _SetFixtures.target.copyWith(actualReps: 12),
        loggingType: ExerciseLoggingType.repsOnly,
      ),
      isTrue,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        _SetFixtures.target,
        loggingType: ExerciseLoggingType.repsOnly,
      ),
      isFalse,
    );
  });

  test('time and distance activities require appropriate positive actuals', () {
    final timed = _SetFixtures.target.copyWith(prescribedDurationSeconds: 60);
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        timed,
        loggingType: ExerciseLoggingType.duration,
      ),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        timed.copyWith(actualDurationSeconds: 55),
        loggingType: ExerciseLoggingType.duration,
      ),
      isTrue,
    );
    final distance = _SetFixtures.target.copyWith(
      prescribedDistanceMeters: 1000,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        distance.copyWith(actualDistanceMeters: 950),
        loggingType: ExerciseLoggingType.duration,
      ),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        distance.copyWith(actualDistanceMeters: 0),
        loggingType: ExerciseLoggingType.duration,
      ),
      isFalse,
    );
  });

  test('optional effort is validated when provided and zero RIR is valid', () {
    final actual = _SetFixtures.target.copyWith(
      actualReps: 8,
      actualWeightKg: 0,
    );
    expect(WorkoutRunnerSetPolicy.canComplete(actual), isTrue);
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        actual.copyWith(actualRpe: 1, actualRir: 0),
      ),
      isTrue,
    );
    for (final value in [0.0, 10.5, double.nan, double.infinity]) {
      expect(
        WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualRpe: value)),
        isFalse,
      );
    }
    expect(
      WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualRir: -1)),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualRir: 6)),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualRir: 5)),
      isTrue,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualWeightKg: -1)),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(actual.copyWith(actualReps: 0)),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        actual.copyWith(actualDurationSeconds: 0),
      ),
      isFalse,
    );
  });

  test('distance sets need a positive distance; time is optional', () {
    WorkoutRunnerSetItem set({double? metres, int? seconds}) =>
        WorkoutRunnerSetItem(
          id: 'd',
          exerciseId: 1,
          setIndex: 0,
          setType: SetType.working,
          performedAt: DateTime(2026, 12, 23),
          completed: true,
          skipped: false,
          actualDistanceMeters: metres,
          actualDurationSeconds: seconds,
        );
    const type = ExerciseLoggingType.distance;
    expect(
      WorkoutRunnerSetPolicy.canComplete(set(seconds: 90), loggingType: type),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(set(metres: 400), loggingType: type),
      isTrue,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(set(metres: 0), loggingType: type),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.hasCompletedLog(
        set(metres: 400, seconds: 90),
        loggingType: type,
      ),
      isTrue,
    );
    expect(
      WorkoutRunnerSetPolicy.hasCompletedLog(
        set(seconds: 90),
        loggingType: type,
      ),
      isFalse,
    );
  });

  test('weighted holds need both a time and a weight', () {
    WorkoutRunnerSetItem set({double? kg, int? seconds}) =>
        WorkoutRunnerSetItem(
          id: 'h',
          exerciseId: 1639,
          setIndex: 0,
          setType: SetType.working,
          performedAt: DateTime(2026, 12, 29),
          completed: true,
          skipped: false,
          actualWeightKg: kg,
          actualDurationSeconds: seconds,
        );
    const type = ExerciseLoggingType.durationWeight;
    expect(
      WorkoutRunnerSetPolicy.canComplete(set(seconds: 45), loggingType: type),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(set(kg: 20), loggingType: type),
      isFalse,
    );
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        set(kg: 20, seconds: 45),
        loggingType: type,
      ),
      isTrue,
    );
    expect(
      WorkoutRunnerSetPolicy.hasCompletedLog(
        set(kg: 20, seconds: 45),
        loggingType: type,
      ),
      isTrue,
    );
  });

  test('weight and time targets autofill and infer the weighted hold type', () {
    final target = WorkoutRunnerSetItem(
      id: 'h',
      exerciseId: 1639,
      setIndex: 0,
      setType: SetType.working,
      performedAt: DateTime(2026, 12, 29),
      completed: false,
      skipped: false,
      prescribedWeightKg: 20,
      prescribedDurationSeconds: 45,
    );
    expect(
      WorkoutRunnerSetPolicy.loggingType(target),
      ExerciseLoggingType.durationWeight,
    );
    final filled = WorkoutRunnerSetPolicy.withTargets(target);
    expect(filled.actualWeightKg, 20);
    expect(filled.actualDurationSeconds, 45);
    expect(
      WorkoutRunnerSetPolicy.canComplete(
        filled,
        loggingType: ExerciseLoggingType.durationWeight,
      ),
      isTrue,
    );
  });
}
