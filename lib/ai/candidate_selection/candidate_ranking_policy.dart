import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/candidate_selection/ai_candidate_request.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// Ranks eligible exercises, then fills the list by share so a narrow focus
/// still leaves room for supporting muscles and warm-up work.
///
/// Pure and deterministic: equal scores fall back to the exercise ID.
class CandidateRankingPolicy {
  const CandidateRankingPolicy();

  static const _focusShare = 0.65;
  static const _adjacentShare = 0.25;
  static const _supportShare = 0.12;

  static const _adjacent = <String, Set<String>>{
    'Chest': {'Shoulders', 'Triceps'},
    'Shoulders': {'Chest', 'Triceps', 'Back'},
    'Triceps': {'Chest', 'Shoulders'},
    'Back': {'Biceps', 'Shoulders', 'Forearms'},
    'Biceps': {'Back', 'Forearms'},
    'Forearms': {'Biceps', 'Back'},
    'Quads': {'Glutes', 'Hamstrings', 'Calves', 'Adductors'},
    'Hamstrings': {'Glutes', 'Quads', 'Back'},
    'Glutes': {'Hamstrings', 'Quads', 'Adductors'},
    'Calves': {'Quads', 'Hamstrings', 'Feet'},
    'Adductors': {'Glutes', 'Quads'},
    'Core': {'Back', 'Glutes'},
    'Neck': {'Shoulders', 'Back'},
    'Feet': {'Calves'},
  };

  List<AiCandidate> rank(
    List<AiCandidate> eligible,
    AiCandidateRequest request, {
    required int limit,
  }) {
    final focus = {...request.focusGroups, ...?request.original?.muscleGroups};
    final adjacent = {
      for (final group in focus) ...?_adjacent[group],
    }.difference(focus);

    final sorted = [...eligible]
      ..sort((a, b) {
        final byScore = _score(b, request).compareTo(_score(a, request));
        return byScore != 0 ? byScore : a.id.compareTo(b.id);
      });
    final required = [
      for (final item in sorted)
        if (request.requiredIds.contains(item.id)) item,
    ];
    final rest = [
      for (final item in sorted)
        if (!request.requiredIds.contains(item.id)) item,
    ];
    bool touches(AiCandidate item, Set<String> groups) =>
        item.muscleGroups.any(groups.contains);
    final support = rest.where((item) => !item.isStrength).toList();
    final strength = rest.where((item) => item.isStrength);
    final focused = _interleave(strength.where((item) => touches(item, focus)));
    final nearby = _interleave(
      strength.where(
        (item) => !touches(item, focus) && touches(item, adjacent),
      ),
    );
    final others = _interleave(
      strength.where(
        (item) => !touches(item, focus) && !touches(item, adjacent),
      ),
    );

    final picked = <AiCandidate>[...required.take(limit)];
    void take(List<AiCandidate> from, int count) {
      for (final item in from.take(count).toList()) {
        if (picked.length >= limit) return;
        picked.add(item);
        from.remove(item);
      }
    }

    take(support, (limit * _supportShare).floor());
    if (focus.isNotEmpty) {
      take(focused, (limit * _focusShare).floor());
      take(nearby, (limit * _adjacentShare).floor());
    }
    // A swap must keep the pattern, so fill it with close matches first.
    for (final bucket
        in request.original == null
            ? [others, focused, nearby, support]
            : [focused, nearby, others, support]) {
      take(bucket, limit);
    }
    return picked;
  }

  int _score(AiCandidate item, AiCandidateRequest request) {
    var score = 0;
    if (request.goals.contains(GoalTag.increaseStrength) && item.isCompound) {
      score += item.isLoaded ? 14 : 8;
    }
    if (request.goals.contains(GoalTag.buildMuscle) && item.isStrength) {
      score += item.isCompound ? 7 : 5;
    }
    final conditioning =
        request.goals.contains(GoalTag.loseWeight) ||
        request.goals.contains(GoalTag.improveEndurance);
    if (conditioning) {
      if (item.modality == 'cardio') score += 8;
      if (item.isStrength && item.isCompound) score += 6;
    }
    if (request.goals.contains(GoalTag.generalFitness) && item.isCompound) {
      score += 6;
    }
    if (request.goals.contains(GoalTag.flexibility) &&
        item.modality == 'flexibility') {
      score += 10;
    }
    if (request.favouriteIds.contains(item.id)) score += 10;
    if (request.recentIds.contains(item.id)) score += 6;
    final original = request.original;
    if (original != null) {
      if (item.mechanic == original.mechanic) score += 12;
      if (item.force == original.force) score += 12;
      if (item.equipment == original.equipment) score += 3;
    }
    return score;
  }

  /// Takes one exercise per muscle group in turn, best first.
  List<AiCandidate> _interleave(Iterable<AiCandidate> sorted) {
    final groups = <String, List<AiCandidate>>{};
    for (final item in sorted) {
      final group = item.muscleGroups.isEmpty ? '' : item.muscleGroups.first;
      groups.putIfAbsent(group, () => []).add(item);
    }
    final queues = groups.values.toList();
    final output = <AiCandidate>[];
    for (var turn = 0; queues.any((queue) => queue.length > turn); turn++) {
      for (final queue in queues) {
        if (queue.length > turn) output.add(queue[turn]);
      }
    }
    return output;
  }
}
