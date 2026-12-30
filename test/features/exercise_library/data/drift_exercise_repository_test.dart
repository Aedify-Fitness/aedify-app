import 'dart:convert';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';
import 'package:aedify/core/db/daos/exercise_video_dao.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_difficulty.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:aedify/shared/domain/exercise_video_angle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DriftExerciseRepository', () {
    late AppDatabase db;
    late ExerciseDao exerciseDao;
    late DriftExerciseRepository repository;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      exerciseDao = ExerciseDao(db);
      repository = DriftExerciseRepository(database: db);

      final now = DateTime.now();
      await exerciseDao.insertExercisesBulk([
        ExercisesCompanion(
          id: const Value(1),
          name: const Value('Bench Press'),
          nameNormalized: const Value('bench press'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(
            json.encode(['Pectoralis Major', 'Triceps']),
          ),
          muscleGroupsJson: Value(json.encode(['Chest', 'Triceps'])),
          modality: const Value('strength'),
          equipment: const Value('barbell'),
          difficulty: const Value('intermediate'),
          force: const Value('push'),
          mechanic: const Value('compound'),
          gripsJson: Value(json.encode(['barbell'])),
          stepsJson: Value(json.encode(['Step 1', 'Step 2'])),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
        ExercisesCompanion(
          id: const Value(2),
          name: const Value('Squat'),
          nameNormalized: const Value('squat'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(json.encode(['Quadriceps', 'Glutes'])),
          muscleGroupsJson: Value(json.encode(['Quads', 'Glutes'])),
          modality: const Value('strength'),
          equipment: const Value('barbell'),
          difficulty: const Value('beginner'),
          force: const Value('push'),
          mechanic: const Value('compound'),
          gripsJson: Value(json.encode(['barbell'])),
          stepsJson: Value(json.encode(['Step 1', 'Step 2', 'Step 3'])),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
        ExercisesCompanion(
          id: const Value(3),
          name: const Value('Bicep Curl'),
          nameNormalized: const Value('bicep curl'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(json.encode(['Biceps'])),
          muscleGroupsJson: Value(json.encode(['Biceps'])),
          modality: const Value('recovery'),
          equipment: const Value('dumbbell'),
          difficulty: const Value('beginner'),
          force: const Value('pull'),
          mechanic: const Value('isolation'),
          gripsJson: Value(json.encode(['dumbbell'])),
          stepsJson: Value(json.encode(['Step 1'])),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
        ExercisesCompanion(
          id: const Value(4),
          name: const Value('Push Up'),
          nameNormalized: const Value('push up'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(json.encode(['Pectoralis Major'])),
          muscleGroupsJson: Value(json.encode(['Chest', 'Triceps'])),
          modality: const Value('strength'),
          equipment: const Value('bodyweight'),
          difficulty: const Value('beginner'),
          force: const Value('push'),
          mechanic: const Value('compound'),
          gripsJson: Value(json.encode(['none'])),
          stepsJson: Value(json.encode(['Step 1', 'Step 2', 'Step 3'])),
          isFavorite: const Value(true),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      ]);
    });

    tearDown(() {
      db.close();
    });

    test('searches by name', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(searchQuery: 'bench'),
      );
      expect(results.length, 1);
      expect(results.first.name, 'Bench Press');
    });

    test('filters by muscle group', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(muscleGroup: BodymapBucket.chest),
      );
      expect(results.length, 2);
      expect(
        results.map((e) => e.name),
        containsAll(['Bench Press', 'Push Up']),
      );
    });

    test('body-map muscles match any of them', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(
          muscles: {BodymapBucket.biceps, BodymapBucket.glutes},
        ),
      );
      expect(
        results.map((e) => e.name),
        unorderedEquals(['Squat', 'Bicep Curl']),
      );

      final both = await repository.searchExercises(
        const ExerciseFilterState(
          muscleGroup: BodymapBucket.triceps,
          muscles: {BodymapBucket.chest, BodymapBucket.biceps},
        ),
      );
      expect(
        both.map((e) => e.name),
        unorderedEquals(['Bench Press', 'Push Up']),
      );
    });

    test('filters by equipment', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(equipment: {EquipmentTag.barbell}),
      );
      expect(results.length, 2);
      expect(results.map((e) => e.name), containsAll(['Bench Press', 'Squat']));
    });

    test('filters by difficulty', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(difficulties: {ExerciseDifficulty.beginner}),
      );
      expect(results.length, 3);
    });

    test('equipment and level choices match any chosen value', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(
          equipment: {EquipmentTag.dumbbell, EquipmentTag.bodyweight},
        ),
      );
      expect(
        results.map((e) => e.name),
        unorderedEquals(['Bicep Curl', 'Push Up']),
      );
      final levels = await repository.searchExercises(
        const ExerciseFilterState(
          difficulties: {
            ExerciseDifficulty.intermediate,
            ExerciseDifficulty.beginner,
          },
        ),
      );
      expect(levels.length, 4);
    });

    test('filters by mechanic', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(mechanics: {ExerciseMechanic.isolation}),
      );
      expect(results.map((e) => e.name), ['Bicep Curl']);
    });

    test('custom only shows exercises people made', () async {
      await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Zercher squat',
          muscleGroups: {BodymapBucket.quads},
          modality: ExerciseModality.strength,
          steps: [],
        ),
      );
      final results = await repository.searchExercises(
        const ExerciseFilterState(customOnly: true),
      );
      expect(results.map((e) => e.name), ['Zercher squat']);
    });

    test('filters by modality', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(modality: ExerciseModality.recovery),
      );
      expect(results.length, 1);
      expect(results.first.name, 'Bicep Curl');
    });

    test('filters favorites only', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(favoritesOnly: true),
      );
      expect(results.length, 1);
      expect(results.first.name, 'Push Up');
    });

    test('combined filters produce expected results', () async {
      final results = await repository.searchExercises(
        const ExerciseFilterState(
          searchQuery: 'bench',
          equipment: {EquipmentTag.barbell},
        ),
      );
      expect(results.length, 1);
      expect(results.first.name, 'Bench Press');
    });

    test('maps exercise detail including videos and steps', () async {
      final videoDao = ExerciseVideoDao(db);
      await videoDao.insertVideosBulk([
        ExerciseVideosCompanion(
          id: const Value('v1'),
          exerciseId: const Value(1),
          url: const Value('https://example.com/bench.mp4'),
          angle: const Value('front'),
          gender: const Value('male'),
          sortOrder: const Value(0),
          createdAt: Value(DateTime.now()),
        ),
      ]);

      final detail = await repository.getExerciseDetail(1);
      expect(detail, isNotNull);
      expect(detail!.name, 'Bench Press');
      expect(detail.primaryMuscles, contains('Pectoralis Major'));
      expect(detail.videos.length, 1);
      expect(detail.videos.first.angle, ExerciseVideoAngle.front);
      expect(detail.steps.length, 2);
      expect(detail.isCustom, isFalse);
    });

    test('returns null for missing exercise', () async {
      final detail = await repository.getExerciseDetail(999);
      expect(detail, isNull);
    });

    test('setFavorite and setSubstitutedOut', () async {
      await repository.setFavorite(exerciseId: 1, isFavorite: true);
      await repository.setSubstitutedOut(exerciseId: 1, isSubstitutedOut: true);

      final detail = await repository.getExerciseDetail(1);
      expect(detail!.isFavorite, isTrue);
      expect(detail.isSubstitutedOut, isTrue);
    });
  });

  group('DriftExerciseRepository custom exercises', () {
    late AppDatabase db;
    late ExerciseDao exerciseDao;
    late DriftExerciseRepository repository;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      exerciseDao = ExerciseDao(db);
      repository = DriftExerciseRepository(database: db);

      final now = DateTime.now();
      // Seed source exercises
      await exerciseDao.insertExercisesBulk([
        ExercisesCompanion(
          id: const Value(1),
          name: const Value('Bench Press'),
          nameNormalized: const Value('bench press'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(json.encode(['Chest'])),
          muscleGroupsJson: Value(json.encode(['Chest'])),
          modality: const Value('strength'),
          equipment: const Value('barbell'),
          difficulty: const Value('intermediate'),
          gripsJson: Value(json.encode(['barbell'])),
          stepsJson: Value(json.encode(['Step 1'])),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
        ExercisesCompanion(
          id: const Value(2),
          name: const Value('Squat'),
          nameNormalized: const Value('squat'),
          source: const Value('musclewiki'),
          primaryMusclesJson: Value(json.encode(['Quads'])),
          muscleGroupsJson: Value(json.encode(['Quads'])),
          modality: const Value('strength'),
          equipment: const Value('barbell'),
          difficulty: const Value('beginner'),
          gripsJson: Value(json.encode(['barbell'])),
          stepsJson: Value(json.encode(['Step 1', 'Step 2'])),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      ]);
    });

    tearDown(() {
      db.close();
    });

    test('createCustomExercise creates negative id custom exercise', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'My Custom Exercise',
          muscleGroups: {BodymapBucket.chest},
          modality: ExerciseModality.strength,
        ),
      );
      expect(id, isNegative);

      final detail = await repository.getCustomExerciseDetail(id);
      expect(detail, isNotNull);
      expect(detail!.name, 'My Custom Exercise');
      // The detail page shows its edit button only for custom exercises.
      expect((await repository.getExerciseDetail(id))!.isCustom, isTrue);
    });

    test('createCustomExercise stores uuid and source=custom', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Custom Curl',
          muscleGroups: {BodymapBucket.biceps},
          modality: ExerciseModality.recovery,
        ),
      );
      final customExercises = await repository.getCustomExercises();
      expect(customExercises.length, 1);
      expect(customExercises.first.name, 'Custom Curl');
      expect(customExercises.first.id, id);
    });

    test('custom exercise appears in list surface', () async {
      await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Custom Curl',
          muscleGroups: {BodymapBucket.biceps},
          modality: ExerciseModality.recovery,
        ),
      );

      // Custom exercises are returned by getCustomExercises
      final custom = await repository.getCustomExercises();
      expect(custom.length, 1);
      expect(custom.first.name, 'Custom Curl');

      // Custom exercise does not appear in standard search
      // (searchExercises does not filter by isCustom)
      final allFiltered = await repository.searchExercises(
        const ExerciseFilterState(),
      );
      // searchExercises returns ALL exercises including custom
      expect(allFiltered.length, 3);
    });

    test('custom exercise detail loads without videos', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Custom Exercise',
          muscleGroups: {BodymapBucket.core},
          modality: ExerciseModality.strength,
          equipment: EquipmentTag.bodyweight,
        ),
      );
      final detail = await repository.getCustomExerciseDetail(id);
      expect(detail, isNotNull);
      expect(detail!.videos, isEmpty);
      expect(detail.equipment, EquipmentTag.bodyweight);
    });

    test('updateCustomExercise updates mutable fields', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Old Name',
          muscleGroups: {BodymapBucket.chest},
          modality: ExerciseModality.strength,
          steps: ['Step 1'],
        ),
      );

      await repository.updateCustomExercise(
        exerciseId: id,
        seed: const CustomExerciseSeed(
          name: 'New Name',
          muscleGroups: {BodymapBucket.shoulders},
          modality: ExerciseModality.recovery,
          equipment: EquipmentTag.dumbbell,
          steps: ['Step 1', 'Step 2'],
        ),
      );

      final detail = await repository.getCustomExerciseDetail(id);
      expect(detail, isNotNull);
      expect(detail!.name, 'New Name');
      expect(detail.muscleGroups, contains(BodymapBucket.shoulders));
      expect(detail.modality, ExerciseModality.recovery);
      expect(detail.equipment, EquipmentTag.dumbbell);
      expect(detail.steps.length, 2);
    });

    test('deleteCustomExercise removes custom exercise', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'To Delete',
          muscleGroups: {BodymapBucket.back},
          modality: ExerciseModality.strength,
        ),
      );
      expect(await repository.getCustomExercises(), hasLength(1));

      await repository.deleteCustomExercise(id);
      expect(await repository.getCustomExercises(), isEmpty);
    });

    test('custom exercises coexist with firebase dataset exercises', () async {
      await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Custom A',
          muscleGroups: {BodymapBucket.chest},
          modality: ExerciseModality.strength,
        ),
      );
      await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Custom B',
          muscleGroups: {BodymapBucket.back},
          modality: ExerciseModality.recovery,
        ),
      );

      final allStandard = await repository.searchExercises(
        const ExerciseFilterState(),
      );
      final allCustom = await repository.getCustomExercises();

      expect(allStandard.length, 4); // 2 source + 2 custom
      expect(allCustom.length, 2);

      // Source exercises are unaffected
      final benchPress = await repository.getExerciseDetail(1);
      expect(benchPress, isNotNull);
      expect(benchPress!.name, 'Bench Press');
    });

    test('custom exercises store secondary muscles, mechanic, one side '
        'and demo media', () async {
      final id = await repository.createCustomExercise(
        const CustomExerciseSeed(
          name: 'Landmine press',
          muscleGroups: {BodymapBucket.shoulders},
          secondaryMuscleGroups: {BodymapBucket.triceps, BodymapBucket.chest},
          modality: ExerciseModality.strength,
          equipment: EquipmentTag.barbell,
          mechanic: ExerciseMechanic.compound,
          isUnilateral: true,
          demoMedia: CustomExerciseDemoMedia.saved(
            type: DemoMediaType.video,
            savedPath: 'media/custom_exercise_demos/a.mp4',
          ),
        ),
      );
      final detail = (await repository.getCustomExerciseDetail(id))!;
      expect(detail.isCustom, isTrue);
      expect(detail.muscleGroups, {BodymapBucket.shoulders});
      // Stored in body-map order.
      expect(detail.secondaryMuscles, ['Chest', 'Triceps']);
      expect(detail.mechanic, ExerciseMechanic.compound);
      expect(detail.isUnilateral, isTrue);
      expect(
        detail.demoMedia,
        const CustomExerciseDemoMedia.saved(
          type: DemoMediaType.video,
          savedPath: 'media/custom_exercise_demos/a.mp4',
        ),
      );
      expect(await exerciseDao.getDemoMediaPaths(), {
        'media/custom_exercise_demos/a.mp4',
      });

      await repository.updateCustomExercise(
        exerciseId: id,
        seed: const CustomExerciseSeed(
          name: 'Landmine press',
          muscleGroups: {BodymapBucket.shoulders},
          modality: ExerciseModality.strength,
          mechanic: ExerciseMechanic.isolation,
        ),
      );
      final updated = (await repository.getCustomExerciseDetail(id))!;
      expect(updated.secondaryMuscles, isEmpty);
      expect(updated.mechanic, ExerciseMechanic.isolation);
      expect(updated.isUnilateral, isFalse);
      expect(updated.demoMedia, isNull);
      expect(await exerciseDao.getDemoMediaPaths(), isEmpty);
    });

    test('library exercises have no secondary muscles or demo media', () async {
      final detail = (await repository.getExerciseDetail(1))!;
      expect(detail.secondaryMuscles, isEmpty);
      expect(detail.isUnilateral, isFalse);
      expect(detail.demoMedia, isNull);
    });
  });
}
