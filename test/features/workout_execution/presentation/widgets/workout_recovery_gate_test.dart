import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_execution/application/abandon_workout_session_use_case.dart';
import 'package:aedify/features/workout_execution/application/workout_recovery_providers.dart';
import 'package:aedify/features/workout_execution/data/workout_pause_marker.dart';
import 'package:aedify/features/workout_execution/domain/workout_recovery_launch.dart';
import 'package:aedify/features/workout_execution/domain/workout_recovery_summary.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_exercise_item.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_set_item.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/workout_recovery_gate.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/constants/dialog_strings.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeMarker implements WorkoutPauseMarker {
  _FakeMarker({this.pausedId});

  final String? pausedId;

  @override
  Future<bool> wasPaused(String sessionId) async => sessionId == pausedId;

  @override
  Future<void> markPaused(String sessionId) async {}

  @override
  Future<void> clear() async {}
}

class _FakeAbandon implements AbandonWorkoutSessionUseCase {
  final abandoned = <String>[];

  @override
  Future<void> abandon(String sessionId) async => abandoned.add(sessionId);
}

class _Fixture {
  _Fixture._();

  static final start = DateTime.utc(2026, 12, 1, 9);

  /// [logged] completed sets, the last one 24 minutes after the start.
  static WorkoutRunnerSessionViewData session({
    int logged = 9,
    int? durationSeconds,
  }) => WorkoutRunnerSessionViewData(
    sessionId: 'session-1',
    name: 'Upper A',
    source: SessionSource.savedWorkout,
    status: WorkoutSessionStatus.inProgress,
    startedAt: start,
    durationSeconds: durationSeconds,
    exercises: [
      WorkoutRunnerExerciseItem(
        id: 'exercise-1',
        exerciseId: 1,
        exerciseName: 'Bench press',
        sortOrder: 0,
        sets: [
          for (var index = 0; index < 10; index++)
            WorkoutRunnerSetItem(
              id: 'set-$index',
              exerciseId: 1,
              setIndex: index,
              setType: SetType.working,
              performedAt: start.add(
                Duration(
                  minutes: index < logged ? (index + 1) * 24 ~/ logged : 0,
                ),
              ),
              completed: index < logged,
              skipped: false,
            ),
        ],
      ),
    ],
  );

  static Future<({_FakeAbandon abandon, List<Object?> launches})> pump(
    WidgetTester tester, {
    WorkoutRunnerSessionViewData? session,
    String? pausedId,
  }) async {
    final abandon = _FakeAbandon();
    final launches = <Object?>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const WorkoutRecoveryGate(child: Scaffold(body: Text('home'))),
        ),
        GoRoute(
          path: AppRoutes.workoutRunnerActive().path,
          name: AppRoutes.workoutRunnerActive().name,
          builder: (_, state) {
            launches.add(state.extra);
            return const Scaffold(body: Text('runner'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.activeWorkoutSessionProvider.overrideWith(
            (_) async => session,
          ),
          AppProviders.abandonWorkoutSessionUseCaseProvider.overrideWithValue(
            abandon,
          ),
          WorkoutRecoveryProviders.pauseMarkerProvider.overrideWithValue(
            _FakeMarker(pausedId: pausedId),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (abandon: abandon, launches: launches);
  }
}

void main() {
  group('WorkoutRecoverySummary', () {
    test('counts logged sets and time up to the last one', () {
      final summary = WorkoutRecoverySummary.of(_Fixture.session());
      expect(summary.loggedSets, 9);
      expect(summary.minutes, 24);
      expect(summary.canFinish, isTrue);
    });

    test('uses the stored duration of a paused session', () {
      final summary = WorkoutRecoverySummary.of(
        _Fixture.session(durationSeconds: 600),
      );
      expect(summary.minutes, 10);
    });

    test('no logged sets cannot be finished', () {
      final summary = WorkoutRecoverySummary.of(_Fixture.session(logged: 0));
      expect(summary.loggedSets, 0);
      expect(summary.elapsedSeconds, 0);
      expect(summary.canFinish, isFalse);
    });
  });

  testWidgets('offers to recover an interrupted workout', (tester) async {
    await _Fixture.pump(tester, session: _Fixture.session());
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsOneWidget);
    expect(
      find.text(
        DialogStrings.recoverWorkoutMessage(
          workoutName: 'Upper A',
          loggedSets: 9,
          minutes: 24,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text(DialogStrings.finishAndSave), findsOneWidget);
  });

  testWidgets('stays quiet with no workout in progress', (tester) async {
    await _Fixture.pump(tester);
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsNothing);
  });

  testWidgets('stays quiet for a workout paused on purpose', (tester) async {
    await _Fixture.pump(
      tester,
      session: _Fixture.session(),
      pausedId: 'session-1',
    );
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsNothing);
  });

  testWidgets('hides Finish when no sets were logged', (tester) async {
    await _Fixture.pump(tester, session: _Fixture.session(logged: 0));
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsOneWidget);
    expect(find.text(DialogStrings.finishAndSave), findsNothing);
  });

  testWidgets('Resume opens the runner on that session', (tester) async {
    final result = await _Fixture.pump(tester, session: _Fixture.session());
    await tester.tap(find.byKey(const Key('workout_recovery_resume')));
    await tester.pumpAndSettle();
    expect(find.text('runner'), findsOneWidget);
    expect(result.launches.single, 'session-1');
  });

  testWidgets('Finish opens the runner to save with the logged time', (
    tester,
  ) async {
    final result = await _Fixture.pump(tester, session: _Fixture.session());
    await tester.tap(find.byKey(const Key('workout_recovery_finish')));
    await tester.pumpAndSettle();
    final launch = result.launches.single! as WorkoutRecoveryLaunch;
    expect(launch.sessionId, 'session-1');
    expect(launch.durationSeconds, 24 * 60);
  });

  testWidgets('Discard asks first, then abandons the session', (tester) async {
    final result = await _Fixture.pump(tester, session: _Fixture.session());
    await tester.tap(find.byKey(const Key('workout_recovery_discard')));
    await tester.pumpAndSettle();
    expect(find.text(DialogStrings.cancelWorkoutTitle), findsOneWidget);
    expect(result.abandon.abandoned, isEmpty);

    await tester.tap(find.text(AppStrings.cancelWorkout));
    await tester.pumpAndSettle();
    expect(result.abandon.abandoned, ['session-1']);
    expect(find.text(AppStrings.workoutCancelled), findsOneWidget);
  });

  testWidgets('Discard then Keep training leaves the workout', (tester) async {
    final result = await _Fixture.pump(tester, session: _Fixture.session());
    await tester.tap(find.byKey(const Key('workout_recovery_discard')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep training'));
    await tester.pumpAndSettle();
    expect(result.abandon.abandoned, isEmpty);
  });

  testWidgets('asks only once per launch', (tester) async {
    await _Fixture.pump(tester, session: _Fixture.session());
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.text('home')),
    );
    container.invalidate(AppProviders.activeWorkoutSessionProvider);
    await tester.pumpAndSettle();
    expect(find.text(DialogStrings.recoverWorkoutTitle), findsNothing);
  });

  test('message wording', () {
    expect(
      DialogStrings.recoverWorkoutMessage(
        workoutName: 'Legs',
        loggedSets: 1,
        minutes: 1,
      ),
      'Aedify closed during Legs. You had logged 1 set, 1 minute in.',
    );
    expect(
      DialogStrings.recoverWorkoutMessage(
        workoutName: 'Legs',
        loggedSets: 0,
        minutes: 0,
      ),
      'Aedify closed during Legs. You had not logged any sets yet.',
    );
  });
}
