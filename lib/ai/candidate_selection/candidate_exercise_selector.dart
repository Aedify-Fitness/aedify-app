import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/ai/candidate_selection/candidate_ranking_policy.dart';
import 'package:aedify/ai/candidate_selection/injury_exclusion_policy.dart';
import 'package:aedify/ai/operations/ai_operation_spec.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

/// Builds the only exercise list an AI answer may choose from.
class CandidateExerciseSelector {
  const CandidateExerciseSelector({
    required AiCandidateSource source,
    CandidateRankingPolicy ranking = const CandidateRankingPolicy(),
    InjuryExclusionPolicy injuries = const InjuryExclusionPolicy(),
  }) : _source = source,
       _ranking = ranking,
       _injuries = injuries;

  final AiCandidateSource _source;
  final CandidateRankingPolicy _ranking;
  final InjuryExclusionPolicy _injuries;

  Future<AiCandidateSelection> select(
    AiCandidateRequest request, {
    AiCandidateLimits? limits,
  }) async {
    final only = request.onlyIds;
    if (only != null) {
      // Exercises already in the user's plan, or picked by the user.
      final items = await _source.byIds(only)
        ..sort((a, b) => a.id.compareTo(b.id));
      return AiCandidateSelection(
        candidates: items,
        eligibleCount: items.length,
        injuryExcludedCount: 0,
        isBelowMinimum: items.length < only.length,
      );
    }
    final cap = limits;
    if (cap == null) return AiCandidateSelection.empty;

    final eligible = await _source.query(
      AiCandidateFilter(
        // No equipment means bodyweight only, not "anything".
        equipment: {...request.equipment, EquipmentTag.bodyweight},
        experience: request.experience,
        modalities: request.includesSupportWork
            ? ExerciseModality.values.toSet()
            : {ExerciseModality.strength},
        excludedIds: {
          ...request.excludedIds,
          if (request.original != null) request.original!.id,
        },
      ),
    );
    final safe = <AiCandidate>[
      for (final item in eligible)
        if (!_injuries.excludes(item, request.injuries)) item,
    ];
    final ranked = _ranking.rank(safe, request, limit: cap.maximum);
    return AiCandidateSelection(
      candidates: ranked,
      eligibleCount: safe.length,
      injuryExcludedCount: eligible.length - safe.length,
      isBelowMinimum: ranked.length < cap.minimum,
    );
  }
}
