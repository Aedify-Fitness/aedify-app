import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

class CustomExerciseDraft {
  const CustomExerciseDraft({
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

  CustomExerciseDraft copyWith({
    String? name,
    Set<BodymapBucket>? muscleGroups,
    ExerciseModality? modality,
    ExerciseLoggingType? loggingType,
    EquipmentTag? equipment,
    ExerciseDifficulty? difficulty,
    List<String>? steps,
    Set<BodymapBucket>? secondaryMuscleGroups,
    ExerciseMechanic? mechanic,
    bool? isUnilateral,
    CustomExerciseDemoMedia? demoMedia,
    bool clearDemoMedia = false,
  }) {
    return CustomExerciseDraft(
      name: name ?? this.name,
      muscleGroups: muscleGroups ?? this.muscleGroups,
      modality: modality ?? this.modality,
      loggingType: loggingType ?? this.loggingType,
      equipment: equipment ?? this.equipment,
      difficulty: difficulty ?? this.difficulty,
      steps: steps ?? this.steps,
      secondaryMuscleGroups:
          secondaryMuscleGroups ?? this.secondaryMuscleGroups,
      mechanic: mechanic ?? this.mechanic,
      isUnilateral: isUnilateral ?? this.isUnilateral,
      demoMedia: clearDemoMedia ? null : (demoMedia ?? this.demoMedia),
    );
  }

  /// Seed for persistence. [demoMediaPath] is the managed path the save use
  /// case copied a pending [demoMedia] to; saved media keeps its own path.
  /// Pending media without a resolved path is left out of the seed.
  CustomExerciseSeed toSeed({String? demoMediaPath}) {
    final media = demoMedia;
    final path = demoMediaPath ?? media?.savedPath;
    return CustomExerciseSeed(
      name: name,
      muscleGroups: muscleGroups,
      modality: modality,
      loggingType: loggingType,
      equipment: equipment,
      difficulty: difficulty,
      steps: steps,
      secondaryMuscleGroups: secondaryMuscleGroups.difference(muscleGroups),
      mechanic: mechanic,
      isUnilateral: isUnilateral,
      demoMedia: media == null || path == null
          ? null
          : CustomExerciseDemoMedia.saved(type: media.type, savedPath: path),
    );
  }
}
