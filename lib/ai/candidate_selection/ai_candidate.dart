import 'dart:convert';

/// The exercise fields an AI provider may see. Notes, video links, favourites
/// and avoid flags stay on the device.
class AiCandidate {
  const AiCandidate({
    required this.id,
    required this.name,
    required this.modality,
    this.difficulty,
    this.muscleGroups = const [],
    this.equipment,
    this.mechanic,
    this.force,
  });

  final int id;
  final String name;
  final String modality;
  final String? difficulty;
  final List<String> muscleGroups;
  final String? equipment;
  final String? mechanic;
  final String? force;

  static const bodyweight = 'bodyweight';
  static const strength = 'strength';
  static const compound = 'compound';

  bool get isStrength => modality == strength;
  bool get isCompound => mechanic == compound;

  /// Loaded strength work: the only kind percentage warm-ups apply to.
  bool get isLoaded =>
      isStrength && equipment != null && equipment != bodyweight;

  Map<String, Object?> toPromptJson() => {
    'id': id,
    'name': name,
    if (difficulty != null) 'difficulty': difficulty,
    'muscle_groups': muscleGroups,
    'modality': modality,
    if (equipment != null) 'equipment': equipment,
    if (mechanic != null) 'mechanic': mechanic,
    if (force != null) 'force': force,
  };

  /// One JSON object per line, grouped by main muscle group.
  static String formatList(List<AiCandidate> candidates) {
    final groups = <String, List<AiCandidate>>{};
    for (final candidate in candidates) {
      final group = candidate.muscleGroups.isEmpty
          ? candidate.modality
          : candidate.muscleGroups.first;
      groups.putIfAbsent(group, () => []).add(candidate);
    }
    return [
      for (final entry in groups.entries) ...[
        '# ${entry.key}',
        for (final item in entry.value) jsonEncode(item.toPromptJson()),
      ],
    ].join('\n');
  }
}
