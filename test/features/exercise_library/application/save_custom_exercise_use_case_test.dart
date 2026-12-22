import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/application/delete_custom_exercise_use_case.dart';
import 'package:aedify/features/exercise_library/application/save_custom_exercise_use_case.dart';
import 'package:aedify/features/exercise_library/data/custom_exercise_media_store.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_draft.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/features/exercise_library/domain/exercise_detail_view_data.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/shared/domain/exercise_mechanic.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeExerciseRepository implements ExerciseRepository {
  int createResult = 101;
  bool writeThrows = false;
  CustomExerciseDemoMedia? storedMedia;
  final deletedIds = <int>[];
  CustomExerciseSeed? lastCreatedSeed;
  int? lastUpdatedExerciseId;
  CustomExerciseSeed? lastUpdatedSeed;

  @override
  Future<int> createCustomExercise(CustomExerciseSeed seed) async {
    lastCreatedSeed = seed;
    if (writeThrows) throw StateError('write failed');
    return createResult;
  }

  @override
  Future<void> updateCustomExercise({
    required int exerciseId,
    required CustomExerciseSeed seed,
  }) async {
    lastUpdatedExerciseId = exerciseId;
    lastUpdatedSeed = seed;
    if (writeThrows) throw StateError('write failed');
  }

  @override
  Future<List<ExerciseListItem>> searchExercises(
    ExerciseFilterState filters,
  ) async => [];

  @override
  Future<ExerciseDetailViewData?> getExerciseDetail(int exerciseId) async =>
      null;

  @override
  Future<void> setFavorite({
    required int exerciseId,
    required bool isFavorite,
  }) async {}

  @override
  Future<void> setSubstitutedOut({
    required int exerciseId,
    required bool isSubstitutedOut,
  }) async {}

  @override
  Future<List<ExerciseListItem>> getCustomExercises() async => [];

  @override
  Future<ExerciseDetailViewData?> getCustomExerciseDetail(
    int exerciseId,
  ) async => storedMedia == null
      ? null
      : ExerciseDetailViewData(
          id: exerciseId,
          name: 'Stored',
          difficulty: null,
          primaryMuscles: const [],
          muscleGroups: const {},
          category: null,
          modality: ExerciseModality.strength,
          equipment: null,
          force: null,
          mechanic: null,
          grips: const [],
          steps: const [],
          videos: const [],
          isFavorite: false,
          isSubstitutedOut: false,
          isCustom: true,
          demoMedia: storedMedia,
        );

  @override
  Future<void> deleteCustomExercise(int exerciseId) async {
    deletedIds.add(exerciseId);
  }
}

class _FakeMediaStore implements CustomExerciseMediaStore {
  final imported = <String>[];
  final deleted = <String>[];
  int sweeps = 0;
  Object? importFailure;

  @override
  Future<String> importDemo({
    required String sourcePath,
    required DemoMediaType type,
  }) async {
    if (importFailure case final error?) throw error;
    imported.add(sourcePath);
    return 'media/custom_exercise_demos/copy-${imported.length}';
  }

  @override
  Future<void> deleteDemo(String managedPath) async => deleted.add(managedPath);

  @override
  Future<void> removeUnreferenced() async => sweeps++;
}

