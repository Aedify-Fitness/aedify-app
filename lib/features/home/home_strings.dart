/// Copy for live Home summaries; detailed evidence remains in Stats.
abstract final class HomeStrings {
  static const plateauChecks = 'Plateau checks';
  static const noPlateauAlerts =
      'No active plateau alerts. View your training in Stats.';
  static const noVolumeThisWeek = 'No weighted working sets this week.';
  static const viewStats = 'View Stats';
  static String plateauCount(int count) =>
      '$count ${count == 1 ? 'exercise needs' : 'exercises need'} a training review.';
}
