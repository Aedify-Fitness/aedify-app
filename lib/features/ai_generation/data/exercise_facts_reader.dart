import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/core/db/daos/strength_anchor_dao.dart';
import 'package:aedify/features/ai_generation/domain/exercise_facts.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/shared/domain/strength_anchor_type.dart';

/// Reads the library and strength facts a draft needs, on the device only.
class ExerciseFactsReader {
  ExerciseFactsReader(AppDatabase database)
    : _exercises = ExerciseDao(database),
      _anchors = StrengthAnchorDao(database);

  static final _lowerBody = {
    for (final muscle in WorkoutSplit.legs.muscles) muscle.label,
  };

  final ExerciseDao _exercises;
  final StrengthAnchorDao _anchors;

  Future<Map<int, ExerciseFacts>> read(Set<int> ids) async {
    final groups = await _exercises.getMuscleGroupsByIds(ids.toList());
    final result = <int, ExerciseFacts>{};
    for (final id in ids) {
      final exercise = await _exercises.getExerciseById(id);
      if (exercise == null) continue;
      result[id] = ExerciseFacts(
        name: exercise.name,
        loggingType: exercise.loggingType,
        isLowerBody: groups[id]?.any(_lowerBody.contains) ?? false,
      );
    }
    return result;
  }

  /// The latest max per exercise; a tested max beats an estimated one.
  Future<LoadBasis> readBasis({required double? bodyweightKg}) async {
    final maxes = <int, double>{};
    final anchors = await _anchors.getAllAnchors()
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    for (final type in const [
      StrengthAnchorType.estimated1rm,
      StrengthAnchorType.known1rm,
    ]) {
      for (final anchor in anchors) {
        final kilograms = anchor.weightKg;
        if (anchor.anchorType == type.dbValue &&
            kilograms != null &&
            kilograms > 0) {
          maxes[anchor.exerciseId] = kilograms;
        }
      }
    }
    return LoadBasis(oneRepMaxKg: maxes, bodyweightKg: bodyweightKg);
  }
}
