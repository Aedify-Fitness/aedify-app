import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/domain/warmup_load_estimator.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> arrange(int index, SetArrangement arrangement) =>
      SetArranger.apply(
        ['a', 'b', 'c'],
        index,
        arrangement,
        copy: (source) => '$source*',
        blank: () => 'new',
      );

  test('sets can be duplicated, inserted and moved', () {
    expect(arrange(1, SetArrangement.duplicate), ['a', 'b', 'b*', 'c']);
    expect(arrange(1, SetArrangement.insertBelow), ['a', 'b', 'new', 'c']);
    expect(arrange(1, SetArrangement.moveUp), ['b', 'a', 'c']);
    expect(arrange(1, SetArrangement.moveDown), ['a', 'c', 'b']);
    for (final (index, move) in [
      (0, SetArrangement.moveUp),
      (2, SetArrangement.moveDown),
      (-1, SetArrangement.duplicate),
    ]) {
      expect(arrange(index, move), ['a', 'b', 'c']);
    }
  });

  group('warm-up estimates', () {
    List<SetPrescriptionDraft> sets(int warmups, double? working) => [
      for (var i = 0; i < warmups; i++)
        SetPrescriptionDraft(id: 'w$i', setIndex: i, setType: SetType.warmup),
      SetPrescriptionDraft(
        id: 'top',
        setIndex: warmups,
        setType: SetType.working,
        prescribedWeightKg: working,
      ),
    ];

    test('three warm-ups sit in the PRD bands', () {
      final plan = sets(3, 100);
      expect(
        [
          for (var i = 0; i < 3; i++)
            WarmupLoadEstimator.estimate(plan, 'w$i', PreferredUnit.metric),
        ],
        [30, 50, 70],
      );
    });

    test('climbs and never passes 80% in kg or lb', () {
      for (final unit in PreferredUnit.values) {
        for (var count = 1; count <= 5; count++) {
          for (final weight in [3.0, 22.5, 61.0, 140.0]) {
            final plan = sets(count, weight);
            var previous = 0.0;
            for (var i = 0; i < count; i++) {
              final kg = WarmupLoadEstimator.estimate(plan, 'w$i', unit)!;
              expect(kg, lessThanOrEqualTo(weight * 0.8));
              expect(kg, greaterThanOrEqualTo(previous));
              previous = kg;
            }
          }
        }
      }
    });

    test('needs a warm-up and a working weight', () {
      const metric = PreferredUnit.metric;
      expect(WarmupLoadEstimator.estimate(sets(1, null), 'w0', metric), isNull);
      expect(WarmupLoadEstimator.estimate(sets(1, 100), 'top', metric), isNull);
    });
  });
}
