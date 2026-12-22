import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/programmes/domain/programme_workout_detail_view_data.dart';
import 'package:aedify/features/programmes/presentation/widgets/workout_detail_exercise_flow.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SetPrescriptionItem _set(
  int index, {
  String type = 'working',
  String? reps = '6-8',
  String? rpe = 'RPE 8',
  int? rest = 150,
  int? duration,
}) => SetPrescriptionItem(
  setIndex: index,
  setType: type,
  repsDisplay: reps,
  rpeDisplay: rpe,
  restSeconds: rest,
  durationSeconds: duration,
);

ExerciseDetailItem _exercise(
  int id, {
  List<SetPrescriptionItem>? sets,
  String? group,
  int? order,
  ExerciseLoggingType loggingType = ExerciseLoggingType.repsWeight,
}) => ExerciseDetailItem(
  exerciseId: id,
  name: 'Exercise $id',
  equipment: 'Barbell',
  sets: sets ?? [for (var i = 0; i < 4; i++) _set(i)],
  supersetGroupId: group,
  supersetOrder: order,
  loggingType: loggingType,
);

void main() {
  group('WorkoutDetailRow.build', () {
    test('numbers exercises and letters superset members', () {
      final rows = WorkoutDetailRow.build([
        _exercise(1),
        _exercise(2),
        _exercise(4, group: 'g', order: 1),
        _exercise(3, group: 'g', order: 0),
        _exercise(5),
      ]);
      expect(rows.map((r) => r.tag), ['1', '2', 'A1', 'A2', '5']);
      expect(rows.map((r) => r.exercise.exerciseId), [1, 2, 3, 4, 5]);
      expect(rows.map((r) => r.inSuperset), [false, false, true, true, false]);
    });

    test('second superset group gets letter B', () {
      final rows = WorkoutDetailRow.build([
        _exercise(1, group: 'a', order: 0),
        _exercise(2, group: 'a', order: 1),
        _exercise(3, group: 'b', order: 0),
        _exercise(4, group: 'b', order: 1),
      ]);
      expect(rows.map((r) => r.tag), ['A1', 'A2', 'B1', 'B2']);
    });
  });

  group('WorkoutDetailRow.prescriptionFor', () {
    test('uniform working sets read as sets × reps · effort · rest', () {
      expect(
        WorkoutDetailRow.prescriptionFor(_exercise(1)),
        '4 × 6–8 · RPE 8 · 2:30 rest',
      );
    });

    test('warm-ups are counted separately', () {
      expect(
        WorkoutDetailRow.prescriptionFor(
          _exercise(
            1,
            sets: [
              _set(0, type: 'warmup', reps: '10', rpe: null),
              _set(1),
              _set(2),
            ],
          ),
        ),
        '2 × 6–8 · RPE 8 · +1 warm-up · 2:30 rest',
      );
    });

    test('varying targets fall back to a set count', () {
      expect(
        WorkoutDetailRow.prescriptionFor(
          _exercise(
            1,
            sets: [
              _set(0, reps: '5', rpe: null),
              _set(1, reps: '8', rpe: null),
            ],
          ),
        ),
        '2 sets · 2:30 rest',
      );
    });

    test('superset members say superset; the last one shows pair rest', () {
      expect(
        WorkoutDetailRow.prescriptionFor(
          _exercise(1),
          superset: SupersetPosition.member,
        ),
        '4 × 6–8 · RPE 8 · superset',
      );
      expect(
        WorkoutDetailRow.prescriptionFor(
          _exercise(1, sets: [for (var i = 0; i < 3; i++) _set(i, rest: 90)]),
          superset: SupersetPosition.last,
        ),
        '3 × 6–8 · RPE 8 · 1:30 rest after pair',
      );
    });

    test('duration exercises show seconds', () {
      expect(
        WorkoutDetailRow.prescriptionFor(
          _exercise(
            1,
            loggingType: ExerciseLoggingType.duration,
            sets: [
              for (var i = 0; i < 3; i++)
                _set(i, reps: null, rpe: null, rest: null, duration: 45),
            ],
          ),
        ),
        '3 × 45${AppStrings.secondsUnitAbbreviation}',
      );
    });

    test('no sets is honest', () {
      expect(
        WorkoutDetailRow.prescriptionFor(_exercise(1, sets: const [])),
        AppStrings.noSetsYet,
      );
    });
  });

  testWidgets('tapping a row opens that exercise', (tester) async {
    final tapped = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: WorkoutDetailExerciseFlow(
            exercises: [
              _exercise(1),
              _exercise(2, group: 'g'),
              _exercise(3, group: 'g'),
            ],
            onExerciseTap: tapped.add,
          ),
        ),
      ),
    );
    expect(find.text('A1'), findsOneWidget);
    expect(find.text('A2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout_detail_exercise_3')));
    expect(tapped, [3]);
    expect(tester.takeException(), isNull);
  });
}
