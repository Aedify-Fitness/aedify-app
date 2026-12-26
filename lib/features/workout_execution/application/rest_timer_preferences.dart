import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/features/workout_execution/data/rest_timer_alerts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A rest-end device preference, on until turned off.
abstract class _RestEndSwitch extends AsyncNotifier<bool> {
  PreferenceKey get key;

  @override
  Future<bool> build() async =>
      await ref.read(AppProviders.preferencesServiceProvider).getBool(key) ??
      true;

  Future<void> set(bool value) async {
    state = AsyncData(value);
    await ref.read(AppProviders.preferencesServiceProvider).setBool(key, value);
  }
}

/// Whether the phone vibrates when rest runs out.
class VibrateOnRestEndController extends _RestEndSwitch {
  @override
  PreferenceKey get key => PreferenceKey.vibrateOnRestEnd;
}

/// Whether a chime (in the app) or the notification sound (in the
/// background) plays when rest runs out.
class SoundOnRestEndController extends _RestEndSwitch {
  @override
  PreferenceKey get key => PreferenceKey.soundOnRestEnd;
}

abstract final class RestTimerPreferences {
  static final vibrateProvider =
      AsyncNotifierProvider<VibrateOnRestEndController, bool>(
        VibrateOnRestEndController.new,
      );

  static final soundProvider =
      AsyncNotifierProvider<SoundOnRestEndController, bool>(
        SoundOnRestEndController.new,
      );

  /// The chime and the background notification for rest ends.
  static final alertsProvider = Provider<RestTimerAlerts>((ref) {
    final alerts = LocalRestTimerAlerts(
      preferences: ref.watch(AppProviders.preferencesServiceProvider),
    );
    ref.onDispose(alerts.dispose);
    return alerts;
  });
}
