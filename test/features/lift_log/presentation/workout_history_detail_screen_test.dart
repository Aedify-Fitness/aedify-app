import 'package:aedify/features/analytics/application/personal_record_providers.dart';
import 'package:aedify/features/analytics/domain/personal_record.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_item.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_correction.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/lift_log/data/workout_history_repository.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_view_data.dart';
import 'package:aedify/features/lift_log/domain/workout_history_exercise_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/lift_log/presentation/workout_history_detail_screen.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeWorkoutHistoryRepository implements WorkoutHistoryRepository {
  @override
  Future<List<ExerciseHistorySession>> listExerciseHistory(
    int exerciseId,
  ) async => [];

  @override
  Future<void> setSessionFeel({
    required String sessionId,
    required int? perceivedDifficulty,
  }) async {}

  @override
  Future<void> setSessionNotes({
    required String sessionId,
    required String notes,
  }) async {}

  @override
  Future<void> correctSession({
    required String sessionId,
    required List<WorkoutHistorySetCorrection> corrections,
  }) async => throw UnimplementedError();

  const _FakeWorkoutHistoryRepository(this.detail);

  final WorkoutHistoryDetailViewData? detail;

  @override
  Future<WorkoutHistoryDetailViewData?> getSessionDetail(
    String sessionId,
  ) async {
    return detail;
  }

  @override
  Future<List<WorkoutHistoryListItem>> listCompletedSessions() async => [];
}

Widget _wrap(
  WorkoutHistoryDetailViewData? detail, {
  List<PersonalRecord> records = const [],
  double scale = 1,
  bool dark = false,
}) {
  final router = GoRouter(
    initialLocation: '/history/session-1',
    routes: [
      GoRoute(
        path: '/history/:sessionId',
        builder: (context, state) => WorkoutHistoryDetailScreen(
          sessionId: state.pathParameters['sessionId']!,
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      AppProviders.workoutHistoryRepositoryProvider.overrideWith(
        (ref) => _FakeWorkoutHistoryRepository(detail),
      ),
      PersonalRecordProviders.recordsProvider.overrideWith(
        (ref, id) => AsyncData(
          PersonalRecordSummary(current: const [], history: records),
        ),
      ),
    ],
    child: MaterialApp.router(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          alwaysUse24HourFormat: true,
        ),
        child: child!,
      ),
    ),
  );
}

WorkoutHistorySetItem _set(String id, int index, double kg, int reps) =>
    WorkoutHistorySetItem(
      id: id,
      setIndex: index,
      setType: SetType.working,
      completed: true,
      skipped: false,
      actualWeightKg: kg,
      actualReps: reps,
      actualRpe: 8,
    );

WorkoutHistoryDetailViewData _detail({int? feel}) =>
    WorkoutHistoryDetailViewData(
      sessionId: 'session-1',
      name: 'Upper Strength',
      source: SessionSource.savedWorkout,
      startedAt: DateTime(2026, 12, 17, 9, 12),
      completedAt: DateTime(2026, 12, 17, 10, 4),
      durationSeconds: 3160,
      notes: 'Moved well and kept every rep controlled.',
      perceivedDifficulty: feel,
      exercises: [
        WorkoutHistoryExerciseItem(
          id: 'exercise-1',
          exerciseId: 1,
          exerciseName: 'Bench Press',
          sortOrder: 0,
          sets: [_set('b1', 0, 80, 8), _set('b2', 1, 82.5, 6)],
        ),
        WorkoutHistoryExerciseItem(
          id: 'exercise-2',
          exerciseId: 2,
          exerciseName: 'Barbell Row',
          sortOrder: 1,
          sets: [_set('r1', 0, 60, 10)],
        ),
      ],
    );

String _tileText(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('history_detail_stats')),
        matching: find.byType(Text),
      ),
    )
    .map((text) => text.data)
    .join(' ');

void main() {
  testWidgets('shows the session header, totals, sets and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        _detail(),
        records: [
          PersonalRecord(
            exerciseId: 1,
            type: PersonalRecordType.maxWeight,
            value: 82.5,
            previousValue: 80,
            setLogId: 'b2',
            sessionId: 'session-1',
            achievedAt: DateTime(2026, 12, 17, 10),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    expect(find.text('Upper Strength'), findsOneWidget);
    expect(find.text('Thu 17 Dec · 09:12–10:04'), findsOneWidget);
    // 80×8 + 82.5×6 + 60×10 = 1735 kg; no feel saved, so the sets tile.
    final tiles = _tileText(tester);
    expect(tiles, contains('52:40'));
    expect(tiles, contains('1.74K kg'));
    expect(tiles, contains('3'));
    expect(tiles, isNot(contains(WorkoutHistoryStrings.feel)));
    expect(
      find.text('Moved well and kept every rep controlled.'),
      findsOneWidget,
    );
    expect(find.text('80 kg × 8'), findsOneWidget);
    expect(find.text('82.5 kg × 6'), findsOneWidget);
    expect(find.text('RPE 8'), findsNWidgets(3));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('history_exercise_exercise-1')),
        matching: find.text(WorkoutHistoryStrings.pr),
      ),
      findsOneWidget,
    );
    expect(find.text(WorkoutHistoryStrings.pr), findsOneWidget);
    expect(find.byKey(const Key('history_repeat_workout')), findsOneWidget);
    expect(find.byKey(const ValueKey('history_share')), findsOneWidget);
    expect(find.text(WorkoutHistoryStrings.soon), findsOneWidget);
  });

  testWidgets('a saved feel replaces the sets tile', (tester) async {
    await tester.pumpWidget(_wrap(_detail(feel: 3)));
    await tester.pumpAndSettle();
    final tiles = _tileText(tester);
    expect(tiles, contains(WorkoutHistoryStrings.feel));
    expect(tiles, contains('Hard'));
  });

  for (final dark in [false, true]) {
    testWidgets('fits 320 wide at 2x text (dark: $dark)', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(_detail(feel: 2), scale: 2, dark: dark));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('workout_history_detail_scroll')),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('renders a deliberate missing-session state', (tester) async {
    await tester.pumpWidget(_wrap(null));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.missingSession), findsOneWidget);
  });
}
