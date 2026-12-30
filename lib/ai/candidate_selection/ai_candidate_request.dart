import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// What the candidate list must respect and prefer.
class AiCandidateRequest {
  const AiCandidateRequest({
    required this.experience,
    required this.equipment,
    required this.goals,
    this.excludedIds = const {},
    this.injuries = const [],
    this.focusGroups = const {},
    this.favouriteIds = const {},
    this.recentIds = const {},
    this.requiredIds = const {},
    this.onlyIds,
    this.original,
    this.includesSupportWork = true,
  });

  final ExperienceLevel experience;
  final Set<EquipmentTag> equipment;
  final Set<GoalTag> goals;

  /// Substituted-out exercises. Always excluded.
  final Set<int> excludedIds;

  /// Injury notes. Read on the device to exclude exercises.
  final List<String> injuries;

  /// Muscle-group labels to favour.
  final Set<String> focusGroups;
  final Set<int> favouriteIds;
  final Set<int> recentIds;

  /// Kept in the list when they pass the hard filters (a plateaued lift).
  final Set<int> requiredIds;

  /// Exactly these exercises, such as a deload's source week. Skips ranking.
  final Set<int>? onlyIds;

  /// The exercise being swapped out.
  final AiCandidate? original;

  /// Whether cardio, mobility and recovery work may appear.
  final bool includesSupportWork;
}

/// Hard filters passed to the local exercise library.
class AiCandidateFilter {
  const AiCandidateFilter({
    required this.equipment,
    required this.experience,
    required this.modalities,
    required this.excludedIds,
  });

  final Set<EquipmentTag> equipment;
  final ExperienceLevel experience;
  final Set<ExerciseModality> modalities;
  final Set<int> excludedIds;
}

/// Reads eligible exercises from the local library.
abstract interface class AiCandidateSource {
  Future<List<AiCandidate>> query(AiCandidateFilter filter);

  Future<List<AiCandidate>> byIds(Set<int> ids);
}

/// A capped candidate list plus counts that are safe to store.
class AiCandidateSelection {
  const AiCandidateSelection({
    required this.candidates,
    required this.eligibleCount,
    required this.injuryExcludedCount,
    required this.isBelowMinimum,
  });

  static const empty = AiCandidateSelection(
    candidates: [],
    eligibleCount: 0,
    injuryExcludedCount: 0,
    isBelowMinimum: false,
  );

  final List<AiCandidate> candidates;
  final int eligibleCount;
  final int injuryExcludedCount;
  final bool isBelowMinimum;

  Set<int> get ids => {for (final item in candidates) item.id};

  Map<String, Object> get diagnostics => {
    'candidate_count': candidates.length,
    'eligible_count': eligibleCount,
    'injury_excluded_count': injuryExcludedCount,
    'below_minimum': isBelowMinimum,
  };
}
