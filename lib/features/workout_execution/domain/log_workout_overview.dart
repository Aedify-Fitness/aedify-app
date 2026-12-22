/// What the Log a workout page offers: a workout to resume or today's
/// programme workout, the saved-workout count and recent sessions to repeat.
class LogWorkoutOverview {
  const LogWorkoutOverview({
    this.activeSession,
    this.scheduled,
    this.savedWorkoutCount,
    this.recent = const [],
  });

  /// The session in progress, if any.
  final LogWorkoutActiveSession? activeSession;

  /// Today's workout in the active programme, if any.
  final LogWorkoutScheduled? scheduled;

  /// Null when saved workouts could not be loaded.
  final int? savedWorkoutCount;

  /// Newest completed sessions first.
  final List<LogWorkoutRecent> recent;
}

class LogWorkoutActiveSession {
  const LogWorkoutActiveSession({required this.sessionId, required this.name});

  final String sessionId;
  final String name;
}

class LogWorkoutScheduled {
  const LogWorkoutScheduled({
    required this.programId,
    required this.workoutId,
    required this.name,
  });

  final String programId;
  final String workoutId;
  final String name;
}

class LogWorkoutRecent {
  const LogWorkoutRecent({
    required this.sessionId,
    required this.name,
    required this.completedAt,
    this.durationSeconds,
  });

  final String sessionId;
  final String name;
  final DateTime completedAt;
  final int? durationSeconds;
}
