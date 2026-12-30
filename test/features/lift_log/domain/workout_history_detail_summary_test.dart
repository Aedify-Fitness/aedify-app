import 'package:aedify/features/lift_log/domain/session_feel.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_summary.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_view_data.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

WorkoutHistorySetItem _set(
  String id, {
  SetType type = SetType.working,
  double? kg,
  int? reps,
  bool completed = true,
}) => WorkoutHistorySetItem(
  id: id,
  setIndex: 0,
  setType: type,
  completed: completed,
  skipped: !completed,
  actualWeightKg: kg,
  actualReps: reps,
);

void main() {
  test('volume counts logged weighted working sets only', () {
    final detail = WorkoutHistoryDetailViewData(
      sessionId: 's',
      name: 'Upper',
      source: SessionSource.standalone,
      startedAt: DateTime(2026, 12, 17),
      exercises: [
        WorkoutHistoryExerciseItem(
          id: 'e',
          exerciseId: 1,
          exerciseName: 'Bench',
          sortOrder: 0,
          sets: [
            _set('warm', type: SetType.warmup, kg: 40, reps: 10),
            _set('w1', kg: 80, reps: 8),
            _set('bw', reps: 12),
            _set('skip', completed: false),
          ],
        ),
      ],
    );
    final summary = WorkoutHistoryDetailSummary.of(detail);
    expect(summary.volumeKg, 640);
    expect(summary.loggedSets, 3);
    expect(summary.totalSets, 4);
  });

  test('feel values map 1–4 and reject anything else', () {
    expect(SessionFeel.fromValue(1), SessionFeel.easy);
    expect(SessionFeel.fromValue(4), SessionFeel.brutal);
    expect(SessionFeel.fromValue(8), isNull);
    expect(SessionFeel.isValid(null), isTrue);
    expect(SessionFeel.isValid(0), isFalse);
  });
}
