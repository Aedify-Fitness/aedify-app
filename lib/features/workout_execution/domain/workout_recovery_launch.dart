/// Route extra for opening the runner on a recovered session and finishing
/// it straight away ("Finish and save it" in the recovery prompt).
class WorkoutRecoveryLaunch {
  const WorkoutRecoveryLaunch({
    required this.sessionId,
    required this.durationSeconds,
  });

  final String sessionId;

  /// Duration to save: up to the last logged set, not including the time
  /// the app was closed.
  final int durationSeconds;
}
