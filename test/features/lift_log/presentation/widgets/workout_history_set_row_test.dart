import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_set_row.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget widget) => MaterialApp(home: Scaffold(body: widget));

WorkoutHistorySetItem _set({
  String id = 's1',
  int setIndex = 0,
  SetType setType = SetType.working,
  bool completed = true,
  bool skipped = false,
  int? actualReps = 10,
  double? actualWeightKg = 100,
  double? actualRpe,
  int? prescribedRepsMin,
  int? prescribedRepsMax,
  double? prescribedWeightKg,
  ExerciseLoggingType? loggingType,
  int? actualDurationSeconds,
  double? actualDistanceMeters,
}) => WorkoutHistorySetItem(
  id: id,
  setIndex: setIndex,
  setType: setType,
  completed: completed,
  skipped: skipped,
  actualReps: actualReps,
  actualWeightKg: actualWeightKg,
  actualRpe: actualRpe,
  prescribedRepsMin: prescribedRepsMin,
  prescribedRepsMax: prescribedRepsMax,
  prescribedWeightKg: prescribedWeightKg,
  loggingType: loggingType,
  exerciseId: loggingType == null ? null : 1,
  actualDurationSeconds: actualDurationSeconds,
  actualDistanceMeters: actualDistanceMeters,
);

void main() {
  group('WorkoutHistorySetRow', () {
    testWidgets('a working set shows index, weight × reps and RPE', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(WorkoutHistorySetRow(item: _set(actualRpe: 7))),
      );
      expect(find.text('1'), findsOneWidget);
      expect(find.text('100 kg × 10'), findsOneWidget);
      expect(find.text('RPE 7'), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.setNumberLabel(1)), findsOne);
    });

    testWidgets('weights follow the preferred unit', (tester) async {
      await tester.pumpWidget(
        _wrap(
          WorkoutHistorySetRow(
            item: _set(actualWeightKg: 82.5, actualReps: 7, actualRpe: 8.5),
            unit: PreferredUnit.imperial,
          ),
        ),
      );
      expect(find.text('181.9 lbs × 7'), findsOneWidget);
      expect(find.text('RPE 8.5'), findsOneWidget);
    });

    testWidgets('a warm-up is marked W and announced as a warm-up', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          WorkoutHistorySetRow(
            item: _set(setType: SetType.warmup, actualWeightKg: 50),
          ),
        ),
      );
      expect(find.text(WorkoutHistoryStrings.warmupIndex), findsOneWidget);
      expect(find.text('50 kg × 10'), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.warmupSet), findsOne);
    });

    testWidgets('bodyweight and timed sets read naturally', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              WorkoutHistorySetRow(
                item: _set(
                  actualWeightKg: null,
                  actualReps: 12,
                  loggingType: ExerciseLoggingType.repsOnly,
                ),
              ),
              WorkoutHistorySetRow(
                item: _set(
                  id: 's2',
                  actualReps: null,
                  actualWeightKg: null,
                  actualDurationSeconds: 45,
                  actualDistanceMeters: 400,
                  loggingType: ExerciseLoggingType.duration,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('12 reps'), findsOneWidget);
      expect(find.text('45 s · 400 m'), findsOneWidget);
    });

    testWidgets('a weighted hold reads as weight × time', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              WorkoutHistorySetRow(
                item: _set(
                  actualReps: null,
                  actualWeightKg: 20,
                  actualDurationSeconds: 45,
                  loggingType: ExerciseLoggingType.durationWeight,
                ),
              ),
              WorkoutHistorySetRow(
                item: _set(
                  id: 's2',
                  actualReps: null,
                  actualWeightKg: null,
                  actualDurationSeconds: 30,
                  loggingType: ExerciseLoggingType.durationWeight,
                ),
              ),
            ],
          ),
        ),
      );
      expect(find.text('20 kg × 45 s'), findsOneWidget);
      // Without a weight the set isn't a complete weighted-hold log.
      expect(find.text('30 s'), findsNothing);
    });

    testWidgets('a skipped set shows its status and planned target', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          WorkoutHistorySetRow(
            item: _set(
              setIndex: 1,
              completed: false,
              skipped: true,
              actualReps: null,
              actualWeightKg: null,
              prescribedRepsMin: 6,
              prescribedRepsMax: 8,
              prescribedWeightKg: 90,
            ),
          ),
        ),
      );
      expect(find.text('2'), findsOneWidget);
      expect(find.text(AppStrings.skipped), findsOneWidget);
      expect(
        find.text(WorkoutHistoryStrings.planned('90 kg × 6–8')),
        findsOneWidget,
      );
    });

    testWidgets('an unlogged set says so', (tester) async {
      await tester.pumpWidget(
        _wrap(
          WorkoutHistorySetRow(
            item: _set(
              completed: false,
              actualReps: null,
              actualWeightKg: null,
              prescribedRepsMin: 6,
              prescribedRepsMax: 6,
            ),
          ),
        ),
      );
      expect(find.text(WorkoutHistoryStrings.notLogged), findsOneWidget);
      expect(find.text(WorkoutHistoryStrings.planned('6 reps')), findsOne);
    });

    testWidgets('an editable row is a button that opens the editor', (
      tester,
    ) async {
      var edits = 0;
      await tester.pumpWidget(
        _wrap(WorkoutHistorySetRow(item: _set(), onEdit: () => edits++)),
      );
      final row = find.byKey(const ValueKey('history_correct_s1'));
      expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
      await tester.tap(row);
      expect(edits, 1);
    });
  });
}
