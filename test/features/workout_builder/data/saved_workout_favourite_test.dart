import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/workout_builder/domain/saved_workout_draft.dart';
import 'package:aedify/shared/domain/creation_method.dart';
import 'package:aedify/shared/domain/saved_workout_status.dart';
import 'package:aedify/shared/domain/workout_source.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

SavedWorkoutDraft _draft(String name) => SavedWorkoutDraft(
  id: 'upper',
  name: name,
  source: WorkoutSource.manual,
  creationMethod: CreationMethod.manual,
  status: SavedWorkoutStatus.active,
  goalTags: const {},
  equipment: const {},
  exercises: const [],
);

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [AppProviders.appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('favourite survives editing and saving the workout again', () async {
    final repo = container.read(AppProviders.savedWorkoutRepositoryProvider);
    await repo.saveSavedWorkout(_draft('Upper A'));
    await repo.setSavedWorkoutFavorite('upper', isFavorite: true);

    await repo.saveSavedWorkout(_draft('Upper A v2'));

    final saved = await repo.getSavedWorkout('upper');
    expect(saved!.savedWorkout.name, 'Upper A v2');
    expect(saved.savedWorkout.isFavorite, isTrue);

    await repo.setSavedWorkoutFavorite('upper', isFavorite: false);
    expect(
      (await repo.getSavedWorkout('upper'))!.savedWorkout.isFavorite,
      isFalse,
    );
  });

  test('restore moves an archived workout back to active', () async {
    final repo = container.read(AppProviders.savedWorkoutRepositoryProvider);
    await repo.saveSavedWorkout(_draft('Upper A'));
    await repo.archiveSavedWorkout('upper');
    expect(
      (await repo.getSavedWorkout('upper'))!.savedWorkout.status,
      'archived',
    );

    await repo.restoreSavedWorkout('upper');

    final restored = (await repo.getSavedWorkout('upper'))!.savedWorkout;
    expect(restored.status, 'active');
    expect(restored.archivedAt, isNull);
  });
}
