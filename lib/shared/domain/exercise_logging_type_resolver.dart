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

  /// Library exercises the dataset tags as a strength Hold that are really
  /// done for reps (stable dataset IDs), so they keep the equipment rule.
  static const holdTaggedRepExerciseIds = {
    573, // Plank IYTW
    1158, // Kettlebell Farmers March
    1333, // Plank Saw
    1522, // Alternating Heel Touch
    1572, // Bodyweight Thoracic Spine Rotation
    1592, // Bodyweight Plank Jack
    1593, // Bodyweight Plank Arm Lift
    1774, // Stability Ball Stir The Pot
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
      ExerciseModality.strength =>
        force == ExerciseForce.hold &&
                !holdTaggedRepExerciseIds.contains(exerciseId)
            ? _resolveHold(equipment)
            : _resolveStrength(equipment),
      ExerciseModality.flexibility => _resolveFlexibility(force),
      ExerciseModality.cardio => ExerciseLoggingType.duration,
      ExerciseModality.recovery => ExerciseLoggingType.duration,
    };
  }

  /// The type for a stored exercise row: a custom exercise's own type, else
  /// the library rule from its modality, equipment and force.
  static ExerciseLoggingType resolveStored({
    required int exerciseId,
    required String modality,
    String? loggingType,
    String? equipment,
    String? force,
  }) {
    if (loggingType != null && loggingType.isNotEmpty) {
      return ExerciseLoggingType.fromDb(loggingType);
    }
    return resolve(
      modality: ExerciseModality.fromDb(modality),
      equipment: equipment == null || equipment.isEmpty
          ? null
          : EquipmentTag.fromDb(equipment),
      force: force == null || force.isEmpty
          ? null
          : ExerciseForce.fromDb(force.toLowerCase()),
      exerciseId: exerciseId,
    );
  }

  static ExerciseLoggingType _resolveStrength(EquipmentTag? equipment) {
    if (equipment != null && _repsOnlyEquipment.contains(equipment)) {
      return ExerciseLoggingType.repsOnly;
    }
    return ExerciseLoggingType.repsWeight;
  }

  /// Strength holds and carries are timed. Unloaded ones (bodyweight, bands,
  /// TRX, …) log time; loaded ones (plates, dumbbells, kettlebells, barbell)
  /// log weight and time.
  static ExerciseLoggingType _resolveHold(EquipmentTag? equipment) {
    if (equipment == null || _repsOnlyEquipment.contains(equipment)) {
      return ExerciseLoggingType.duration;
    }
    return ExerciseLoggingType.durationWeight;
  }

  static ExerciseLoggingType _resolveFlexibility(ExerciseForce? force) {
    if (force == ExerciseForce.hold) {
      return ExerciseLoggingType.duration;
    }
    return ExerciseLoggingType.repsOnly;
  }
}
