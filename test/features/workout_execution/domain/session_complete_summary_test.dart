import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/workout_execution/domain/session_complete_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_complete_layout.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:flutter_test/flutter_test.dart';

abstract final class _Fixtures {
  static final start = DateTime(2026, 12, 1, 9);

  static WorkoutRunnerSetItem set(
    String id, {
    bool completed = true,
    double? weight = 100,
    int? reps = 5,
    double? prescribedWeight = 100,
    int? prescribedReps = 5,
  }) => WorkoutRunnerSetItem(
    id: id,
    exerciseId: 1,
    setIndex: 0,
    setType: SetType.working,
    performedAt: start,
    completed: completed,
    skipped: false,
    prescribedWeightKg: prescribedWeight,
    prescribedRepsExact: prescribedReps,
    actualWeightKg: weight,
    actualReps: reps,
  );

  static WorkoutRunnerExerciseItem exercise(
    String id,
    List<WorkoutRunnerSetItem> sets,
  ) => WorkoutRunnerExerciseItem(
    id: id,
    exerciseId: id == 'a' ? 1 : 2,
    exerciseName: id == 'a' ? 'Bench' : 'Row',
    sortOrder: 0,
    sets: sets,
  );

  static WorkoutRunnerSessionViewData session(
    List<WorkoutRunnerExerciseItem> exercises, {
    int? duration,
  }) => WorkoutRunnerSessionViewData(
    sessionId: 's1',
    name: 'Upper A',
    source: SessionSource.savedWorkout,
    status: WorkoutSessionStatus.completed,
    startedAt: start,
    completedAt: start.add(const Duration(minutes: 52, seconds: 40)),
    durationSeconds: duration,
    exercises: exercises,
  );
}

void main() {
  test('totals completed volume, sets, exercises and planned-volume share', () {
    final summary = SessionCompleteSummary.from(
      _Fixtures.session([
        _Fixtures.exercise('a', [
          _Fixtures.set('a1'),
          _Fixtures.set('a2', completed: false, weight: null, reps: null),
        ]),
        _Fixtures.exercise('b', [_Fixtures.set('b1', weight: 50, reps: 10)]),
      ]),
    );
    expect(summary.durationSeconds, 52 * 60 + 40);
    expect(summary.volumeKg, 1000);
    expect(summary.completedSets, 2);
    expect(summary.totalSets, 3);
    expect(summary.completedExercises, 1);
    expect(summary.totalExercises, 2);
    expect(summary.completionPercent, 67);
  });

  test('falls back to completed-set share without full prescriptions', () {
    final summary = SessionCompleteSummary.from(
      _Fixtures.session([
        _Fixtures.exercise('a', [
          _Fixtures.set('a1', prescribedWeight: null),
          _Fixtures.set('a2', completed: false),
          _Fixtures.set('a3', completed: false),
          _Fixtures.set('a4', completed: false),
        ]),
      ], duration: 60),
    );
    expect(summary.durationSeconds, 60);
    expect(summary.completionPercent, 25);
  });

  test('formats duration, compact volume and record improvements', () {
    expect(SessionCompleteFormat.duration(52 * 60 + 40), '52:40');
    expect(SessionCompleteFormat.duration(3723), '1:02:03');
    expect(SessionCompleteFormat.volume(720, PreferredUnit.metric), '720 kg');
    final record = PersonalRecord(
      exerciseId: 1,
      type: PersonalRecordType.maxWeight,
      value: 103.5,
      previousValue: 100,
      setLogId: 'a1',
      sessionId: 's1',
      achievedAt: DateTime(2026, 12, 1),
    );
    expect(
      SessionCompleteFormat.recordDelta(record, PreferredUnit.metric),
      '+3.5 kg',
    );
    final entries = SessionRecordEntry.fromHistory(
      history: [
        record,
        PersonalRecord(
          exerciseId: 2,
          type: PersonalRecordType.maxWeight,
          value: 60,
          setLogId: 'b1',
          sessionId: 's1',
          achievedAt: DateTime(2026, 12, 1),
        ),
        PersonalRecord(
          exerciseId: 1,
          type: PersonalRecordType.maxWeight,
          value: 90,
          previousValue: 80,
          setLogId: 'old',
          sessionId: 'older',
          achievedAt: DateTime(2026, 11, 1),
        ),
      ],
      sessionId: 's1',
      exercises: [_Fixtures.exercise('a', const [])],
      unit: PreferredUnit.metric,
    );
    expect(entries, hasLength(1));
    expect(entries.single.exerciseName, 'Bench');
    expect(entries.single.delta, '+3.5 kg');
  });
}
