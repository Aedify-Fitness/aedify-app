import 'package:aedify/features/workout_execution/domain/workout_runner_session_view_data.dart';

/// What the "Recover your workout?" prompt reports about an interrupted
/// session: logged sets and how far in it got.
class WorkoutRecoverySummary {
  const WorkoutRecoverySummary({
    required this.loggedSets,
    required this.elapsedSeconds,
  });

  /// Uses the stored duration when the session was paused; otherwise the
  /// time from the start to the last logged set, so time the app spent
  /// closed is not counted.
  factory WorkoutRecoverySummary.of(WorkoutRunnerSessionViewData session) {
    final logged = [
      for (final exercise in session.exercises)
        for (final set in exercise.sets)
          if (set.completed && !set.skipped) set,
    ];
    final stored = session.durationSeconds;
    final int elapsed;
    if (stored != null) {
      elapsed = stored;
    } else if (logged.isEmpty) {
      elapsed = 0;
    } else {
      final last = logged
          .map((set) => set.performedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      elapsed = last.difference(session.startedAt).inSeconds;
    }
    return WorkoutRecoverySummary(
      loggedSets: logged.length,
      elapsedSeconds: elapsed < 0 ? 0 : elapsed,
    );
  }

  final int loggedSets;
  final int elapsedSeconds;

  int get minutes => elapsedSeconds ~/ Duration.secondsPerMinute;

  /// Finishing needs at least one logged set.
  bool get canFinish => loggedSets > 0;
}
