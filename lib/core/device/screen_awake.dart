import 'package:aedify/core/logging/app_logger.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the phone's screen from dimming and locking on its own. The person
/// can still turn the screen off with the power button.
abstract interface class ScreenAwake {
  Future<void> enable();
  Future<void> disable();
}

/// [ScreenAwake] backed by wakelock_plus. Failures are logged and ignored: a
/// screen that sleeps must never break a workout.
class WakelockScreenAwake implements ScreenAwake {
  const WakelockScreenAwake();

  static final _logger = AppLogger(name: 'ScreenAwake');

  @override
  Future<void> enable() => _toggle(true);

  @override
  Future<void> disable() => _toggle(false);

  Future<void> _toggle(bool enable) async {
    try {
      await WakelockPlus.toggle(enable: enable);
    } catch (error, stackTrace) {
      _logger.warn(
        'screen_awake_toggle_failed',
        metadata: {'enable': enable},
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
