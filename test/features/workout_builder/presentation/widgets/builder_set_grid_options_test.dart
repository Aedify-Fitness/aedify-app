import 'package:aedify/app/theme/app_theme.dart';
import 'package:aedify/features/workout_builder/domain/set_arrangement.dart';
import 'package:aedify/features/workout_builder/domain/set_prescription_draft.dart';
import 'package:aedify/features/workout_builder/presentation/widgets/builder_set_grid.dart';
import 'package:aedify/features/workout_builder/presentation/workout_builder_strings.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  late List<SetPrescriptionDraft> updates;
  late List<(String, SetArrangement)> arranged;

  Future<void> pump(
    WidgetTester tester, {
    double? working = 100,
    String? note,
    double width = 390,
    double scale = 1,
  }) async {
    updates = [];
    arranged = [];
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final grid = BuilderSetGrid(
      sets: [
        SetPrescriptionDraft(
          id: 'warm',
          setIndex: 0,
          setType: SetType.warmup,
          note: note,
        ),
        SetPrescriptionDraft(
          id: 'work',
          setIndex: 1,
          setType: SetType.working,
          prescribedWeightKg: working,
        ),
      ],
      loggingType: ExerciseLoggingType.repsWeight,
      onUpdate: updates.add,
      onRemove: (_) {},
      onArrange: (set, arrangement) => arranged.add((set.id, arrangement)),
      onAdd: () {},
      onRest: () {},
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) =>
                  Scaffold(body: SingleChildScrollView(child: grid)),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String id, String option) async {
    await tester.tap(find.byKey(ValueKey('builder_set_menu_$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  testWidgets('the set number opens duplicate, insert and move', (
    tester,
  ) async {
    await pump(tester);
    await choose(tester, 'warm', WorkoutBuilderStrings.duplicateSet);
    await choose(tester, 'warm', WorkoutBuilderStrings.insertSet);
    await choose(tester, 'warm', WorkoutBuilderStrings.moveDown);
    await choose(tester, 'work', WorkoutBuilderStrings.moveUp);
    expect(arranged, [
      ('warm', SetArrangement.duplicate),
      ('warm', SetArrangement.insertBelow),
      ('warm', SetArrangement.moveDown),
      ('work', SetArrangement.moveUp),
    ]);
  });

  testWidgets('estimates a warm-up weight, or says what is missing', (
    tester,
  ) async {
    await pump(tester);
    await choose(tester, 'warm', WorkoutBuilderStrings.estimateWarmup);
    expect(updates.single.prescribedWeightKg, 50);

    await pump(tester, working: null);
    await tester.tap(find.byKey(const ValueKey('builder_set_menu_warm')));
    await tester.pumpAndSettle();
    expect(
      find.text(WorkoutBuilderStrings.estimateWarmupUnavailable),
      findsOneWidget,
    );
  });

  testWidgets('a set note can be added, shown and cleared', (tester) async {
    await pump(tester);
    await choose(tester, 'work', WorkoutBuilderStrings.addSetNote);
    await tester.enterText(
      find.byKey(const ValueKey('builder_set_note_field')),
      ' Pause ',
    );
    await tester.tap(find.byKey(const ValueKey('builder_set_note_save')));
    await tester.pumpAndSettle();
    expect(updates.single.note, 'Pause');

    await pump(tester, note: 'Slow', width: 320, scale: 2);
    expect(find.text('Slow'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await choose(tester, 'warm', WorkoutBuilderStrings.editSetNote);
    await tester.enterText(
      find.byKey(const ValueKey('builder_set_note_field')),
      '',
    );
    await tester.tap(find.byKey(const ValueKey('builder_set_note_save')));
    await tester.pumpAndSettle();
    expect(updates.single.note, isNull);
  });
}
