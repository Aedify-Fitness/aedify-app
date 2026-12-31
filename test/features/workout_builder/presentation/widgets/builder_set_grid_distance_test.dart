import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/constants/app_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/preferred_unit.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const set = SetPrescriptionDraft(
    id: 's1',
    setIndex: 0,
    setType: SetType.working,
    distanceMeters: 402.336,
    durationSeconds: 120,
  );

  Future<List<SetPrescriptionDraft>> pump(
    WidgetTester tester, {
    PreferredUnit unit = PreferredUnit.metric,
  }) async {
    final updates = <SetPrescriptionDraft>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: BuilderSetGrid(
            sets: const [set],
            loggingType: ExerciseLoggingType.distance,
            unit: unit,
            onUpdate: updates.add,
            onRemove: (_) {},
            onArrange: (_, _) {},
            onAdd: () {},
            onRest: () {},
          ),
        ),
      ),
    );
    return updates;
  }

  String field(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;

  testWidgets('distance sets show distance and an optional time, no reps', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(AppStrings.metresUnitAbbreviation), findsOneWidget);
    expect(find.text(WorkoutBuilderStrings.time), findsOneWidget);
    expect(find.text(AppStrings.reps), findsNothing);
    expect(find.byKey(const ValueKey('builder_reps_s1')), findsNothing);
    expect(field(tester, 'builder_distance_s1'), '402');
    expect(field(tester, 'builder_duration_s1'), '2:00');
  });

  testWidgets('imperial users plan in yards; the plan is stored in metres', (
    tester,
  ) async {
    final updates = await pump(tester, unit: PreferredUnit.imperial);
    expect(find.text(AppStrings.yardsUnitAbbreviation), findsOneWidget);
    expect(field(tester, 'builder_distance_s1'), '440');
    final input = find.descendant(
      of: find.byKey(const ValueKey('builder_distance_s1')),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, '880');
    expect(updates.last.distanceMeters, closeTo(804.672, 1e-9));
    expect(updates.last.durationSeconds, 120);
    await tester.enterText(input, '');
    expect(updates.last.distanceMeters, isNull);
    expect(updates.last.durationSeconds, 120);
  });

  test('typed distance must be a positive number', () {
    expect(
      BuilderSetFormat.applyDistance(set, 'abc', PreferredUnit.metric),
      isNull,
    );
    expect(
      BuilderSetFormat.applyDistance(set, '0', PreferredUnit.metric),
      isNull,
    );
    expect(
      BuilderSetFormat.applyDistance(
        set,
        '400',
        PreferredUnit.metric,
      )!.distanceMeters,
      400,
    );
  });

  testWidgets('imperial weight rows show pounds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: BuilderSetGrid(
            sets: const [
              SetPrescriptionDraft(
                id: 'w',
                setIndex: 0,
                setType: SetType.working,
                prescribedWeightKg: 100,
                prescribedRepsExact: 5,
              ),
            ],
            loggingType: ExerciseLoggingType.repsWeight,
            unit: PreferredUnit.imperial,
            onUpdate: (_) {},
            onRemove: (_) {},
            onArrange: (_, _) {},
            onAdd: () {},
            onRest: () {},
          ),
        ),
      ),
    );
    expect(field(tester, 'builder_weight_w'), '220.46');
  });

  testWidgets('weighted holds plan a weight and a time, no reps', (
    tester,
  ) async {
    const hold = SetPrescriptionDraft(
      id: 'h1',
      setIndex: 0,
      setType: SetType.working,
      prescribedWeightKg: 20,
      durationSeconds: 45,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: BuilderSetGrid(
            sets: const [hold],
            loggingType: ExerciseLoggingType.durationWeight,
            unit: PreferredUnit.metric,
            onUpdate: (_) {},
            onRemove: (_) {},
            onArrange: (_, _) {},
            onAdd: () {},
            onRest: () {},
          ),
        ),
      ),
    );
    expect(find.text(AppStrings.weight), findsOneWidget);
    expect(find.text(WorkoutBuilderStrings.time), findsOneWidget);
    expect(find.text(AppStrings.reps), findsNothing);
    expect(find.byKey(const ValueKey('builder_reps_h1')), findsNothing);
    expect(field(tester, 'builder_weight_h1'), '20');
    expect(field(tester, 'builder_duration_h1'), '0:45');
  });
}
