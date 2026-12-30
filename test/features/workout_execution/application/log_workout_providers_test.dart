import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/lift_log/application/workout_history_controller.dart';
import 'package:aedify/features/lift_log/application/workout_history_state.dart';
import 'package:aedify/features/lift_log/domain/workout_history_list_item.dart';
import 'package:aedify/features/programmes/application/programme_library_controller.dart';
import 'package:aedify/features/programmes/application/programme_library_state.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_controller.dart';
import 'package:aedify/features/programmes/application/saved_workout_library_state.dart';
import 'package:aedify/features/workout_execution/application/log_workout_providers.dart';
import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';
import 'package:aedify/shared/domain/session_source.dart';
import 'package:aedify/shared/domain/workout_session_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _History extends WorkoutHistoryController {
  _History(this.items);
  final List<WorkoutHistoryListItem> items;
  @override
  Future<WorkoutHistoryState> build() async =>
      WorkoutHistoryState(items: items, isLoading: false);
}

class _Saved extends SavedWorkoutLibraryController {
  _Saved({this.fail = false});
  final bool fail;
  @override
  Future<SavedWorkoutLibraryState> build() async {
    if (fail) throw StateError('saved');
    return const SavedWorkoutLibraryState(items: [], isLoading: false);
  }
}

class _Programmes extends ProgrammeLibraryController {
  @override
  Future<ProgrammeLibraryState> build() async =>
      const ProgrammeLibraryState(items: [], isLoading: false);
}

WorkoutHistoryListItem _item(String id, int day) => WorkoutHistoryListItem(
  sessionId: id,
  name: 'Session $id',
  source: SessionSource.standalone,
  completedAt: DateTime(2026, 12, day),
  durationSeconds: 1800,
  exerciseCount: 3,
);

ProviderContainer _container({
  WorkoutRunnerSessionViewData? active,
  bool savedFails = false,
  List<WorkoutHistoryListItem> history = const [],
}) {
  final container = ProviderContainer(
    overrides: [
      AppProviders.activeWorkoutSessionProvider.overrideWith(
        (ref) async => active,
      ),
      AppProviders.savedWorkoutLibraryControllerProvider.overrideWith(
        () => _Saved(fail: savedFails),
      ),
      AppProviders.workoutHistoryControllerProvider.overrideWith(
        () => _History(history),
      ),
      AppProviders.programmeLibraryControllerProvider.overrideWith(
        _Programmes.new,
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('lists the newest sessions first, up to the limit', () async {
    final container = _container(
      history: [_item('a', 1), _item('b', 4), _item('c', 3), _item('d', 2)],
    );
    final overview = await container.read(LogWorkoutProviders.overview.future);
    expect(overview.recent.map((item) => item.sessionId), ['b', 'c', 'd']);
    expect(overview.savedWorkoutCount, 0);
    expect(overview.activeSession, isNull);
    expect(overview.scheduled, isNull);
  });

  test('a failing source hides only its part', () async {
    final container = _container(
      savedFails: true,
      history: [_item('a', 1)],
      active: WorkoutRunnerSessionViewData(
        sessionId: 'live',
        name: 'Push',
        source: SessionSource.standalone,
        status: WorkoutSessionStatus.inProgress,
        startedAt: DateTime(2026, 12, 22),
        exercises: const [],
      ),
    );
    final overview = await container.read(LogWorkoutProviders.overview.future);
    expect(overview.savedWorkoutCount, isNull);
    expect(overview.activeSession?.sessionId, 'live');
    expect(overview.recent, hasLength(1));
  });
}
