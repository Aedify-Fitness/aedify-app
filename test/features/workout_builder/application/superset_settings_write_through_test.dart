import 'package:aedify/features/workout_builder/application/workout_builder_superset_service.dart';
import 'package:aedify/features/workout_builder/domain/exercise_reference.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/domain/superset_settings.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_exercise_draft.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fixtures {
  static WorkoutBuilderExerciseDraft exercise(
    String id, {
    String? group,
    int? order,
    int working = 2,
    bool warmup = false,
    int? rest,
  }) => WorkoutBuilderExerciseDraft(
    id: id,
    exercise: ExerciseReference(exerciseId: 1, name: id, modality: 'strength'),
    sortOrder: 0,
    supersetGroupId: group,
    supersetOrder: order,
    sets: [
      if (warmup)
        SetPrescriptionDraft(
          id: '$id-w',
          setIndex: 0,
          setType: SetType.warmup,
          restSeconds: rest,
        ),
      for (var i = 0; i < working; i++)
        SetPrescriptionDraft(
          id: '$id-$i',
          setIndex: i + (warmup ? 1 : 0),
          setType: SetType.working,
          prescribedRepsMin: 10,
          prescribedRepsMax: 12,
          restSeconds: rest,
        ),
    ],
  );
}

void main() {
  const service = WorkoutBuilderSupersetService();
  var counter = 0;
  String newId() => 'new-${counter++}';

  group('applySettings', () {
    test('sets every member to the round count, copying the last set', () {
      final result = service.applySettings(
        exercises: [
          _Fixtures.exercise('a', group: 'g', order: 0, working: 2),
          _Fixtures.exercise('b', group: 'g', order: 1, working: 5),
          _Fixtures.exercise('c', working: 1),
        ],
        groupId: 'g',
        settings: const SupersetSettings(
          rounds: 3,
          restBetweenSeconds: 0,
          restAfterRoundSeconds: 90,
        ),
        newId: newId,
      );
      final a = result[0];
      final b = result[1];
      expect(a.sets, hasLength(3));
      expect(a.sets.last.prescribedRepsMax, 12);
      expect(a.sets.map((s) => s.setIndex), [0, 1, 2]);
      expect(b.sets, hasLength(3));
      expect(a.sets.every((s) => s.restSeconds == 0), isTrue);
      expect(b.sets.every((s) => s.restSeconds == 90), isTrue);
      expect(result[2], same(result[2]));
      expect(result[2].sets, hasLength(1));
    });

    test('keeps warm-up sets in front and does not count them', () {
      final result = service.applySettings(
        exercises: [
          _Fixtures.exercise('a', group: 'g', order: 0, warmup: true),
          _Fixtures.exercise('b', group: 'g', order: 1),
        ],
        groupId: 'g',
        settings: const SupersetSettings(
          rounds: 4,
          restBetweenSeconds: 15,
          restAfterRoundSeconds: 120,
        ),
        newId: newId,
      );
      final a = result.first;
      expect(a.sets.first.setType, SetType.warmup);
      expect(a.sets.where((s) => s.setType == SetType.working), hasLength(4));
      expect(a.sets, hasLength(5));
    });

    test('the last member follows supersetOrder, not list order', () {
      final result = service.applySettings(
        exercises: [
          _Fixtures.exercise('a', group: 'g', order: 1),
          _Fixtures.exercise('b', group: 'g', order: 0),
        ],
        groupId: 'g',
        settings: const SupersetSettings(
          rounds: 2,
          restBetweenSeconds: 0,
          restAfterRoundSeconds: 60,
        ),
        newId: newId,
      );
      expect(result.first.sets.first.restSeconds, 60);
      expect(result.last.sets.first.restSeconds, 0);
    });
  });

  group('SupersetSettings.fromMembers', () {
    test('reads rounds and rests back', () {
      final settings = SupersetSettings.fromMembers([
        _Fixtures.exercise('a', working: 3, rest: 0),
        _Fixtures.exercise('b', working: 2, rest: 90),
      ]);
      expect(
        settings,
        const SupersetSettings(
          rounds: 3,
          restBetweenSeconds: 0,
          restAfterRoundSeconds: 90,
        ),
      );
    });

    test('mixed rests read as null', () {
      final a = _Fixtures.exercise('a', rest: 30);
      final mixed = a.copyWith(
        sets: [a.sets.first, a.sets.last.copyWith(restSeconds: 45)],
      );
      final settings = SupersetSettings.fromMembers([
        mixed,
        _Fixtures.exercise('b', rest: 60),
      ]);
      expect(settings.restBetweenSeconds, isNull);
      expect(settings.restAfterRoundSeconds, 60);
    });
  });
}
