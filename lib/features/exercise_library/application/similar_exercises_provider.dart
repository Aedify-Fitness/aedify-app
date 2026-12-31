import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Local substitutes for an exercise: same main muscle group, not avoided.
abstract final class SimilarExercises {
  /// The most exercises a substitution list shows.
  static const int limit = 12;

  static final provider = FutureProvider.autoDispose
      .family<List<ExerciseListItem>, int>(
        (ref, exerciseId) =>
            find(ref.read(AppProviders.exerciseRepositoryProvider), exerciseId),
      );

  /// [allows] drops exercises before the list is cut to [limit].
  static Future<List<ExerciseListItem>> find(
    ExerciseRepository repository,
    int exerciseId, {
    bool Function(ExerciseListItem item)? allows,
  }) async {
    final detail = await repository.getExerciseDetail(exerciseId);
    final bucket = detail?.mainMuscleGroup;
    if (detail == null || bucket == null) return const [];
    final matches = await repository.searchExercises(
      ExerciseFilterState(muscleGroup: bucket, excludeSubstituted: true),
    );
    return rank(
      matches.where(
        (item) => item.id != exerciseId && (allows?.call(item) ?? true),
      ),
      equipmentMatch: (item) =>
          detail.equipment != null && item.equipment == detail.equipment,
      modalityMatch: (item) => item.modality == detail.modality,
    );
  }

  /// Same equipment first, then same modality, then by name; capped at [limit].
  static List<ExerciseListItem> rank(
    Iterable<ExerciseListItem> items, {
    required bool Function(ExerciseListItem) equipmentMatch,
    required bool Function(ExerciseListItem) modalityMatch,
  }) {
    int score(ExerciseListItem item) =>
        (equipmentMatch(item) ? 2 : 0) + (modalityMatch(item) ? 1 : 0);
    final sorted = items.toList()
      ..sort((a, b) {
        final byScore = score(b).compareTo(score(a));
        return byScore != 0 ? byScore : a.name.compareTo(b.name);
      });
    return sorted.take(limit).toList();
  }
}
