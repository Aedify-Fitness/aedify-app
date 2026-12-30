/// Fixed copy for the rest-end notification. It never names the workout,
/// exercise or numbers, so nothing personal shows on the lock screen.
abstract final class RestAlertStrings {
  static const title = 'Rest is over';
  static const body = 'Time for your next set.';
  static const channelDescription = 'Tells you when rest is over.';

  /// Android shows the channel name in the app's notification settings.
  static String channelName({required bool sound, required bool vibrate}) =>
      switch ((sound, vibrate)) {
        (true, true) => 'Rest timer',
        (true, false) => 'Rest timer, no vibration',
        (false, true) => 'Rest timer, no sound',
        (false, false) => 'Rest timer, silent',
      };
}
