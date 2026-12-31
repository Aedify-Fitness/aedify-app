import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/generation_app.dart';
import 'support/generation_harness.dart';

typedef _A = GenerationAnswers;

void main() {
  late GenerationHarness harness;
  late GenerationApp app;

  Future<void> start(
    WidgetTester tester,
    Future<GenerationHarness> Function() create, {
    GenerationScope scope = GenerationScope.today,
    double width = 390,
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    harness = (await tester.runAsync(create))!;
    addTearDown(() => tester.runAsync(harness.dispose));
    app = GenerationApp(tester, harness);
    await app.open(scope: scope, scale: scale, dark: dark);
  }

  final workout = _A.workout([
    _A.warmedBench(role: 'primary'),
    _A.exercise(2, 102, [
      _A.set(1, kilograms: 24, rest: 90),
      _A.set(2, kilograms: 24, rest: 90),
    ]),
    _A.exercise(
      3,
      105,
      [_A.set(1, kilograms: 10)],
      group: 'arms',
      between: 15,
      after: 60,
    ),
    _A.exercise(4, 106, [_A.set(1, kilograms: 8)], group: 'arms'),
  ]);

  for (final (name, width, scale, dark) in const [
    ('light', 390.0, 1.0, false),
    ('narrow, large text, dark', 320.0, 2.0, true),
  ]) {
    testWidgets('a workout is reviewed, edited and saved ($name)', (
      tester,
    ) async {
      await start(
        tester,
        () => GenerationHarness.create(replies: [workout]),
        width: width,
        scale: scale,
        dark: dark,
      );
      await app.waitFor(app.key('generation_form'));
      await app.scrollTo(app.key('generation_note'), 'generation_form');
      await app.tap('generation_submit');
      await app.passSheet();

      final page = find.byType(Scrollable).first;
      expect(page, findsOneWidget);
      await app.scrollTo(
        find.text(AiGenerationStrings.madeWith),
        'generated_review',
      );
      await app.scrollTo(
        find.text(AiGenerationStrings.warmupSet).first,
        'generated_review',
      );
      final id = harness.workoutDraft.workout.exercises[1].id;
      await app.scrollTo(app.key('review_exercise_$id'), 'generated_review');
      await tester.tap(app.key('review_exercise_$id'));
      await app.tap('draft_sets_more');
      await app.tap('draft_reps_more');
      await app.reveal(app.key('draft_weight'));
      await tester.enterText(app.key('draft_weight'), '30');
      await app.tap('draft_apply');
      await tester.pumpAndSettle();
      final row = harness.workoutDraft.workout.exercises[1];
      expect(row.workingSets, hasLength(3));
      expect(row.workingSets.first.prescribedRepsExact, 9);
      expect(row.workingSets.first.prescribedWeightKg, 30);

      await app.scrollTo(app.key('review_regenerate'), 'generated_review');
      await tester.tap(app.key('programme_builder_footer_back'));
      await app.waitFor(app.key('open'));
      final rows = await tester.runAsync(
        () => harness.db.select(harness.db.savedWorkouts).get(),
      );
      expect(rows!.single.name, 'Test session');
      expect(find.text(AiGenerationStrings.workoutSaved), findsOneWidget);
    });

    testWidgets('a beginner picks a path and activates the program ($name)', (
      tester,
    ) async {
      await start(
        tester,
        () => GenerationHarness.create(
          experience: ExperienceLevel.beginner,
          scripted: [
            const FakeAiReply('Path A suits a first plan.'),
            FakeAiReply(
              _A.programme(
                _A.beginnerExercises(),
                path: 'beginner_path_a',
                deloads: const {},
                weeks: 12,
              ),
            ),
          ],
        ),
        scope: GenerationScope.programme,
        width: width,
        scale: scale,
        dark: dark,
      );
      await app.tap('generation_submit');
      await app.waitFor(app.key('beginner_path_a'));
      // Both paths are explained before anything is sent.
      expect(harness.provider.requests, isEmpty);
      await app.scrollTo(app.key('beginner_path_advice'), 'beginner_path');
      await app.tap('beginner_path_advice');
      await app.tap('ai-consent');
      await app.waitFor(find.text('Path A suits a first plan.'));

      final choose = find.text(AiGenerationStrings.choosePathA);
      await tester.drag(app.key('beginner_path'), const Offset(0, 3000));
      await tester.pumpAndSettle();
      await app.reveal(choose);
      await tester.tap(choose);
      await app.tap('ai-review');
      await app.waitFor(app.key('generated_review'));

      await app.scrollTo(app.key('review_tab_1'), 'generated_review');
      await tester.tap(app.key('review_tab_1'));
      await app.waitFor(app.key('review_week_more'));
      await app.tap('review_week_more');
      expect(find.text(AiGenerationStrings.weekOf(2, 12)), findsOneWidget);
      await app.scrollBack('generated_review');
      await app.scrollTo(app.key('review_tab_2'), 'generated_review');
      await app.tap('review_tab_2');
      await app.waitFor(find.text(AiGenerationStrings.progression));
      await app.tap('review_save');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final confirm = find.byKey(const ValueKey('programme_publish_activate'));
      await app.reveal(confirm);
      await tester.tap(confirm);
      await app.waitFor(find.text(AppRoutes.programmeCalendar().name));
      final programs = await tester.runAsync(
        () => harness.db.select(harness.db.programs).get(),
      );
      expect(programs!.single.active, isTrue);
    });
  }

  testWidgets('leaving asks first, then stores nothing', (tester) async {
    await start(tester, () => GenerationHarness.create(replies: [workout]));
    await app.tap('generation_submit');
    await app.passSheet();
    await tester.tap(app.key('app_page_back'));
    await tester.pumpAndSettle();
    expect(find.text(AiGenerationStrings.discardTitle), findsOneWidget);
    await tester.tap(find.text(AiGenerationStrings.keepReviewing));
    await tester.pumpAndSettle();
    expect(app.key('generated_review'), findsOneWidget);
    await tester.tap(app.key('app_page_back'));
    await tester.pumpAndSettle();
    await tester.tap(app.key('review_discard_confirm'));
    await app.waitFor(app.key('open'));
    expect(harness.draftState.draft, isNull);
    expect(await tester.runAsync(harness.storedRows), 0);
  });

  testWidgets('changes can be asked for; the wish is sent', (tester) async {
    await start(
      tester,
      () => GenerationHarness.create(
        replies: [
          workout,
          _A.workout([
            _A.exercise(1, 102, [_A.set(1, kilograms: 30)]),
          ]),
        ],
      ),
    );
    await app.tap('generation_submit');
    await app.passSheet();
    await app.scrollTo(app.key('review_regenerate'), 'generated_review');
    await tester.tap(app.key('review_regenerate'));
    await app.waitFor(app.key('regenerate_text'));
    await tester.enterText(app.key('regenerate_text'), 'Only rows please');
    await tester.pump();
    await app.tap('regenerate_submit');
    await app.tap('ai-review');
    for (
      var i = 0;
      i < 50 && harness.workoutDraft.workout.exercises.length != 1;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(harness.workoutDraft.workout.exercises, hasLength(1));
    final sent = harness.provider.requests.last.prompt.messages
        .map((message) => message.text)
        .join();
    expect(sent, contains('Only rows please'));
  });

  testWidgets('start now saves, then opens the workout', (tester) async {
    await start(tester, () => GenerationHarness.create(replies: [workout]));
    await app.tap('generation_submit');
    await app.passSheet();
    await app.tap('review_start');
    await app.waitFor(find.text(AppRoutes.workoutRunnerSavedWorkout().name));
    expect(app.visited, contains(AppRoutes.workoutRunnerSavedWorkout().name));
  });

  testWidgets('a provider failure shows its message and can be retried', (
    tester,
  ) async {
    await start(
      tester,
      () => GenerationHarness.create(
        scripted: [
          const FakeAiReply.error(AiErrorCode.offline),
          FakeAiReply(workout),
        ],
      ),
    );
    await app.tap('generation_submit');
    await app.tap('ai-consent');
    await app.waitFor(find.text(AiErrorCode.offline.message));
    await app.tap('ai-retry');
    await app.tap('ai-review');
    await app.waitFor(app.key('generated_review'));
  });

  testWidgets('strength is locked until there is data for it', (tester) async {
    await start(
      tester,
      () => GenerationHarness.create(
        goals: const {GoalTag.increaseStrength},
        bodyweightKg: null,
      ),
    );
    await app.waitFor(app.key('generation_strength_locked'));
    await app.tap('generation_submit');
    await app.waitFor(find.text(AiGenerationStrings.needGoal));
    expect(harness.provider.requests, isEmpty);
    await tester.tap(find.text(AiGenerationStrings.addStrengthData));
    await app.waitFor(find.text(AppRoutes.profile().name));
  });

  testWidgets('an empty review explains itself at large text', (tester) async {
    await start(tester, GenerationHarness.create, width: 320, scale: 2);
    app.push(AppRoutes.generateReview().name);
    await app.waitFor(find.text(AiGenerationStrings.nothingToReview));
    await tester.tap(app.key('app_page_back'));
    await app.waitFor(app.key('generation_form'));
  });

  testWidgets('says so when there is no profile', (tester) async {
    await start(tester, () => GenerationHarness.create(hasProfile: false));
    await app.waitFor(find.text(AiGenerationStrings.noProfile));
    expect(app.key('generation_submit'), findsNothing);
  });
}
