import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_force.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';

class ExerciseLoggingTypeResolver {
  const ExerciseLoggingTypeResolver._();

  static const _repsOnlyEquipment = {
    EquipmentTag.bodyweight,
    EquipmentTag.bands,
    EquipmentTag.pullUpBar,
    EquipmentTag.bosuBall,
    EquipmentTag.medicineBall,
    EquipmentTag.trx,
    EquipmentTag.vitruvian,
  };

  /// Library cardio machines and runs logged by distance (stable dataset
  /// IDs): rowers and ski erg, treadmills, bikes, elliptical, shuttle sprint.
  /// The dataset itself has no logging type for these, so it stays untouched.
  static const distanceExerciseIds = {
    1110, 1111, 1112, 1113, 1120, // rowing erg variations, ski erg
    1199, 1200, 1201, 1486, 2178, // treadmill jog/sprint/walk, curve
    1088, 1089, 1569, // assault bike, stationary bike
    1696, 1115, // elliptical, shuttle sprint
  };

  static ExerciseLoggingType resolve({
    required ExerciseModality modality,
    EquipmentTag? equipment,
    ExerciseForce? force,
    int? exerciseId,
  }) {
    if (modality == ExerciseModality.cardio &&
        distanceExerciseIds.contains(exerciseId)) {
      return ExerciseLoggingType.distance;
    }
    return switch (modality) {
      ExerciseModality.strength => _resolveStrength(equipment),
      ExerciseModality.flexibility => _resolveFlexibility(force),
      ExerciseModality.cardio => ExerciseLoggingType.duration,
      ExerciseModality.recovery => ExerciseLoggingType.duration,
    };
  }

  static ExerciseLoggingType _resolveStrength(EquipmentTag? equipment) {
    if (equipment != null && _repsOnlyEquipment.contains(equipment)) {
      return ExerciseLoggingType.repsOnly;
    }
    return ExerciseLoggingType.repsWeight;
  }

  static ExerciseLoggingType _resolveFlexibility(ExerciseForce? force) {
    if (force == ExerciseForce.hold) {
      return ExerciseLoggingType.duration;
    }
    return ExerciseLoggingType.repsOnly;
  }
}
