import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = SetPrescriptionDraft(
    id: 's',
    setIndex: 0,
    setType: SetType.working,
  );

  test('reps accept exact values and hyphen or en-dash ranges', () {
    expect(BuilderSetFormat.applyReps(base, '8')!.prescribedRepsExact, 8);
    final range = BuilderSetFormat.applyReps(base, '6–8')!;
    expect((range.prescribedRepsMin, range.prescribedRepsMax), (6, 8));
    expect(BuilderSetFormat.reps(range), '6-8');
    expect(BuilderSetFormat.applyReps(base, '6-'), isNull);
    expect(BuilderSetFormat.applyReps(range, '')!.prescribedRepsMin, isNull);
  });

  test('effort reads a bare RPE, an RPE range, or RIR', () {
    final rpe = BuilderSetFormat.applyEffort(base, '8')!;
    expect((rpe.prescribedRpeMin, rpe.prescribedRpeMax), (8.0, 8.0));
    expect(BuilderSetFormat.effort(rpe), '8');
    final range = BuilderSetFormat.applyEffort(base, 'RPE 7.5-8.5')!;
    expect(BuilderSetFormat.effort(range), '7.5-8.5');
    final rir = BuilderSetFormat.applyEffort(base, 'rir 2')!;
    expect(rir.prescribedRir, 2);
    expect(rir.prescribedRpeMin, isNull);
    expect(BuilderSetFormat.applyEffort(base, 'hard'), isNull);
  });

  test('weight accepts a decimal comma; duration accepts m:ss', () {
    expect(
      BuilderSetFormat.applyWeight(
        base,
        '42,5',
        PreferredUnit.metric,
      )!.prescribedWeightKg,
      42.5,
    );
    expect(BuilderSetFormat.applyDuration(base, '1:30')!.durationSeconds, 90);
    expect(BuilderSetFormat.duration(45), '0:45');
    expect(BuilderSetFormat.applyDuration(base, '1:xx'), isNull);
  });

  test('imperial weights are typed in pounds and stored in kilograms', () {
    const imperial = PreferredUnit.imperial;
    final set = BuilderSetFormat.applyWeight(base, '225', imperial)!;
    expect(set.prescribedWeightKg, closeTo(102.0582, 1e-4));
    expect(BuilderSetFormat.weight(set, imperial), '225');
    expect(BuilderSetFormat.weight(set, PreferredUnit.metric), '102.06');
    expect(BuilderSetFormat.applyWeight(base, 'x', imperial), isNull);
    expect(
      BuilderSetFormat.applyWeight(set, '', imperial)!.prescribedWeightKg,
      isNull,
    );
  });
}
