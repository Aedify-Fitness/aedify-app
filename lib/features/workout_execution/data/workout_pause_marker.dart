import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';

/// Remembers which in-progress workout was paused on purpose, so the launch
/// recovery prompt only appears after the app closed mid-workout. A simple,
/// non-critical preference: failures are logged and ignored.
class WorkoutPauseMarker {
  const WorkoutPauseMarker(this._preferences);

  static final _logger = AppLogger(name: 'WorkoutPauseMarker');
  final PreferencesService _preferences;

  Future<void> markPaused(String sessionId) => _guard(
    () =>
        _preferences.setString(PreferenceKey.pausedWorkoutSessionId, sessionId),
  );

  Future<void> clear() =>
      _guard(() => _preferences.remove(PreferenceKey.pausedWorkoutSessionId));

  /// Whether [sessionId] was the workout last paused on purpose.
  Future<bool> wasPaused(String sessionId) async {
    try {
      return await _preferences.getString(
            PreferenceKey.pausedWorkoutSessionId,
          ) ==
          sessionId;
    } catch (error) {
      _logger.error('wasPaused — failed', error: error);
      return false;
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      _logger.error('pause marker update failed', error: error);
    }
  }
}
