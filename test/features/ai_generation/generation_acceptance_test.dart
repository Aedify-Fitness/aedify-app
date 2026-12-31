import 'package:aedify/features/ai_generation/application/draft_swap_choices.dart';
import 'package:aedify/ai/operations/ai_error.dart';
import 'package:aedify/ai/providers/fake_ai_provider.dart';
import 'package:aedify/ai/runner/ai_operation_outcome.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/features/ai_generation/application/generated_draft_controller.dart';
import 'package:aedify/features/ai_generation/domain/generation_request.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_input_service.dart';
import 'package:aedify/features/ai_infrastructure/application/ai_operation_state.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/experience_level.dart';
import 'package:aedify/shared/domain/goal_tag.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/features/workout_builder/domain/workout_builder_save_request.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/privacy/privacy_sentinel_values.dart';
import 'support/generation_harness.dart';

typedef _A = GenerationAnswers;

/// M8 acceptance: every fixture path from request to stored rows, through the
/// real prompt, validation, mapping and database code.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GenerationHarness app;
  tearDown(() => app.dispose());

  String sentText() {
    final prompt = app.provider.requests.first.prompt;
    return [
      prompt.system,
      for (final message in prompt.messages) message.text,
    ].join('\n');
  }

  group('beginner programs', () {
    Future<void> generate(BeginnerPath path, String answer) async {
      app = await GenerationHarness.create(
        experience: ExperienceLevel.beginner,
        replies: [answer],
      );
      final outcome = await app.run(GenerationHarness.programme(path: path));
      expect(outcome, isA<AiReviewOutcome>());
    }

    test(
      'Path A rises weekly by the beginner steps, without deloads',
      () async {
        await generate(
          BeginnerPath.a,
          _A.programme(
            _A.beginnerExercises(),
            path: 'beginner_path_a',
            deloads: const {},
          ),
        );
        final id = await app.drafts.save(activate: true);
        final saved = await app.container
            .read(AppProviders.programmeRepositoryProvider)
            .getProgramme(id!);
        expect(saved!.program.active, isTrue);
        expect(saved.program.source, 'ai_generated');
        expect(saved.weeks, hasLength(8));

        double top(int week, int exerciseId) {
          final weekId = saved.weeks
              .firstWhere((item) => item.weekNumber == week)
              .id;
          final workout = saved.workouts.firstWhere(
            (item) => item.programWeekId == weekId,
          );
          final exercise = saved.exercises.firstWhere(
            (item) =>
                item.programWorkoutId == workout.id &&
                item.exerciseId == exerciseId,
          );
          return saved.sets
              .firstWhere(
                (set) =>
                    set.programExerciseId == exercise.id &&
                    set.setType == SetType.working.dbValue,
              )
              .prescribedWeightKg!;
        }

        expect([top(1, 104), top(2, 104), top(8, 104)], [40, 42.5, 57.5]);
        expect([top(1, 109), top(2, 109), top(8, 109)], [12, 13, 19]);
      },
    );

    test('Path B is planned around the user and has deloads', () async {
      await generate(
        BeginnerPath.b,
        _A.programme(_A.beginnerExercises(), path: 'beginner_path_b'),
      );
      expect(app.programmeDraft.deloadWeeks, [4, 8]);
      expect(await app.drafts.save(), isNotNull);
      final programs = await app.db.select(app.db.programs).get();
      expect(programs.single.active, isFalse);
    });

    test('a superset for a beginner is rejected', () async {
      app = await GenerationHarness.create(
        experience: ExperienceLevel.beginner,
        replies: List.filled(
          3,
          _A.programme([
            _A.exercise(1, 105, [_A.set(1, kilograms: 8)], group: 'g'),
            _A.exercise(2, 106, [_A.set(1, kilograms: 8)], group: 'g'),
          ], path: 'beginner_path_b'),
        ),
      );
      final outcome = await app.run(
        GenerationHarness.programme(path: BeginnerPath.b),
      );
      expect(outcome, isA<AiInvalidOutcome>());
      expect(app.draftState.draft, isNull);
    });
  });

  group('non-beginner plans', () {
    test('strength keeps its warm-ups apart from the working sets', () async {
      const goals = {GoalTag.increaseStrength};
      app = await GenerationHarness.create(
        goals: goals,
        replies: [
          _A.programme([
            _A.warmedBench(role: 'primary'),
            _A.exercise(2, 102, [_A.set(1, kilograms: 24, rest: 90)]),
          ]),
        ],
      );
      expect(
        await app.run(GenerationHarness.programme(goals: goals)),
        isA<AiReviewOutcome>(),
      );
      final bench = app.programmeDraft.templates.single.exercises.first;
      expect(
        [for (final set in bench.sets) set.setType],
        [
          SetType.warmup,
          SetType.warmup,
          SetType.warmup,
          SetType.working,
          SetType.working,
          SetType.working,
        ],
      );
      expect(await app.drafts.save(), isNotNull);
    });

    test('strength without warm-ups on the main lift is rejected', () async {
      const goals = {GoalTag.increaseStrength};
      app = await GenerationHarness.create(
        goals: goals,
        replies: List.filled(
          3,
          _A.workout([
            _A.exercise(1, 101, [_A.set(1, kilograms: 60)], role: 'primary'),
          ]),
        ),
      );
      final outcome = await app.run(GenerationHarness.today(goals: goals));
      expect((outcome! as AiInvalidOutcome).issues.map((i) => i.code.code), [
        'missing_warmup',
      ]);
      expect(await app.storedRows(), 0);
    });

    test('strength without any strength data asks for it, unsent', () async {
      const goals = {GoalTag.increaseStrength};
      app = await GenerationHarness.create(goals: goals, bodyweightKg: null);
      final outcome = await app.run(GenerationHarness.programme(goals: goals));
      expect((outcome! as AiNeedsInputOutcome).missingFields, [
        AiOperationInputService.missingStrengthBasis,
      ]);
      expect(app.provider.requests, isEmpty);
    });

    test('hypertrophy with an accessory superset', () async {
      app = await GenerationHarness.create(
        replies: [
          _A.workout([
            _A.exercise(1, 102, [_A.set(1, kilograms: 24, rest: 90)]),
            _A.exercise(
              2,
              105,
              [_A.set(1, kilograms: 10), _A.set(2, kilograms: 10)],
              block: 'accessory',
              group: 'arms',
              between: 15,
              after: 90,
            ),
            _A.exercise(
              3,
              106,
              [_A.set(1, kilograms: 8), _A.set(2, kilograms: 8)],
              block: 'accessory',
              group: 'arms',
            ),
          ]),
        ],
      );
      await app.run(GenerationHarness.today());
      final id = await app.drafts.save();
      final saved = await app.container
          .read(AppProviders.savedWorkoutRepositoryProvider)
          .getSavedWorkout(id!);
      expect(saved!.savedWorkout.source, 'ai_generated');
      expect(saved.savedWorkout.aiGenerationSnapshotId, isNotNull);
      final group = saved.exercises.skip(1).toList();
      expect(group.map((e) => e.supersetGroupId).toSet(), hasLength(1));
      expect(group.first.supersetGroupId, isNotNull);
      expect(group.map((e) => e.supersetOrder), [0, 1]);
      expect(saved.exercises.first.supersetGroupId, isNull);
    });

    test('strength + hypertrophy carries roles and its own guidance', () async {
      const goals = {GoalTag.increaseStrength, GoalTag.buildMuscle};
      app = await GenerationHarness.create(
        goals: goals,
        replies: [
          _A.programme(
            [
              _A.warmedBench(role: 'primary'),
              _A.exercise(2, 102, [
                _A.set(1, kilograms: 24, rest: 90),
              ], role: 'secondary'),
            ],
            style: 'powerbuilding',
            extra: {
              'reference_strategy': {
                'reference_files_used': [
                  'aedify-09-powerbuilding-strength-hypertrophy.md',
                ],
              },
            },
          ),
        ],
      );
      expect(
        await app.run(GenerationHarness.programme(goals: goals)),
        isA<AiReviewOutcome>(),
      );
      expect(app.programmeDraft.trainingStyle, isNotNull);
      await app.drafts.save();
      final program = (await app.db.select(app.db.programs).get()).single;
      expect(program.trainingStyle, 'powerbuilding');
      expect(program.aiGenerationSnapshotId, isNotNull);
    });

    test('a beginner never gets powerbuilding metadata', () async {
      app = await GenerationHarness.create(
        experience: ExperienceLevel.beginner,
        replies: [_A.workout(_A.beginnerExercises(), style: 'powerbuilding')],
      );
      await app.run(GenerationHarness.today());
      expect(app.workoutDraft.trainingStyle, isNull);
    });

    test('fat loss saves as an ordinary plan', () async {
      const goals = {GoalTag.loseWeight};
      app = await GenerationHarness.create(
        goals: goals,
        replies: [
          _A.programme([
            _A.exercise(1, 107, [_A.set(1, low: 12, high: 15, rest: 45)]),
            _A.exercise(2, 102, [_A.set(1, kilograms: 16, rest: 45)]),
          ]),
        ],
      );
      await app.run(GenerationHarness.programme(goals: goals));
      await app.drafts.save();
      final program = (await app.db.select(app.db.programs).get()).single;
      expect(program.goalTagsJson, contains('lose_weight'));
    });
  });

  group('local limits', () {
    test('limited equipment is all the model is offered', () async {
      const equipment = {EquipmentTag.bodyweight};
      app = await GenerationHarness.create(
        replies: List.filled(
          3,
          _A.workout([
            _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
          ]),
        ),
      );
      final outcome = await app.run(
        GenerationHarness.today(equipment: equipment),
      );
      expect(sentText(), contains('Paused Push Up'));
      expect(sentText(), isNot(contains('Tripod Dumbbell Row')));
      // A real exercise that was not offered is still refused.
      expect(outcome, isA<AiInvalidOutcome>());
    });

    test('substituted exercises are neither offered nor accepted', () async {
      app = await GenerationHarness.create(
        substituted: const [102],
        injuries: const ['Sore knee'],
        replies: List.filled(
          3,
          _A.workout([
            _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
          ]),
        ),
      );
      final outcome = await app.run(GenerationHarness.today());
      // Named once as something to avoid, never as a candidate.
      expect('Tripod Dumbbell Row'.allMatches(sentText()), hasLength(1));
      expect(sentText(), contains('Sore knee'));
      expect(outcome, isA<AiInvalidOutcome>());
    });

    test('an invented exercise is never saved', () async {
      app = await GenerationHarness.create(
        replies: List.filled(
          3,
          _A.workout([
            _A.exercise(1, 999999, [_A.set(1, kilograms: 24)]),
          ]),
        ),
      );
      expect(await app.run(GenerationHarness.today()), isA<AiInvalidOutcome>());
      expect(await app.drafts.save(), isNull);
      expect(await app.storedRows(), 0);
    });

    test('a repaired answer is reviewed and marked as repaired', () async {
      app = await GenerationHarness.create(
        replies: [
          _A.workout([
            _A.exercise(1, 999999, [_A.set(1, kilograms: 24)]),
          ]),
          _A.workout([
            _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
          ]),
        ],
      );
      await app.run(GenerationHarness.today());
      expect(app.workoutDraft.provenance.wasRepaired, isTrue);
    });
  });

  group('nothing is stored', () {
    final good = _A.workout([
      _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
    ]);

    test('before the user saves, or after a discard', () async {
      app = await GenerationHarness.create(replies: [good]);
      await app.run(GenerationHarness.today());
      expect(await app.storedRows(), 0);
      app.drafts.discard();
      expect(await app.drafts.save(), isNull);
      expect(await app.storedRows(), 0);
      expect(app.operation.phase, AiOperationPhase.idle);
    });

    test('after a provider failure, and an earlier draft survives', () async {
      app = await GenerationHarness.create(
        scripted: [
          FakeAiReply(good),
          const FakeAiReply.error(AiErrorCode.apiKeyInvalid),
        ],
      );
      await app.run(GenerationHarness.today());
      final first = app.workoutDraft;
      await app.run(GenerationHarness.today());
      expect(app.operation.phase, AiOperationPhase.failedNonRetryable);
      expect(app.workoutDraft, same(first));
      expect(await app.storedRows(), 0);
    });

    for (final (name, table, isProgramme) in const [
      ('workout', 'saved_workout_exercise_sets', false),
      ('program', 'program_exercise_sets', true),
    ]) {
      test('when saving a $name fails halfway', () async {
        app = await GenerationHarness.create(
          replies: [
            isProgramme
                ? _A.programme([
                    _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
                  ])
                : good,
          ],
        );
        await app.run(
          isProgramme
              ? GenerationHarness.programme()
              : GenerationHarness.today(),
        );
        await app.db.customStatement(
          'CREATE TRIGGER fail_save BEFORE INSERT ON $table '
          "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
        );
        expect(await app.drafts.save(activate: isProgramme), isNull);
        expect(app.draftState.error, GeneratedDraftError.saveFailed);
        expect(app.draftState.draft, isNotNull);
        expect(await app.storedRows(), 0);

        await app.db.customStatement('DROP TRIGGER fail_save');
        expect(await app.drafts.save(activate: isProgramme), isNotNull);
      });
    }

    test('saving twice stores one copy', () async {
      app = await GenerationHarness.create(replies: [good]);
      await app.run(GenerationHarness.today());
      final ids = await Future.wait([app.drafts.save(), app.drafts.save()]);
      expect(ids.nonNulls, hasLength(1));
      expect(await app.db.select(app.db.savedWorkouts).get(), hasLength(1));
    });
  });

  test('activating a program replaces the active one', () async {
    final answer = _A.programme([
      _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
    ]);
    app = await GenerationHarness.create(replies: [answer, answer]);
    await app.run(GenerationHarness.programme());
    final first = await app.drafts.save(activate: true);
    await app.run(GenerationHarness.programme());
    final second = await app.drafts.save(activate: true);
    final active = (await app.db.select(app.db.programs).get())
        .where((program) => program.active)
        .map((program) => program.id);
    expect(active, [second]);
    expect(first, isNot(second));
  });

  test(
    'a warm-up in another unit than its working sets is sent back',
    () async {
      app = await GenerationHarness.create(
        replies: [
          for (var i = 0; i < 2; i++)
            _A.workout([
              _A.exercise(1, 101, [
                _A.set(1, type: 'warmup', kilograms: 90),
                _A.set(2, percent: 50),
              ]),
            ]),
        ],
      );
      final outcome = await app.run(GenerationHarness.today());
      expect(outcome, isNot(isA<AiReviewOutcome>()));
      expect(app.provider.requests, hasLength(2));
      expect(app.draftState.draft, isNull);
      expect(await app.storedRows(), 0);
    },
  );

  test('swap suggestions respect injuries, equipment and avoided', () async {
    Future<List<int>> choices({
      List<String> injuries = const [],
      List<int> substituted = const [],
      Set<EquipmentTag> equipment = GenerationHarness.everyday,
      int id = 104,
    }) async {
      app = await GenerationHarness.create(
        injuries: injuries,
        substituted: substituted,
      );
      final items = await app.container.read(
        DraftSwapChoices.provider((
          exerciseId: id,
          equipment: equipment,
        )).future,
      );
      return [for (final item in items) item.id];
    }

    expect(await choices(), [107]);
    await app.dispose();
    expect(await choices(injuries: const ['Sore knee']), isEmpty);
    await app.dispose();
    expect(await choices(substituted: const [107]), isEmpty);
    await app.dispose();
    expect(await choices(id: 103), unorderedEquals([101, 109]));
    await app.dispose();
    expect(await choices(id: 103, equipment: const {}), isEmpty);
  });

  test('a single workout keeps its strength + hypertrophy label', () async {
    app = await GenerationHarness.create(
      replies: [
        _A.workout([
          _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
        ], style: 'strength_hypertrophy'),
      ],
    );
    await app.run(GenerationHarness.today());
    final id = (await app.drafts.save())!;
    final read = app.container.read;
    await read(AppProviders.saveWorkoutDraftUseCaseProvider).save(
      WorkoutBuilderSaveRequest(
        draft: (await read(
          AppProviders.loadWorkoutDraftUseCaseProvider,
        ).loadForEdit(id)).copyWith(name: 'Renamed'),
      ),
    );
    final item = (await read(
      AppProviders.listSavedWorkoutsUseCaseProvider,
    ).execute()).single;
    expect(item.name, 'Renamed');
    expect(item.trainingStyle, 'strength_hypertrophy');
  });

  test('editing later in the builder keeps the AI details', () async {
    final row = [
      _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
    ];
    app = await GenerationHarness.create(
      replies: [_A.workout(row), _A.programme(row)],
    );
    final read = app.container.read;
    await app.run(GenerationHarness.today());
    final workoutId = (await app.drafts.save())!;
    await app.run(GenerationHarness.programme());
    final programId = (await app.drafts.save())!;
    final workout = (await app.db.select(app.db.savedWorkouts).get()).single;
    final program = (await app.db.select(app.db.programs).get()).single;

    await read(AppProviders.saveWorkoutDraftUseCaseProvider).save(
      WorkoutBuilderSaveRequest(
        draft: (await read(
          AppProviders.loadWorkoutDraftUseCaseProvider,
        ).loadForEdit(workoutId)).copyWith(name: 'Renamed'),
      ),
    );
    await read(AppProviders.saveProgrammeBuilderDraftUseCaseProvider).save(
      (await read(
        AppProviders.loadProgrammeBuilderDraftUseCaseProvider,
      ).loadForEdit(programId)).copyWith(name: 'Renamed'),
    );

    final edited = (await app.db.select(app.db.savedWorkouts).get()).single;
    expect(edited.name, 'Renamed');
    expect(edited.source, 'ai_generated');
    expect(workout.aiGenerationSnapshotId, isNotNull);
    expect(edited.aiGenerationSnapshotId, workout.aiGenerationSnapshotId);
    final after = (await app.db.select(app.db.programs).get()).single;
    expect(after.name, 'Renamed');
    expect(after.source, 'ai_generated');
    expect(program.progressionRulesJson, isNotNull);
    expect(after.progressionRulesJson, program.progressionRulesJson);
    expect(after.aiGenerationSnapshotId, program.aiGenerationSnapshotId);
  });

  test('stored run records hold no prompt, answer or note text', () async {
    app = await GenerationHarness.create(
      injuries: const [PrivacySentinelValues.fakeInjuryNote],
      notes: PrivacySentinelValues.fakeProfileNote,
      replies: [
        _A.workout([
          _A.exercise(1, 102, [_A.set(1, kilograms: 24)]),
        ]),
      ],
    );
    await app.run(
      GenerationHarness.today(note: PrivacySentinelValues.fakeSourceExcerpt),
    );
    await app.drafts.save();
    // The note is part of the request the user agreed to send.
    expect(sentText(), contains(PrivacySentinelValues.fakeSourceExcerpt));
    final stored = [
      ...await app.db.select(app.db.aiGenerationSnapshots).get(),
      ...await app.db.select(app.db.savedWorkouts).get(),
      ...await app.db.select(app.db.savedWorkoutExercises).get(),
    ].join('\n');
    for (final secret in [
      PrivacySentinelValues.fakeInjuryNote,
      PrivacySentinelValues.fakeProfileNote,
      PrivacySentinelValues.fakeSourceExcerpt,
      'session_intent',
    ]) {
      expect(stored, isNot(contains(secret)));
    }
  });
}
