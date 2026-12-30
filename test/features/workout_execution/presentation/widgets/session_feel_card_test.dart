import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/lift_log/data/workout_history_repository.dart';
import 'package:aedify/features/lift_log/domain/exercise_history_session.dart';
import 'package:aedify/features/lift_log/domain/workout_history_detail_view_data.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/lift_log/domain/workout_history_set_correction.dart';
import 'package:aedify/features/lift_log/workout_history_strings.dart';
import 'package:aedify/features/workout_execution/presentation/widgets/session_feel_card.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements WorkoutHistoryRepository {
  _Repository({this.fail = false});
  final bool fail;
  final saved = <int?>[];

  @override
  Future<void> setSessionFeel({
    required String sessionId,
    required int? perceivedDifficulty,
  }) async {
    if (fail) throw WorkoutHistoryCorrectionFailure.missing;
    saved.add(perceivedDifficulty);
  }

  @override
  Future<void> correctSession({
    required String sessionId,
    required List<WorkoutHistorySetCorrection> corrections,
  }) async => throw UnimplementedError();

  @override
  Future<WorkoutHistoryDetailViewData?> getSessionDetail(String id) async =>
      null;

  @override
  Future<List<ExerciseHistorySession>> listExerciseHistory(int id) async => [];

  @override
  Future<List<WorkoutHistoryListItem>> listCompletedSessions() async => [];
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    _Repository repository, {
    int? value,
    double scale = 1,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppProviders.workoutHistoryRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: SessionFeelCard(sessionId: 's1', value: value),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('asks how it felt and saves the choice', (tester) async {
    final repository = _Repository();
    await pump(tester, repository);
    expect(find.textContaining(WorkoutHistoryStrings.feelQuestion), findsOne);
    expect(find.textContaining(WorkoutHistoryStrings.optional), findsOne);
    await tester.tap(find.byKey(const ValueKey('session_feel_hard')));
    await tester.pumpAndSettle();
    expect(repository.saved, [3]);
  });

  testWidgets('the selected option is marked and tapping it clears it', (
    tester,
  ) async {
    final repository = _Repository();
    await pump(tester, repository, value: 2);
    bool selected(String name) => tester
        .widget<Semantics>(
          find
              .descendant(
                of: find.byKey(ValueKey('session_feel_$name')),
                matching: find.byType(Semantics),
              )
              .first,
        )
        .properties
        .selected!;
    expect(selected('good'), isTrue);
    expect(selected('hard'), isFalse);
    await tester.tap(find.byKey(const ValueKey('session_feel_good')));
    await tester.pumpAndSettle();
    expect(repository.saved, [null]);
  });

  testWidgets('a failed save says so', (tester) async {
    await pump(tester, _Repository(fail: true));
    await tester.tap(find.byKey(const ValueKey('session_feel_easy')));
    await tester.pumpAndSettle();
    expect(find.text(AppErrorStrings.sessionFeelSaveFailed), findsOneWidget);
  });

  testWidgets('fits 320 wide at 2x text', (tester) async {
    await pump(tester, _Repository(), scale: 2, width: 320);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('session_feel_brutal')), findsOneWidget);
  });
}
