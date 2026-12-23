import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/exercise_browse_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Live results for the "Browse by muscle" page, keyed by [mask] so the
/// same choice of muscles reuses one answer.
abstract final class BodymapResultsProviders {
  /// One bit per muscle, in enum order.
  static int mask(Set<BodymapBucket> muscles) =>
      muscles.fold(0, (bits, bucket) => bits | (1 << bucket.index));

  static Set<BodymapBucket> unmask(int bits) => {
    for (final bucket in BodymapBucket.values)
      if (bits & (1 << bucket.index) != 0) bucket,
  };

  /// How many exercises the Library would show with these muscles, keeping
  /// its search and Filters-sheet choices; muscles replace its quick chip.
  static final countProvider = FutureProvider.autoDispose.family<int, int>((
    ref,
    bits,
  ) async {
    final filters = ref
        .read(AppProviders.exerciseSearchControllerProvider)
        .filters
        .copyWith(
          muscles: unmask(bits),
          clearMuscleGroup: bits != 0,
          clearModality: bits != 0,
        );
    final items = await ref
        .read(AppProviders.exerciseRepositoryProvider)
        .searchExercises(filters);
    return items.length;
  });

  /// Other muscles that at least 1 in 10 of the matching exercises work.
  static final alsoWorkedProvider = FutureProvider.autoDispose
      .family<Set<BodymapBucket>, int>((ref, bits) async {
        final overlap = await ref
            .read(ExerciseBrowseProviders.repositoryProvider)
            .muscleOverlap(unmask(bits));
        return overlap.common();
      });
}
