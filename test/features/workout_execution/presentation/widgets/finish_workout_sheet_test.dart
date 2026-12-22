import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/presentation/finish_workout_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/finish_workout_sheet.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Calls {
  final finished = <String?>[];
  int keep = 0;
  int discard = 0;
  int pause = 0;
}

WorkoutRunnerSessionViewData _session({required int done, int total = 3}) =>
    WorkoutRunnerSessionViewData(
      sessionId: 'session-1',
      name: 'Upper A',
      source: SessionSource.savedWorkout,
      status: WorkoutSessionStatus.inProgress,
      startedAt: DateTime(2026, 12, 22, 10),
      durationSeconds: 31 * 60 + 5,
      exercises: [
        WorkoutRunnerExerciseItem(
          id: 'ex-1',
          exerciseId: 1,
          exerciseName: 'Bench Press',
          sortOrder: 0,
          sets: [
            for (var i = 0; i < total; i++)
              WorkoutRunnerSetItem(
                id: 's$i',
                exerciseId: 1,
                setIndex: i,
                setType: SetType.working,
                performedAt: DateTime(2026, 12, 22),
                completed: i < done,
                skipped: false,
                actualWeightKg: i < done ? 100 : null,
                actualReps: i < done ? 10 : null,
              ),
          ],
        ),
      ],
    );

Future<_Calls> _pump(
  WidgetTester tester, {
  required WorkoutRunnerSessionViewData session,
  bool withPause = false,
  double width = 390,
  double scale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(
            child: FinishWorkoutSheet(
              session: session,
              unit: PreferredUnit.metric,
              onFinish: calls.finished.add,
              onKeepTraining: () => calls.keep++,
              onDiscard: () => calls.discard++,
              onPause: withPause ? () => calls.pause++ : null,
            ),
          ),
        ),
      ),
    ),
  );
  return calls;
}

void main() {
  testWidgets('summarises logged sets and passes the reason', (tester) async {
    final calls = await _pump(tester, session: _session(done: 2));
    expect(find.text(FinishWorkoutStrings.title), findsOneWidget);
    expect(find.text(FinishWorkoutStrings.message(2, 3)), findsOneWidget);
    expect(find.text('31:05'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('2K kg'), findsOneWidget);
    expect(find.byKey(const ValueKey('finish_workout_pause')), findsNothing);

    await tester.tap(find.text(AppStrings.finishEarlyReasonOutOfTime));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finish_workout_save')));
    expect(calls.finished, [AppStrings.finishEarlyReasonOutOfTime]);

    // Tapping the selected reason again clears it.
    await tester.tap(find.text(AppStrings.finishEarlyReasonOutOfTime));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('finish_workout_save')));
    expect(calls.finished.last, isNull);

    await tester.tap(find.byKey(const ValueKey('finish_workout_keep')));
    await tester.tap(find.byKey(const ValueKey('finish_workout_discard')));
    expect((calls.keep, calls.discard), (1, 1));
  });

  testWidgets('every set logged drops "early" and the reasons', (tester) async {
    await _pump(tester, session: _session(done: 3));
    expect(find.text(FinishWorkoutStrings.allLoggedTitle), findsOneWidget);
    expect(find.text(FinishWorkoutStrings.allLoggedMessage), findsOneWidget);
    expect(find.text(FinishWorkoutStrings.reason), findsNothing);
  });

  testWidgets('back / swipe entry offers Pause and leave', (tester) async {
    final calls = await _pump(
      tester,
      session: _session(done: 1),
      withPause: true,
    );
    await tester.tap(find.byKey(const ValueKey('finish_workout_pause')));
    expect(calls.pause, 1);
  });

  for (final dark in [false, true]) {
    testWidgets('fits 320px at 2x text, dark=$dark', (tester) async {
      await _pump(
        tester,
        session: _session(done: 1),
        withPause: true,
        width: 320,
        scale: 2,
        dark: dark,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
