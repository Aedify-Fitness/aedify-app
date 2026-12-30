import 'dart:convert';
import 'dart:io';

import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_force.dart';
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

  group('strength holds', () {
    ExerciseLoggingType hold(EquipmentTag? equipment, {int? id}) =>
        ExerciseLoggingTypeResolver.resolve(
          modality: ExerciseModality.strength,
          equipment: equipment,
          force: ExerciseForce.hold,
          exerciseId: id,
        );

    test(
      'dead hang logs time; plate-loaded dead hang logs weight and time',
      () {
        expect(
          hold(EquipmentTag.bodyweight, id: 1643),
          ExerciseLoggingType.duration,
        );
        expect(
          hold(EquipmentTag.plate, id: 1639),
          ExerciseLoggingType.durationWeight,
        );
      },
    );

    test('unloaded equipment is timed; loaded equipment adds weight', () {
      for (final tag in [
        EquipmentTag.bodyweight,
        EquipmentTag.bands,
        EquipmentTag.pullUpBar,
        EquipmentTag.bosuBall,
        EquipmentTag.medicineBall,
        EquipmentTag.trx,
        null,
      ]) {
        expect(hold(tag), ExerciseLoggingType.duration, reason: '$tag');
      }
      for (final tag in [
        EquipmentTag.plate,
        EquipmentTag.dumbbell,
        EquipmentTag.kettlebell,
        EquipmentTag.barbell,
      ]) {
        expect(hold(tag), ExerciseLoggingType.durationWeight, reason: '$tag');
      }
    });

    test('hold-tagged rep movements keep the equipment rule', () {
      expect(
        hold(EquipmentTag.bodyweight, id: 1333),
        ExerciseLoggingType.repsOnly,
      );
      expect(
        hold(EquipmentTag.kettlebell, id: 1158),
        ExerciseLoggingType.repsWeight,
      );
    });

    test('other strength forces still log reps', () {
      expect(
        ExerciseLoggingTypeResolver.resolve(
          modality: ExerciseModality.strength,
          equipment: EquipmentTag.pullUpBar,
          force: ExerciseForce.pull,
        ),
        ExerciseLoggingType.repsOnly,
      );
    });

    test('every catalogue strength hold resolves as decided', () {
      final raw = jsonDecode(
        File(
          'test/fixtures/exercise_library/catalogue/exercises.json',
        ).readAsStringSync(),
      );
      final items =
          (raw is List ? raw : (raw as Map).values.whereType<List>().first)
              .cast<Map<String, dynamic>>();
      final holds = items.where(
        (e) =>
            e['modality'] == 'strength' &&
            '${e['force']}'.toLowerCase() == 'hold',
      );
      expect(holds, hasLength(51));
      var reps = 0;
      for (final e in holds) {
        final id = e['id'] as int;
        final type = ExerciseLoggingTypeResolver.resolveStored(
          exerciseId: id,
          modality: 'strength',
          equipment: e['equipment'] as String?,
          force: e['force'] as String?,
        );
        if (ExerciseLoggingTypeResolver.holdTaggedRepExerciseIds.contains(id)) {
          reps++;
          expect(
            type,
            isIn([
              ExerciseLoggingType.repsOnly,
              ExerciseLoggingType.repsWeight,
            ]),
            reason: '${e['name']}',
          );
        } else {
          expect(
            type,
            isIn([
              ExerciseLoggingType.duration,
              ExerciseLoggingType.durationWeight,
            ]),
            reason: '${e['name']}',
          );
        }
      }
      expect(reps, ExerciseLoggingTypeResolver.holdTaggedRepExerciseIds.length);
    });

    test('a custom exercise keeps its own type', () {
      expect(
        ExerciseLoggingTypeResolver.resolveStored(
          exerciseId: 900001,
          modality: 'strength',
          loggingType: 'repsWeight',
          equipment: 'plate',
          force: 'hold',
        ),
        ExerciseLoggingType.repsWeight,
      );
    });

    test('weight and time round-trips through its stored value', () {
      expect(
        ExerciseLoggingType.fromDb(ExerciseLoggingType.durationWeight.dbValue),
        ExerciseLoggingType.durationWeight,
      );
    });
  });
}