void main() {
  group('SaveCustomExerciseUseCase', () {
    late _FakeExerciseRepository repository;
    late SaveCustomExerciseUseCase useCase;

    setUp(() {
      repository = _FakeExerciseRepository();
      useCase = SaveCustomExerciseUseCase(exerciseRepository: repository);
    });

    test(
      'create calls repository.createCustomExercise and returns id',
      () async {
        const draft = CustomExerciseDraft(
          name: 'New Exercise',
          muscleGroups: {BodymapBucket.chest},
          modality: ExerciseModality.strength,
          steps: ['Step one'],
        );

        final id = await useCase.create(draft);

        expect(id, 101);
        expect(repository.lastCreatedSeed, isNotNull);
        expect(repository.lastCreatedSeed!.name, 'New Exercise');
      },
    );

    test('create converts draft to seed via toSeed', () async {
      const draft = CustomExerciseDraft(
        name: 'Push-up',
        muscleGroups: {BodymapBucket.chest, BodymapBucket.triceps},
        modality: ExerciseModality.strength,
        steps: ['Lower', 'Push'],
      );

      final seed = draft.toSeed();
      expect(seed.name, 'Push-up');
      expect(seed.muscleGroups, {BodymapBucket.chest, BodymapBucket.triceps});
      expect(seed.steps, ['Lower', 'Push']);
    });

    test(
      'update calls repository.updateCustomExercise with correct args',
      () async {
        const draft = CustomExerciseDraft(
          name: 'Updated Exercise',
          muscleGroups: {BodymapBucket.back},
          modality: ExerciseModality.strength,
        );

        await useCase.update(exerciseId: 42, draft: draft);

        expect(repository.lastUpdatedExerciseId, 42);
        expect(repository.lastUpdatedSeed, isNotNull);
        expect(repository.lastUpdatedSeed!.name, 'Updated Exercise');
      },
    );

    test('update passes seed with all draft fields', () async {
      const draft = CustomExerciseDraft(
        name: 'Full Exercise',
        muscleGroups: {BodymapBucket.shoulders, BodymapBucket.triceps},
        modality: ExerciseModality.strength,
        steps: ['Step A', 'Step B'],
      );

      await useCase.update(exerciseId: 7, draft: draft);

      final seed = repository.lastUpdatedSeed!;
      expect(seed.name, 'Full Exercise');
      expect(seed.muscleGroups, {
        BodymapBucket.shoulders,
        BodymapBucket.triceps,
      });
      expect(seed.modality, ExerciseModality.strength);
      expect(seed.steps, ['Step A', 'Step B']);
      expect(seed.equipment, isNull);
      expect(seed.difficulty, isNull);
    });
  });

  group('custom exercise demo media', () {
    late _FakeExerciseRepository repository;
    late _FakeMediaStore store;
    late SaveCustomExerciseUseCase useCase;

    const saved = CustomExerciseDemoMedia.saved(
      type: DemoMediaType.photo,
      savedPath: 'media/custom_exercise_demos/old.jpg',
    );
    const picked = CustomExerciseDemoMedia.pending(
      type: DemoMediaType.video,
      pendingSourcePath: '/picker/new.mp4',
    );
    CustomExerciseDraft draft({CustomExerciseDemoMedia? media}) =>
        CustomExerciseDraft(
          name: 'Landmine press',
          muscleGroups: const {BodymapBucket.shoulders},
          secondaryMuscleGroups: const {
            BodymapBucket.shoulders,
            BodymapBucket.chest,
          },
          modality: ExerciseModality.strength,
          mechanic: ExerciseMechanic.compound,
          isUnilateral: true,
          demoMedia: media,
        );

    setUp(() {
      repository = _FakeExerciseRepository();
      store = _FakeMediaStore();
      useCase = SaveCustomExerciseUseCase(
        exerciseRepository: repository,
        mediaStore: store,
      );
    });

    test('seed keeps new fields and never repeats a primary muscle', () {
      final seed = draft().toSeed();
      expect(seed.secondaryMuscleGroups, {BodymapBucket.chest});
      expect(seed.mechanic, ExerciseMechanic.compound);
      expect(seed.isUnilateral, isTrue);
      expect(seed.demoMedia, isNull);
      expect(draft(media: saved).toSeed().demoMedia, saved);
      // Pending media is only stored once the use case has copied it.
      expect(draft(media: picked).toSeed().demoMedia, isNull);
    });

    test('create copies picked media in and stores its managed path', () async {
      await useCase.create(draft(media: picked));
      await pumpEventQueue();
      expect(store.imported, ['/picker/new.mp4']);
      expect(
        repository.lastCreatedSeed!.demoMedia,
        const CustomExerciseDemoMedia.saved(
          type: DemoMediaType.video,
          savedPath: 'media/custom_exercise_demos/copy-1',
        ),
      );
      expect(store.deleted, isEmpty);
      expect(store.sweeps, 1);
    });

    test('a failed create removes the copied file', () async {
      repository.writeThrows = true;
      await expectLater(useCase.create(draft(media: picked)), throwsStateError);
      expect(store.deleted, ['media/custom_exercise_demos/copy-1']);
      expect(store.sweeps, 0);
    });

    test('a failed copy saves nothing', () async {
      store.importFailure = CustomExerciseMediaFailure.tooLarge;
      await expectLater(
        useCase.create(draft(media: picked)),
        throwsA(CustomExerciseMediaFailure.tooLarge),
      );
      expect(repository.lastCreatedSeed, isNull);
    });

    test('update replacing media deletes the old file after saving', () async {
      repository.storedMedia = saved;
      await useCase.update(exerciseId: 9, draft: draft(media: picked));
      await pumpEventQueue();
      expect(
        repository.lastUpdatedSeed!.demoMedia?.savedPath,
        'media/custom_exercise_demos/copy-1',
      );
      expect(store.deleted, ['media/custom_exercise_demos/old.jpg']);
    });

    test('update removing media deletes the old file', () async {
      repository.storedMedia = saved;
      await useCase.update(exerciseId: 9, draft: draft());
      await pumpEventQueue();
      expect(repository.lastUpdatedSeed!.demoMedia, isNull);
      expect(store.deleted, ['media/custom_exercise_demos/old.jpg']);
    });

    test('update keeping media leaves the file alone', () async {
      repository.storedMedia = saved;
      await useCase.update(exerciseId: 9, draft: draft(media: saved));
      await pumpEventQueue();
      expect(repository.lastUpdatedSeed!.demoMedia, saved);
      expect(store.imported, isEmpty);
      expect(store.deleted, isEmpty);
    });

    test(
      'a failed update keeps the old file and removes the new copy',
      () async {
        repository.storedMedia = saved;
        repository.writeThrows = true;
        await expectLater(
          useCase.update(exerciseId: 9, draft: draft(media: picked)),
          throwsStateError,
        );
        await pumpEventQueue();
        expect(store.deleted, ['media/custom_exercise_demos/copy-1']);
      },
    );

    test('delete removes the exercise, then its media', () async {
      repository.storedMedia = saved;
      await DeleteCustomExerciseUseCase(
        exerciseRepository: repository,
        mediaStore: store,
      ).delete(9);
      await pumpEventQueue();
      expect(repository.deletedIds, [9]);
      expect(store.deleted, ['media/custom_exercise_demos/old.jpg']);
    });
  });
}
