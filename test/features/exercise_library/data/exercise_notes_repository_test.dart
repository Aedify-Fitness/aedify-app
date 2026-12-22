import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/features/exercise_library/application/similar_exercises_provider.dart';
import 'package:aedify/features/exercise_library/data/exercise_notes_repository.dart';
import 'package:aedify/features/exercise_library/data/exercise_repository.dart';
import 'package:aedify/features/exercise_library/domain/exercise_list_item.dart';
import 'package:aedify/shared/domain/equipment_tag.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DriftExerciseNotesRepository', () {
    late AppDatabase db;
    late DriftExerciseNotesRepository notes;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      notes = DriftExerciseNotesRepository(db);
      final now = DateTime(2026, 12, 20);
      await db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: const Value(4),
              source: 'musclewiki',
              name: 'Bench press',
              nameNormalized: 'bench press',
              primaryMusclesJson: '["Chest"]',
              muscleGroupsJson: '["Chest"]',
              modality: 'strength',
              gripsJson: '[]',
              stepsJson: '[]',
              createdAt: now,
              updatedAt: now,
            ),
          );
    });

    tearDown(() => db.close());

    test(
      'saves trimmed notes, shows them in detail, and clears blanks',
      () async {
        expect(await notes.getNotes(4), isNull);

        await notes.saveNotes(exerciseId: 4, notes: '  Seat on 4  ');
        expect(await notes.getNotes(4), 'Seat on 4');
        final detail = await DriftExerciseRepository(
          database: db,
        ).getExerciseDetail(4);
        expect(detail!.userNotes, 'Seat on 4');

        await notes.saveNotes(exerciseId: 4, notes: '   ');
        expect(await notes.getNotes(4), isNull);
      },
    );
  });

  group('SimilarExercises.rank', () {
    ExerciseListItem item(
      int id,
      String name,
      EquipmentTag? equipment, [
      ExerciseModality modality = ExerciseModality.strength,
    ]) => ExerciseListItem(
      id: id,
      name: name,
      difficulty: null,
      muscleGroups: const {},
      modality: modality,
      equipment: equipment,
      isFavorite: false,
      isSubstitutedOut: false,
      isCustom: false,
    );

    test('same equipment, then same modality, then name; capped', () {
      final ranked = SimilarExercises.rank(
        [
          item(1, 'Zed press', EquipmentTag.dumbbell),
          item(
            2,
            'Band press',
            EquipmentTag.bands,
            ExerciseModality.flexibility,
          ),
          item(3, 'Bar press', EquipmentTag.barbell),
          item(4, 'Alpha press', EquipmentTag.dumbbell),
        ],
        equipmentMatch: (i) => i.equipment == EquipmentTag.barbell,
        modalityMatch: (i) => i.modality == ExerciseModality.strength,
      );
      expect(ranked.map((i) => i.id), [3, 4, 1, 2]);

      final many = SimilarExercises.rank(
        [for (var i = 0; i < 30; i++) item(i, 'Ex $i', null)],
        equipmentMatch: (_) => false,
        modalityMatch: (_) => true,
      );
      expect(many, hasLength(SimilarExercises.limit));
    });
  });
}
