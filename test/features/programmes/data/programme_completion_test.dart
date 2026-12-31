import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/workout_session_dao.dart';
import 'package:aedify/features/programmes/application/load_programme_builder_draft_use_case.dart';
import 'package:aedify/features/programmes/application/save_programme_builder_draft_use_case.dart';
import 'package:aedify/features/programmes/application/today_workout_resolver.dart';
import 'package:aedify/features/programmes/data/programme_repository.dart';
import 'package:aedify/features/programmes/domain/programme_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';
import 'package:aedify/features/programmes/domain/programme_workout_template_draft.dart';
import 'package:aedify/features/programmes/domain/set_prescription_draft.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:aedify/shared/domain/set_type.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late ProgrammeRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [AppProviders.appDatabaseProvider.overrideWithValue(db)],
    );
    repository = container.read(AppProviders.programmeRepositoryProvider);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// Two weeks, two workouts a week, one superset of two exercises.
  Future<void> save(String id, {bool active = true}) =>
      repository.saveProgramme(
        ProgrammeDraft(
          id: id,
          name: 'Base',
          source: WorkoutSource.manual,
          creationMethod: CreationMethod.manual,
          status: active ? ProgramStatus.active : ProgramStatus.inactive,
          active: active,
          goalTags: const {},
          equipment: const {},
          weeksTotal: 2,
          daysPerWeek: 2,
          weekSlotDayIndices: const [
            [0, 3],
            [0, 3],
          ],
          weekSlotTemplateIds: [
            ['$id-push', '$id-push'],
            ['$id-push', '$id-push'],
          ],
          templates: [
            ProgrammeWorkoutTemplateDraft(
              id: '$id-push',
              templateKey: 'push',
              name: 'Push',
              sortOrder: 0,
              exercises: [
                for (var i = 0; i < 2; i++)
                  ProgrammeExerciseDraft(
                    id: '$id-exercise-$i',
                    exerciseId: i + 1,
                    sortOrder: i,
                    supersetGroupId: '$id-pair',
                    supersetOrder: i,
                    sets: [
                      SetPrescriptionDraft(
                        id: '$id-set-$i',
                        setIndex: 0,
                        setType: SetType.working,
                        prescribedRepsExact: 8,
                        prescribedWeightKg: 40,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      );

  Future<void> completeWorkout(ProgramWorkout workout, DateTime at) => db
      .into(db.workoutSessions)
      .insert(
        WorkoutSessionsCompanion.insert(
          id: 'session-${workout.id}',
          source: 'program',
          programId: Value(workout.programId),
          programWorkoutId: Value(workout.id),
          name: workout.name,
          status: 'completed',
          startedAt: at,
          completedAt: Value(at),
          createdAt: at,
          updatedAt: at,
        ),
      );

  Future<TodayWorkoutResolution> resolve(String id, DateTime now) async =>
      TodayWorkoutResolver(
        sessionDao: WorkoutSessionDao(db),
      ).resolve(aggregate: (await repository.getProgramme(id))!, now: now);

  final monday = DateTime(2027, 1, 4);

  test('the final scheduled workout finishes a programme', () async {
    await save('a');
    final workouts = (await repository.getProgramme('a'))!.workouts
      ..sort((a, b) => a.occurrenceRef.compareTo(b.occurrenceRef));
    expect((await resolve('a', monday)).isFinished, isFalse);
    await completeWorkout(workouts.first, monday);
    expect((await resolve('a', monday)).isFinished, isFalse);
    // Earlier workouts may be missed; the last day decides.
    await completeWorkout(workouts.last, monday);
    expect((await resolve('a', monday)).isFinished, isTrue);
  });

  test('completing keeps the options on Home until they are closed', () async {
    await save('a');
    await repository.completeProgramme('a', keepOnHome: true);
    var program = (await repository.getProgramme('a'))!.program;
    expect(program.status, ProgramStatus.completed.dbValue);
    expect(program.active, isTrue);
    await repository.completeProgramme('a');
    program = (await repository.getProgramme('a'))!.program;
    expect(program.status, ProgramStatus.completed.dbValue);
    expect(program.active, isFalse);
  });

  test('completing an inactive programme never makes it active', () async {
    await save('a', active: false);
    await repository.completeProgramme('a', keepOnHome: true);
    final program = (await repository.getProgramme('a'))!.program;
    expect(program.active, isFalse);
    expect(program.status, ProgramStatus.completed.dbValue);
  });

  test('activating another programme keeps the completed label', () async {
    await save('a');
    await save('b', active: false);
    await repository.completeProgramme('a', keepOnHome: true);
    await repository.activateProgramme('b');
    final programs = {
      for (final item in await repository.listProgrammes())
        item.program.id: (item.program.status, item.program.active),
    };
    expect(programs, {
      'a': (ProgramStatus.completed.dbValue, false),
      'b': (ProgramStatus.active.dbValue, true),
    });
  });

  test('repeating copies everything and leaves the original alone', () async {
    await save('a');
    final before = (await repository.getProgramme('a'))!;
    await completeWorkout(before.workouts.last, monday);
    await (db.update(db.programWorkouts)
          ..where((t) => t.id.equals(before.workouts.first.id)))
        .write(const ProgramWorkoutsCompanion(status: Value('skipped')));
    // A week-specific change, such as a deload load.
    await (db.update(
      db.programExerciseSets,
    )..where((t) => t.id.equals(before.sets.last.id))).write(
      const ProgramExerciseSetsCompanion(prescribedWeightKg: Value(30)),
    );

    final id = await repository.repeatProgramme(
      'a',
      startDate: DateTime(2027, 1, 11),
    );

    final copy = (await repository.getProgramme(id))!;
    final original = (await repository.getProgramme('a'))!;
    expect(copy.program.name, 'Base');
    expect(copy.program.active, isTrue);
    expect(copy.program.status, ProgramStatus.active.dbValue);
    expect(copy.program.startDateLocal, '2027-01-11');
    expect(original.program.status, ProgramStatus.completed.dbValue);
    expect(original.program.active, isFalse);
    expect(copy.weeks, hasLength(2));
    expect(copy.workouts.map((w) => w.status).toSet(), {'planned'});
    expect(copy.workouts, hasLength(4));
    expect(copy.exercises, hasLength(8));
    expect(copy.sets.map((s) => s.prescribedWeightKg).toList()..sort(), [
      30.0,
      for (var i = 0; i < 7; i++) 40.0,
    ]);
    expect(copy.templates.single.id, isNot(original.templates.single.id));
    expect(original.templates, hasLength(1));
    final sessions = await db.select(db.workoutSessions).get();
    expect(sessions.single.programId, 'a');

    // It waits for its start date, then begins with the first workout.
    final waiting = await resolve(id, DateTime(2027, 1, 8));
    expect(waiting.todayWorkoutId, isNull);
    expect(waiting.startsOn, DateTime(2027, 1, 11));
    expect(waiting.isFinished, isFalse);
    final started = await resolve(id, DateTime(2027, 1, 11));
    expect(started.startsOn, isNull);
    expect(started.todayWorkoutId, isNotNull);
  });

  test('saving a duplicate leaves the original its templates', () async {
    await save('a');
    final load = LoadProgrammeBuilderDraftUseCase(
      programmeRepository: repository,
    );
    final duplicate = await load.loadDuplicate('a');
    await SaveProgrammeBuilderDraftUseCase(
      programmeRepository: repository,
    ).save(duplicate);

    for (final id in ['a', duplicate.id]) {
      final programme = (await repository.getProgramme(id))!;
      expect(programme.templates, hasLength(1), reason: id);
      expect(programme.workouts, hasLength(4), reason: id);
      expect(programme.exercises, hasLength(8), reason: id);
      expect(
        await repository.getTemplateExercises(programme.templates.single.id),
        hasLength(2),
        reason: id,
      );
      expect(
        programme.exercises.map((e) => e.supersetGroupId).toSet(),
        hasLength(isPositive),
        reason: id,
      );
    }
  });

  test('repeat starts on the next Monday', () async {
    await save('a');
    final controller = container.read(
      AppProviders.programmeLibraryControllerProvider.notifier,
    );
    for (final (today, start) in [
      (DateTime(2026, 12, 31), '2027-01-04'),
      (DateTime(2027, 1, 4), '2027-01-11'),
      (DateTime(2027, 1, 10), '2027-01-11'),
    ]) {
      expect(await controller.repeatProgramme('a', now: today), isTrue);
      final active = (await repository.listProgrammes(activeOnly: true)).single;
      expect(active.program.startDateLocal, start, reason: '$today');
    }
    expect(await controller.repeatProgramme('missing'), isFalse);
  });
}
