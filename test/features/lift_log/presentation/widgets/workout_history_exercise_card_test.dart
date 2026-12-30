import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/presentation/widgets/workout_history_exercise_card.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget widget) {
  return MaterialApp(home: Scaffold(body: widget));
}

void main() {
  testWidgets('displays exercise name', (tester) async {
    final item = WorkoutHistoryExerciseItem(
      id: 'e1',
      exerciseId: 1,
      exerciseName: 'Bench Press',
      sortOrder: 0,
      sets: [
        WorkoutHistorySetItem(
          id: 's1',
          setIndex: 0,
          setType: SetType.working,
          completed: true,
          skipped: false,
          actualReps: 10,
          actualWeightKg: 100.0,
        ),
      ],
    );

    await tester.pumpWidget(_wrap(WorkoutHistoryExerciseCard(item: item)));

    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.byKey(const ValueKey('history_exercise_e1')), findsOneWidget);
    expect(find.text('100 kg × 10'), findsOneWidget);
    expect(find.text(WorkoutHistoryStrings.pr), findsNothing);
  });

  testWidgets('marks a record with a PR badge', (tester) async {
    const item = WorkoutHistoryExerciseItem(
      id: 'e1',
      exerciseId: 1,
      exerciseName: 'Bench Press',
      sortOrder: 0,
      sets: [],
    );
    await tester.pumpWidget(
      _wrap(const WorkoutHistoryExerciseCard(item: item, hasRecord: true)),
    );
    expect(find.text(WorkoutHistoryStrings.pr), findsOneWidget);
  });

  testWidgets('displays exercise notes when present', (tester) async {
    final item = WorkoutHistoryExerciseItem(
      id: 'e1',
      exerciseId: 1,
      exerciseName: 'Bench Press',
      sortOrder: 0,
      sets: [],
      notes: 'Felt strong on these',
    );

    await tester.pumpWidget(_wrap(WorkoutHistoryExerciseCard(item: item)));

    expect(find.text('Felt strong on these'), findsOneWidget);
  });

  testWidgets('shows sets section even with zero sets', (tester) async {
    final item = WorkoutHistoryExerciseItem(
      id: 'e1',
      exerciseId: 1,
      exerciseName: 'Squat',
      sortOrder: 0,
      sets: [],
    );

    await tester.pumpWidget(_wrap(WorkoutHistoryExerciseCard(item: item)));

    expect(find.text('Squat'), findsOneWidget);
    expect(find.text(AppStrings.noSetsYet), findsOneWidget);
  });

  testWidgets('numbers working sets after warm-ups from 1', (tester) async {
    final item = WorkoutHistoryExerciseItem(
      id: 'e1',
      exerciseId: 1,
      exerciseName: 'Bench Press',
      sortOrder: 0,
      sets: [
        for (final (i, type) in [
          SetType.warmup,
          SetType.working,
          SetType.working,
        ].indexed)
          WorkoutHistorySetItem(
            id: 's$i',
            setIndex: i,
            setType: type,
            completed: true,
            skipped: false,
            actualReps: 5,
            actualWeightKg: 60.0 + i,
          ),
      ],
    );
    await tester.pumpWidget(_wrap(WorkoutHistoryExerciseCard(item: item)));
    expect(find.text(WorkoutHistoryStrings.warmupIndex), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });
}
