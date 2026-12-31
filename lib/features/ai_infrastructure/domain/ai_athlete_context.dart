import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';

/// The user's profile and recent training, ready for prompt placeholders.
class AiAthleteContext {
  const AiAthleteContext({
    required this.experience,
    required this.goals,
    required this.equipment,
    required this.favouriteIds,
    required this.substitutedIds,
    required this.injuries,
    required this.recentExerciseIds,
    required this.values,
    required this.hasStrengthBasis,
    this.daysPerWeek,
  });

  final ExperienceLevel experience;
  final Set<GoalTag> goals;
  final Set<EquipmentTag> equipment;
  final Set<int> favouriteIds;
  final Set<int> substitutedIds;
  final List<String> injuries;
  final Set<int> recentExerciseIds;
  final Map<String, String?> values;

  /// A working weight, a known max or a bodyweight exists, so strength loads
  /// can be estimated.
  final bool hasStrengthBasis;
  final int? daysPerWeek;

  bool get isBeginner =>
      experience == ExperienceLevel.novice ||
      experience == ExperienceLevel.beginner;
}
