import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the phone vibrates when rest runs out. A device preference,
/// on until turned off.
class VibrateOnRestEndController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      await ref
          .read(AppProviders.preferencesServiceProvider)
          .getBool(PreferenceKey.vibrateOnRestEnd) ??
      true;

  Future<void> set(bool value) async {
    state = AsyncData(value);
    await ref
        .read(AppProviders.preferencesServiceProvider)
        .setBool(PreferenceKey.vibrateOnRestEnd, value);
  }
}

abstract final class RestTimerPreferences {
  static final vibrateProvider =
      AsyncNotifierProvider<VibrateOnRestEndController, bool>(
        VibrateOnRestEndController.new,
      );
}
