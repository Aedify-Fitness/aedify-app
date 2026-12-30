import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/data/exercise_browse_repository.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class ExerciseBrowseProviders {
  /// How far back the add-exercise picker's Recent chip looks.
  static const recentWindow = Duration(days: 30);

  static final repositoryProvider = Provider<ExerciseBrowseRepository>(
    (ref) => DriftExerciseBrowseRepository(
      ref.watch(AppProviders.appDatabaseProvider),
    ),
  );

  static final clockProvider = Provider<DateTime Function()>(
    (ref) => DateTime.now,
  );

  /// Equipment with at least one exercise, for the Filters sheet.
  static final availableEquipmentProvider =
      FutureProvider.autoDispose<Set<EquipmentTag>>(
        (ref) => ref.watch(repositoryProvider).availableEquipment(),
      );

  /// Exercises trained in the last 30 days, most recent first.
  static final recentExerciseIdsProvider =
      FutureProvider.autoDispose<List<int>>(
        (ref) => ref
            .watch(repositoryProvider)
            .recentExerciseIds(
              since: ref.watch(clockProvider)().subtract(recentWindow),
            ),
      );
}
