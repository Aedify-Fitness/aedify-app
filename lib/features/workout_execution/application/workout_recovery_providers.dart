import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/workout_execution/data/workout_pause_marker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Launch-time workout recovery ("Recover your workout?").
abstract final class WorkoutRecoveryProviders {
  static final pauseMarkerProvider = Provider<WorkoutPauseMarker>(
    (ref) =>
        WorkoutPauseMarker(ref.read(AppProviders.preferencesServiceProvider)),
  );

  /// Whether this app launch already checked for an interrupted workout.
  static final promptCheckedProvider =
      NotifierProvider<RecoveryPromptChecked, bool>(RecoveryPromptChecked.new);
}

/// Set once per launch; never reset while the app runs.
class RecoveryPromptChecked extends Notifier<bool> {
  @override
  bool build() => false;

  void markChecked() => state = true;
}
