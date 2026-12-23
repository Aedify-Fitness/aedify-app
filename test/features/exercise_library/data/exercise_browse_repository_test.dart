import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/bodymap/domain/bodymap_bucket.dart';
import 'package:aedify/features/exercise_library/data/exercise_browse_repository.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_seed.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_logging_type.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late DriftExerciseBrowseRepository repository;
  final now = DateTime(2026, 12, 23, 12);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [AppProviders.appDatabaseProvider.overrideWithValue(db)],
    );
    repository = DriftExerciseBrowseRepository(db);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<int> exercise(String name, {EquipmentTag? equipment}) => container
      .read(AppProviders.exerciseRepositoryProvider)
      .createCustomExercise(
        CustomExerciseSeed(
          name: name,
          muscleGroups: const {BodymapBucket.chest},
          modality: ExerciseModality.strength,
          loggingType: ExerciseLoggingType.repsWeight,
          equipment: equipment,
          steps: const [],
        ),
      );

  Future<void> log(
    String id,
    int exerciseId,
    DateTime at, {
    String status = 'completed',
    bool completed = true,
    bool skipped = false,
  }) async {
    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            source: 'standalone',
            name: 'Workout',
            startedAt: at,
            status: status,
            createdAt: at,
            updatedAt: at,
          ),
        );
    await db
        .into(db.workoutSessionExercises)
        .insert(
          WorkoutSessionExercisesCompanion.insert(
            id: 'member-$id',
            workoutSessionId: id,
            exerciseId: exerciseId,
            exerciseNameSnapshot: 'Exercise',
            sortOrder: 0,
          ),
        );
    await db
        .into(db.setLogs)
        .insert(
          SetLogsCompanion.insert(
            id: 'set-$id',
            workoutSessionExerciseId: 'member-$id',
            exerciseId: exerciseId,
            performedAt: at,
            setIndex: 0,
            createdAt: at,
            updatedAt: at,
            completed: Value(completed),
            skipped: Value(skipped),
          ),
        );
  }

  test(
    'recent lists exercises from completed workouts, newest first',
    () async {
      final bench = await exercise('Bench');
      final row = await exercise('Row');
      final squat = await exercise('Squat');
      final curl = await exercise('Curl');
      final press = await exercise('Press');
      final dip = await exercise('Dip');
      final since = now.subtract(const Duration(days: 30));

      await log('a', bench, now.subtract(const Duration(days: 5)));
      await log('b', row, now.subtract(const Duration(days: 1)));
      await log('c', bench, now.subtract(const Duration(days: 2)));
      // Too old, unfinished workout, set not done, skipped set.
      await log('d', squat, now.subtract(const Duration(days: 31)));
      await log('e', curl, now, status: 'in_progress');
      await log('f', press, now, completed: false);
      await log('g', dip, now, skipped: true);

      expect(await repository.recentExerciseIds(since: since), [row, bench]);
    },
  );

  test('available equipment lists the types exercises use', () async {
    await exercise('Bench', equipment: EquipmentTag.barbell);
    await exercise('Swing', equipment: EquipmentTag.kettlebell);
    await exercise('Plank');

    final equipment = await repository.availableEquipment();
    expect(
      equipment,
      containsAll([EquipmentTag.barbell, EquipmentTag.kettlebell]),
    );
  });

  test('muscle overlap counts other muscles the matches work', () async {
    final repo = container.read(AppProviders.exerciseRepositoryProvider);
    Future<void> add(
      String name,
      Set<BodymapBucket> groups, [
      Set<BodymapBucket> secondary = const {},
    ]) => repo.createCustomExercise(
      CustomExerciseSeed(
        name: name,
        muscleGroups: groups,
        secondaryMuscleGroups: secondary,
        modality: ExerciseModality.strength,
        loggingType: ExerciseLoggingType.repsWeight,
        steps: const [],
      ),
    );
    await add('Press', {BodymapBucket.chest}, {BodymapBucket.triceps});
    await add('Dip', {BodymapBucket.chest, BodymapBucket.triceps});
    await add('Row', {BodymapBucket.back}, {BodymapBucket.biceps});
    await add('Squat', {BodymapBucket.quads});

    final overlap = await repository.muscleOverlap({
      BodymapBucket.chest,
      BodymapBucket.back,
    });
    expect(overlap.total, 3);
    expect(overlap.counts, {BodymapBucket.triceps: 2, BodymapBucket.biceps: 1});
    expect(overlap.common(share: 0.5), {BodymapBucket.triceps});
    expect(await repository.muscleOverlap(const {}), same(MuscleOverlap.empty));
  });
}
