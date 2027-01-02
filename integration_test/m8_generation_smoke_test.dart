import 'package:aedify/features/ai_generation/ai_generation_strings.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/shared/constants/app_routes.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/ai_generation/support/generation_app.dart';
import '../test/features/ai_generation/support/generation_harness.dart';

/// M8 on a device: the real screens, prompt assets, checks and database code
/// with canned answers. No network, key or stored user data is involved.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generates, reviews and saves a workout', (tester) async {
    final harness = await GenerationHarness.create(
      replies: [
        GenerationAnswers.workout([
          GenerationAnswers.warmedBench(role: 'primary'),
          GenerationAnswers.exercise(2, 102, [
            GenerationAnswers.set(1, kilograms: 24, rest: 90),
          ]),
        ]),
      ],
    );
    addTearDown(harness.dispose);
    final app = GenerationApp(tester, harness);
    await app.open();
    await app.waitFor(app.key('generation_form'));
    await app.capture('form');
    await app.tap('generation_submit');
    await app.passSheet();
    await app.capture('review');
    final row = find.text('Tripod Dumbbell Row');
    await app.scrollTo(row, 'generated_review');
    await tester.tap(row);
    await app.waitFor(app.key('draft_apply'));
    await app.capture('edit');
    await app.tap('draft_apply');
    await tester.pumpAndSettle();
    await tester.tap(app.key('programme_builder_footer_back'));
    await app.waitFor(find.text(AiGenerationStrings.workoutSaved));
    expect(
      await harness.db.select(harness.db.savedWorkouts).get(),
      hasLength(1),
    );
  });

  testWidgets('a beginner chooses a path and activates a program', (
    tester,
  ) async {
    final harness = await GenerationHarness.create(
      experience: ExperienceLevel.beginner,
      replies: [
        GenerationAnswers.programme(
          GenerationAnswers.beginnerExercises(),
          path: 'beginner_path_a',
          deloads: const {},
          weeks: 12,
        ),
      ],
    );
    addTearDown(harness.dispose);
    final app = GenerationApp(tester, harness);
    await app.open(scope: GenerationScope.programme);
    await app.tap('generation_submit');
    await app.waitFor(app.key('beginner_path_a'));
    await app.capture('path');
    await tester.tap(find.text(AiGenerationStrings.choosePathA));
    await app.passSheet();
    await app.scrollTo(app.key('review_tab_1'), 'generated_review');
    await app.tap('review_tab_1');
    await app.waitFor(app.key('review_week_more'));
    await app.capture('schedule');
    await app.tap('review_save');
    await app.waitFor(find.byKey(const Key('programme_publish_activate')));
    await tester.tap(find.byKey(const Key('programme_publish_activate')));
    await app.waitFor(find.text(AppRoutes.programmeCalendar().name));
    final programs = await harness.db.select(harness.db.programs).get();
    expect(programs.single.active, isTrue);
    expect(programs.single.weeksTotal, 12);
  });
}
