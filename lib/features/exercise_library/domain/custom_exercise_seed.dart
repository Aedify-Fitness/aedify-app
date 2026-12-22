import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

class CustomExerciseSeed {
  const CustomExerciseSeed({
    required this.name,
    required this.muscleGroups,
    required this.modality,
    this.loggingType,
    this.equipment,
    this.difficulty,
    this.steps = const <String>[],
    this.secondaryMuscleGroups = const <BodymapBucket>{},
    this.mechanic,
    this.isUnilateral = false,
    this.demoMedia,
  });

  final String name;
  final Set<BodymapBucket> muscleGroups;
  final ExerciseModality modality;
  final ExerciseLoggingType? loggingType;
  final EquipmentTag? equipment;
  final ExerciseDifficulty? difficulty;
  final List<String> steps;

  /// Regions trained secondarily; never overlaps [muscleGroups] (primary).
  final Set<BodymapBucket> secondaryMuscleGroups;
  final ExerciseMechanic? mechanic;
  final bool isUnilateral;
  final CustomExerciseDemoMedia? demoMedia;
}
