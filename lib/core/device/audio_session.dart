import 'package:aedify/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hands the phone's audio back to other apps after a short app sound.
///
/// On iOS, `audioplayers` 6.5 never deactivates its audio session after a
/// sound finishes (it checks whether anything is playing before it marks
/// the finished player as stopped), so music it lowered stays lowered. The
/// app deactivates the session itself, telling other apps to resume. Android
/// gives audio focus back on completion, so this does nothing there.
class AudioSession {
  AudioSession._();

  static const channel = MethodChannel('aedify/audio_session');

  static final _logger = AppLogger(name: 'AudioSession');

  /// Deactivates the app's audio session and lets other apps' audio resume.
  static Future<void> releaseToOthers() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      await channel.invokeMethod<void>('release');
    } catch (error, stackTrace) {
      _logger.warn(
        'audio_session_release_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
