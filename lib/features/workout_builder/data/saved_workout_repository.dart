import 'package:aedify/features/workout_builder/domain/saved_workout_aggregate.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_draft.dart';

abstract class SavedWorkoutRepository {
  Future<SavedWorkoutAggregate?> getSavedWorkout(String id);

  Future<List<SavedWorkoutAggregate>> listSavedWorkouts({String? status});

  Future<String> saveSavedWorkout(SavedWorkoutDraft draft);

  Future<void> archiveSavedWorkout(String id);

  Future<void> deleteSavedWorkout(String id);

  /// Stars or un-stars a saved workout. Favourites are local-only.
  Future<void> setSavedWorkoutFavorite(String id, {required bool isFavorite});

  /// Moves an archived saved workout back to the active list.
  Future<void> restoreSavedWorkout(String id);
}
