import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_logging_type_resolver.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the chosen library cardio machines log by distance', () {
    for (final id in ExerciseLoggingTypeResolver.distanceExerciseIds) {
      expect(
        ExerciseLoggingTypeResolver.resolve(
          modality: ExerciseModality.cardio,
          exerciseId: id,
        ),
        ExerciseLoggingType.distance,
        reason: 'exercise $id',
      );
    }
    expect(ExerciseLoggingTypeResolver.distanceExerciseIds, hasLength(15));
  });

  test('other cardio stays timed; other modalities ignore the list', () {
    // Jumping jacks.
    expect(
      ExerciseLoggingTypeResolver.resolve(
        modality: ExerciseModality.cardio,
        exerciseId: 1102,
      ),
      ExerciseLoggingType.duration,
    );
    expect(
      ExerciseLoggingTypeResolver.resolve(modality: ExerciseModality.cardio),
      ExerciseLoggingType.duration,
    );
    expect(
      ExerciseLoggingTypeResolver.resolve(
        modality: ExerciseModality.strength,
        equipment: EquipmentTag.barbell,
        exerciseId: 1112,
      ),
      ExerciseLoggingType.repsWeight,
    );
  });

  test('distance round-trips through its stored value', () {
    expect(ExerciseLoggingType.distance.dbValue, 'distance');
    expect(
      ExerciseLoggingType.fromDb('distance'),
      ExerciseLoggingType.distance,
    );
  });
}
