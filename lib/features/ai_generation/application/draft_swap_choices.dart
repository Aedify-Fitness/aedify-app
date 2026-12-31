import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/ai/candidate_selection/injury_exclusion_policy.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/exercise_library/application/similar_exercises_provider.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Swap suggestions for a draft: similar exercises that also pass the filters
/// used for generating it (equipment, experience, injuries, avoided).
abstract final class DraftSwapChoices {
  static final provider = FutureProvider.autoDispose
      .family<
        List<ExerciseListItem>,
        ({int exerciseId, Set<EquipmentTag> equipment})
      >((ref, slot) async {
        final athlete = await ref
            .read(AppProviders.aiAthleteContextReaderProvider)
            .read();
        if (athlete == null) return const [];
        final eligible = await ref
            .read(AppProviders.aiCandidateSourceProvider)
            .query(
              AiCandidateFilter(
                equipment: {...slot.equipment, EquipmentTag.bodyweight},
                experience: athlete.experience,
                modalities: ExerciseModality.values.toSet(),
                excludedIds: athlete.substitutedIds,
              ),
            );
        const injuries = InjuryExclusionPolicy();
        final allowed = {
          for (final item in eligible)
            if (!injuries.excludes(item, athlete.injuries)) item.id,
        };
        return SimilarExercises.find(
          ref.read(AppProviders.exerciseRepositoryProvider),
          slot.exerciseId,
          allows: (item) => allowed.contains(item.id),
        );
      });
}
