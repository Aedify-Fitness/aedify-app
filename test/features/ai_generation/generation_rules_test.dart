import 'package:aedify/ai/candidate_selection/ai_candidate.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/ai/validation/plan_content_validator.dart';
import 'package:aedify/ai/operations/ai_operation_id.dart';
import 'package:aedify/ai/validation/ai_response_validator.dart';
import 'package:aedify/ai/validation/ai_validation_context.dart';
import 'package:aedify/ai/validation/ai_validation_issue.dart';
import 'package:aedify/features/ai_generation/application/generation_input_mapper.dart';
import 'package:aedify/features/ai_generation/application/generation_providers.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft.dart';
import 'package:aedify/features/ai_generation/domain/generated_draft_check.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise.dart';
import 'package:aedify/features/ai_generation/domain/generated_exercise_edit.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_generation/domain/programme_expander.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ai/support/ai_test_support.dart';
import 'support/generation_harness.dart';

typedef _A = GenerationAnswers;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('programme checks', () {
    List<String> codes(
      String answer, {
      AiOperationId id = AiOperationId.programmeGeneral,
    }) {
      final base = AiTestSupport.context(id);
      return const AiResponseValidator()
          .validate(
            answer,
            AiValidationContext(
              operation: id,
              expectedTypes: base.expectedTypes,
              candidates: base.candidates,
              goals: base.goals,
              isBeginner: id != AiOperationId.programmeGeneral,
            ),
          )
          .codes
          .toList();
    }

    final row = [
      _A.exercise(1, 102, [_A.set(1, kilograms: 24, rest: 90)]),
    ];

    test('needs a deload, except on Path A', () {
      expect(
        codes(_A.programme(row, deloads: const {})),
        contains(AiIssueCode.programmeMissingDeload.code),
      );
      expect(
        codes(
          _A.programme(row, deloads: const {}, path: 'beginner_path_a'),
          id: AiOperationId.programmeBeginnerPathA,
        ),
        isNot(contains(AiIssueCode.programmeMissingDeload.code)),
      );
    });

    test('warns when deloads are far apart', () {
      expect(
        codes(_A.programme(row, weeks: 12, deloads: const {8})),
        contains(AiIssueCode.programmeDeloadSpacing.code),
      );
    });

    test('is at most sixteen weeks and rises gently', () {
      expect(
        codes(_A.programme(row, weeks: 17, deloads: const {4, 8, 12, 16})),
        contains(AiIssueCode.programmeTooLong.code),
      );
      expect(
        codes(_A.programme(row, upper: 6)),
        contains(AiIssueCode.progressionTooSteep.code),
      );
      expect(
        codes(_A.programme(row, lower: 11)),
        contains(AiIssueCode.progressionTooSteep.code),
      );
    });

    group('content notes', () {
      Map<String, Object?> schedule({String? emphasis}) => {
        'weekly_schedule': [
          for (var week = 1; week <= 8; week++)
            {
              'week_number': week,
              'is_deload': week == 4 || week == 8,
              if (week == 7) 'week_emphasis': ?emphasis,
              'days': [
                {'day_index': 1, 'template_key': 'A'},
                {'day_index': 2, 'template_key': 'A'},
              ],
            },
        ],
      };

      Future<List<AiIssueCode>> notes({
        required List<Json> exercises,
        GoalTag goal = GoalTag.buildMuscle,
        ExperienceLevel experience = ExperienceLevel.intermediate,
        BeginnerPath? path,
        String? emphasis,
        String note = '',
      }) async {
        final app = await GenerationHarness.create(
          experience: experience,
          replies: [
            _A.programme(
              exercises,
              path: switch (path) {
                BeginnerPath.a => 'beginner_path_a',
                BeginnerPath.b => 'beginner_path_b',
                null => 'general',
              },
              extra: schedule(emphasis: emphasis),
            ),
          ],
        );
        addTearDown(app.dispose);
        final outcome = await app.run(
          GenerationHarness.programme(
            goals: {goal},
            path: path,
          ).copyWith(note: note),
        );
        return [
          for (final issue in (outcome! as AiReviewOutcome).warnings)
            issue.code,
        ];
      }

      Json lift(int order, int id, {String block = 'main'}) => _A.exercise(
        order,
        id,
        [_A.set(1, kilograms: 20, rest: 90)],
        block: block,
      );
      final fullBody = [lift(1, 104), lift(2, 109), lift(3, 102)];

      test('a max test is pointed out unless it was wanted', () async {
        const code = AiIssueCode.maxTestUnrequested;
        expect(
          await notes(exercises: fullBody, emphasis: 'test'),
          contains(code),
        );
        expect(
          await notes(
            exercises: fullBody,
            emphasis: 'test',
            note: 'I want to test my bench at the end',
          ),
          isNot(contains(code)),
        );
        expect(
          await notes(
            exercises: fullBody,
            emphasis: 'test',
            experience: ExperienceLevel.advanced,
          ),
          isNot(contains(code)),
        );
        expect(await notes(exercises: fullBody), isNot(contains(code)));
      });

      test('a weight-loss plan without cardio', () async {
        const code = AiIssueCode.programmeMissingCardio;
        expect(
          await notes(exercises: fullBody, goal: GoalTag.loseWeight),
          contains(code),
        );
        expect(
          await notes(
            exercises: [
              ...fullBody,
              lift(4, 107, block: 'conditioning'),
            ],
            goal: GoalTag.loseWeight,
          ),
          isNot(contains(code)),
        );
        expect(await notes(exercises: fullBody), isNot(contains(code)));
      });

      test('a muscle plan that skips major muscles', () {
        List<String> codesFor(List<String> muscles) {
          const id = AiOperationId.programmeGeneral;
          final base = AiTestSupport.context(id);
          return const PlanContentValidator()
              .programme(
                {
                  'workout_templates': [
                    {
                      'template_key': 'A',
                      'exercises': [
                        {'block': 'main', 'exercise_id': 1},
                      ],
                    },
                  ],
                  'weekly_schedule': [
                    {
                      'week_number': 1,
                      'days': [
                        {'template_key': 'A'},
                        {'template_key': 'A'},
                      ],
                    },
                  ],
                },
                AiValidationContext(
                  operation: id,
                  expectedTypes: base.expectedTypes,
                  goals: const {GoalTag.buildMuscle},
                  candidates: [
                    AiCandidate(
                      id: 1,
                      name: 'X',
                      modality: 'strength',
                      muscleGroups: muscles,
                    ),
                  ],
                ),
              )
              .map((issue) => issue.code.code)
              .toList();
        }

        const all = [
          'Chest',
          'Back',
          'Shoulders',
          'Quads',
          'Hamstrings',
          'Glutes',
        ];
        final code = AiIssueCode.programmeLowFrequency.code;
        expect(codesFor(all), isEmpty);
        expect(codesFor(all.sublist(1)), [code]);
      });

      test('Path A that is not a full-body barbell routine', () async {
        const code = AiIssueCode.beginnerRoutineChanged;
        Future<List<AiIssueCode>> pathA(List<Json> exercises) => notes(
          exercises: exercises,
          experience: ExperienceLevel.beginner,
          path: BeginnerPath.a,
        );
        expect(await pathA(fullBody), isNot(contains(code)));
        expect(await pathA([lift(1, 104)]), contains(code));
        expect(
          await pathA([lift(1, 107), lift(2, 109), lift(3, 102)]),
          contains(code),
        );
      });
    });

    test('hybrid plans must manage fatigue', () {
      expect(
        codes(
          _A.programme(
            row,
            deloads: const {},
            style: 'powerbuilding',
            extra: {
              'deload_rules': {'included': false},
            },
          ),
        ),
        contains(AiIssueCode.programmeFatigueUnmanaged.code),
      );
    });
  });

  group('a mapped draft', () {
    late GenerationHarness app;
    tearDown(() => app.dispose());

    Future<GeneratedProgrammeDraft> programme({
      ExperienceLevel experience = ExperienceLevel.intermediate,
      Map<String, Object?> extra = const {},
      double lower = 5,
    }) async {
      final isBeginner = experience == ExperienceLevel.beginner;
      app = await GenerationHarness.create(
        experience: experience,
        replies: [
          _A.programme(
            [
              _A.exercise(1, 104, [
                _A.set(1, type: 'warmup', kilograms: 50),
                for (var i = 2; i < 7; i++)
                  _A.set(i, kilograms: 100, low: 5, rest: 120, rpe: 8),
              ]),
            ],
            path: isBeginner ? 'beginner_path_b' : 'general',
            lower: lower,
            extra: extra,
          ),
        ],
      );
      await app.run(
        GenerationHarness.programme(path: isBeginner ? BeginnerPath.b : null),
      );
      return app.programmeDraft;
    }

    List<double?> loads(GeneratedProgrammeDraft draft) => [
      for (final week in const ProgrammeExpander().expand(draft))
        week
            .days
            .first
            .workout
            .exercises
            .first
            .workingSets
            .first
            .prescribedWeightKg,
    ];

    test('rises in building weeks and eases off in deloads', () async {
      final draft = await programme();
      expect(loads(draft), [100, 105, 110, 90, 115, 120, 125, 90]);
      final weeks = const ProgrammeExpander().expand(draft);
      final deload = weeks[3].days.first.workout.exercises.first;
      expect(deload.workingSets, hasLength(3));
      expect(deload.workingSets.first.prescribedRpeMax, 6);
      expect(deload.sets.first.prescribedWeightKg, 45);
      expect(
        [for (final day in weeks.first.days) day.day.name],
        ['monday', 'thursday'],
      );
    });

    test('never rises faster than the beginner limit', () async {
      final draft = await programme(
        experience: ExperienceLevel.beginner,
        lower: 10,
      );
      expect(loads(draft).take(3), [100, 102.5, 105]);
    });

    test('holds a beginner to the limit however the plan rises', () async {
      Map<String, Object?> plan(Map<int, double> changes) => {
        'weekly_schedule': [
          for (var week = 1; week <= 8; week++)
            {
              'week_number': week,
              'is_deload': week == 4 || week == 8,
              'days': [
                for (var day = 1; day <= 2; day++)
                  {
                    'day_index': day,
                    'template_key': 'A',
                    'template_modifiers': {
                      'load_adjustment_percent': changes[week] ?? 0,
                    },
                  },
              ],
            },
        ],
      };
      final jump = await programme(
        experience: ExperienceLevel.beginner,
        extra: plan({2: 50, 3: 50}),
      );
      expect(loads(jump).take(3), [100, 102.5, 105]);
      final second = const ProgrammeExpander().expand(jump)[1];
      expect(second.days.first.workout, same(second.days.last.workout));
      expect(
        second.days.first.workout.exercises.first.sets.first.prescribedWeightKg,
        51,
      );
      await app.dispose();

      final lighter = await programme(
        experience: ExperienceLevel.beginner,
        extra: plan({2: -20}),
      );
      expect(loads(lighter).take(3), [100, 80, 100]);
      await app.dispose();

      final writtenOut = await programme(
        experience: ExperienceLevel.beginner,
        extra: {
          'explicit_overrides': [
            {
              'week_number': 2,
              'day_index': 1,
              'exercises': [
                _A.exercise(1, 104, [_A.set(1, kilograms: 150, rest: 120)]),
              ],
            },
          ],
        },
      );
      expect(loads(writtenOut)[1], 102.5);
    });

    test(
      'does not add a step on top of the weekly loads in the answer',
      () async {
        final draft = await programme(
          extra: {
            'weekly_schedule': [
              for (var week = 1; week <= 8; week++)
                {
                  'week_number': week,
                  'is_deload': week == 4 || week == 8,
                  'days': [
                    for (var day = 1; day <= 2; day++)
                      {
                        'day_index': day,
                        'template_key': 'A',
                        'template_modifiers': {
                          'load_adjustment_percent': week == 2 ? 5 : 0,
                        },
                      },
                  ],
                },
            ],
          },
        );
        expect(loads(draft).take(3), [100, 105, 100]);
      },
    );

    test('edits keep warm-ups in proportion and set order intact', () async {
      final squat = (await programme()).templates.single.exercises.single;
      final lighter = GeneratedExerciseEdit.weight(squat, 80);
      expect(lighter.sets.first.prescribedWeightKg, 40);
      expect(GeneratedExerciseEdit.topWeight(lighter), 80);

      final fewer = GeneratedExerciseEdit.setCount(squat, 2);
      expect([for (final set in fewer.sets) set.setIndex], [0, 1, 2]);
      expect(fewer.sets.first.setType, SetType.warmup);

      final reps = GeneratedExerciseEdit.shiftReps(squat, 1);
      expect(reps.workingSets.first.prescribedRepsExact, 6);
      expect(reps.sets.first.prescribedRepsExact, 8);
      expect(GeneratedExerciseEdit.shiftReps(squat, -5), same(squat));
      expect(
        GeneratedExerciseEdit.rest(squat, 5).workingSets.first.restSeconds,
        GeneratedExerciseEdit.minRest,
      );
    });

    test('warm-ups never pass 80% of the working weight', () async {
      final squat = (await programme()).templates.single.exercises.single;
      double? warmup(GeneratedExercise exercise) =>
          exercise.sets.first.prescribedWeightKg;
      // The working weight was unknown when the warm-up was written.
      final unknown = squat.copyWith(
        sets: [
          for (final set in squat.sets)
            set.setType == SetType.warmup
                ? set
                : set.copyWith(prescribedWeightKg: null),
        ],
      );
      expect(warmup(GeneratedExerciseEdit.weight(unknown, 60)), 48);
      expect(warmup(GeneratedExerciseEdit.weight(unknown, 100)), 50);

      // Dropping the heaviest set lowers the warm-up with it.
      final rising = squat.copyWith(
        sets: [
          squat.sets.first.copyWith(prescribedWeightKg: 80.0),
          squat.sets[1].copyWith(prescribedWeightKg: 60.0),
          squat.sets[2].copyWith(prescribedWeightKg: 100.0),
        ],
      );
      expect(warmup(GeneratedExerciseEdit.setCount(rising, 1)), 48);
    });

    test('a swap clears the old weight; the last exercise stays', () async {
      final squat = (await programme()).templates.single.exercises.single;
      final swapped = await app.drafts.swapped(squat, 102);
      expect(swapped!.exerciseId, 102);
      expect(GeneratedExerciseEdit.topWeight(swapped), isNull);
      expect(await app.drafts.swapped(squat, 4242), isNull);
      expect(app.drafts.removeExercise('A', squat.id), isFalse);
    });

    test('a draft without a name cannot be saved', () async {
      await programme();
      app.drafts.rename('  ');
      expect(GeneratedDraftCheck.isSavable(app.programmeDraft), isFalse);
      expect(await app.drafts.save(), isNull);
      expect(await app.storedRows(), 0);
    });
  });

  test('superset members stay matched while editing', () async {
    final app = await GenerationHarness.create(
      replies: [
        _A.workout([
          _A.exercise(
            1,
            105,
            [_A.set(1, kilograms: 10)],
            group: 'g',
            after: 60,
          ),
          _A.exercise(2, 106, [_A.set(1, kilograms: 8)], group: 'g'),
          _A.exercise(3, 102, [_A.set(1, kilograms: 20)]),
        ]),
      ],
    );
    addTearDown(app.dispose);
    await app.run(GenerationHarness.today());
    GeneratedExercise at(int index) =>
        app.workoutDraft.workout.exercises[index];
    app.drafts.updateExercise(
      'workout',
      GeneratedExerciseEdit.setCount(at(0), 3),
    );
    expect(at(1).workingSets, hasLength(3));
    expect(app.drafts.removeExercise('workout', at(0).id), isTrue);
    expect(at(0).superset, isNull);
    expect(at(0).workingSets.first.restSeconds, 60);
    expect(GeneratedDraftCheck.isSavable(app.workoutDraft), isTrue);
  });

  group('the form', () {
    late GenerationHarness app;
    tearDown(() => app.dispose());
    const entry = (scope: GenerationScope.programme, fromProgrammeId: null);

    test('starts from the profile and points out gaps', () async {
      app = await GenerationHarness.create();
      final provider = GenerationProviders.form(entry);
      app.container.listen(provider, (_, _) {});
      final form = (await app.container.read(provider.future))!;
      expect(form.request.goals, {GoalTag.buildMuscle});
      expect(form.request.sortedDays.map((day) => day.name), [
        'monday',
        'thursday',
      ]);
      expect(form.request.sessionMinutes, 60);
      expect(form.needsPathChoice, isFalse);
      final controller = app.container.read(provider.notifier);
      expect(controller.check(), isTrue);
      controller.change((r) => r.copyWith(goals: {}, trainingDays: {}));
      expect(controller.check(), isFalse);
      expect(app.container.read(provider).value!.gaps, {
        GenerationGap.goals,
        GenerationGap.trainingDays,
      });
    });

    test('drops strength while there is nothing to base it on', () async {
      app = await GenerationHarness.create(
        goals: const {GoalTag.increaseStrength, GoalTag.buildMuscle},
        bodyweightKg: null,
      );
      final provider = GenerationProviders.form(entry);
      app.container.listen(provider, (_, _) {});
      final form = (await app.container.read(provider.future))!;
      expect(form.hasStrengthBasis, isFalse);
      expect(form.request.goals, {GoalTag.buildMuscle});
    });

    test('is empty without a profile', () async {
      app = await GenerationHarness.create(hasProfile: false);
      final provider = GenerationProviders.form(entry);
      app.container.listen(provider, (_, _) {});
      expect(await app.container.read(provider.future), isNull);
    });

    test('rebuilds a saved program with its own choices', () async {
      app = await GenerationHarness.create(
        replies: [
          _A.programme(
            [
              _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
            ],
            weeks: 12,
            deloads: const {4, 8, 12},
          ),
        ],
      );
      await app.run(GenerationHarness.programme(weeks: 12));
      final id = await app.drafts.save();
      final provider = GenerationProviders.form((
        scope: GenerationScope.programme,
        fromProgrammeId: id,
      ));
      app.container.listen(provider, (_, _) {});
      final form = (await app.container.read(provider.future))!;
      expect(form.sourceName, 'Test program');
      expect(form.request.weeks, 12);
      expect(form.request.trainingDays, hasLength(2));
      expect(
        form.request.feedback!.previousOutline,
        contains('Tripod Dumbbell Row'),
      );
    });
  });

  test('feedback and notes reach the prompt values', () {
    final draft = GenerationInputMapper.toDraft(
      GenerationHarness.programme().copyWith(
        note: ' no barbell ',
        feedback: const GenerationFeedback(
          text: 'more back',
          previousOutline: 'Day A: Row',
        ),
      ),
    );
    expect(
      draft.requestNotes,
      'For this request: no barbell\nChanges wanted: more back\n'
      'Previous draft:\nDay A: Row',
    );
    expect(draft.weeksTotal, 8);
    expect(draft.daysPerWeek, 2);
  });
}
