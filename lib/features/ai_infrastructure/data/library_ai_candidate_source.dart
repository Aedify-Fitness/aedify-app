import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/features/exercise_library/data/candidate_exercise_query_service.dart';
import 'package:aedify/features/exercise_library/domain/candidate_exercise_dto.dart';
import 'package:aedify/features/exercise_library/domain/candidate_exercise_query.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/experience_level.dart';

/// Feeds AI candidates from the local exercise library.
class LibraryAiCandidateSource implements AiCandidateSource {
  const LibraryAiCandidateSource(this._library);

  /// Larger than the library; the AI ranking policy applies the real cap.
  static const _everything = 100000;

  final CandidateExerciseQueryService _library;

  @override
  Future<List<AiCandidate>> query(AiCandidateFilter filter) async => [
    for (final item in await _library.queryCandidates(
      CandidateExerciseQuery(
        allowedEquipment: filter.equipment,
        allowedDifficulties: switch (filter.experience) {
          ExperienceLevel.novice || ExperienceLevel.beginner => const {
            ExerciseDifficulty.novice,
            ExerciseDifficulty.beginner,
          },
          ExperienceLevel.intermediate => const {
            ExerciseDifficulty.beginner,
            ExerciseDifficulty.intermediate,
          },
          ExperienceLevel.advanced => ExerciseDifficulty.values.toSet(),
        },
        allowedModalities: filter.modalities,
        excludedExerciseIds: filter.excludedIds,
        excludedMuscleGroups: const {},
        goalTags: const {},
        limit: _everything,
      ),
    ))
      _toCandidate(item),
  ];

  @override
  Future<List<AiCandidate>> byIds(Set<int> ids) async => [
    for (final item in await _library.queryCandidates(
      const CandidateExerciseQuery(
        allowedEquipment: {},
        allowedDifficulties: {},
        allowedModalities: {},
        excludedExerciseIds: {},
        excludedMuscleGroups: {},
        goalTags: {},
        limit: _everything,
      ),
    ))
      if (ids.contains(item.id)) _toCandidate(item),
  ];

  AiCandidate _toCandidate(CandidateExerciseDto item) => AiCandidate(
    id: item.id,
    name: item.name,
    modality: item.modality.dbValue,
    difficulty: item.difficulty?.dbValue,
    muscleGroups: [for (final group in item.muscleGroups) group.label],
    equipment: item.equipment?.dbValue,
    mechanic: item.mechanic?.dbValue,
    force: item.force?.dbValue,
  );
}
