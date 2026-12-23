import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/tables/exercises.dart';

part 'exercise_dao.g.dart';

@DriftAccessor(tables: [Exercises])
class ExerciseDao extends DatabaseAccessor<AppDatabase>
    with _$ExerciseDaoMixin {
  ExerciseDao(super.db);

  Future<List<Exercise>> getAllExercises() => select(exercises).get();

  Future<Exercise?> getExerciseById(int id) =>
      (select(exercises)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Map<int, String>> getModalityByIds(List<int> ids) async {
    if (ids.isEmpty) return {};
    final rows = await (select(exercises)..where((t) => t.id.isIn(ids))).get();
    return {for (final r in rows) r.id: r.modality};
  }

  /// Bodymap muscle-group labels (e.g. `Chest`) for each exercise id.
  Future<Map<int, List<String>>> getMuscleGroupsByIds(List<int> ids) async {
    if (ids.isEmpty) return {};
    final rows = await (select(exercises)..where((t) => t.id.isIn(ids))).get();
    return {for (final r in rows) r.id: _decodeLabels(r.muscleGroupsJson)};
  }

  static List<String> _decodeLabels(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List) return const [];
      return decoded.whereType<String>().toList();
    } catch (_) {
      return const [];
    }
  }

  /// Exercises matching every given filter. Each list matches any of its
  /// values; an empty list does not filter.
  Future<List<Exercise>> searchExercises({
    String? query,
    String? muscleGroup,
    List<String> muscleGroups = const [],
    List<String> equipment = const [],
    List<String> difficulties = const [],
    List<String> mechanics = const [],
    String? modality,
    bool favoritesOnly = false,
    bool excludeSubstituted = false,
    bool customOnly = false,
  }) async {
    var q = select(exercises);

    if (query != null && query.isNotEmpty) {
      q.where((t) => t.name.like('%$query%'));
    }

    if (difficulties.isNotEmpty) {
      q.where((t) => t.difficulty.isIn(difficulties));
    }

    if (equipment.isNotEmpty) {
      q.where((t) => t.equipment.isIn(equipment));
    }

    if (mechanics.isNotEmpty) {
      q.where((t) => t.mechanic.lower().isIn(mechanics));
    }

    if (modality != null) {
      q.where((t) => t.modality.equals(modality));
    }

    if (favoritesOnly) {
      q.where((t) => t.isFavorite.equals(true));
    }

    if (excludeSubstituted) {
      q.where((t) => t.isSubstitutedOut.equals(false));
    }

    if (customOnly) {
      q.where((t) => t.isCustom.equals(true));
    }

    final results = await q.get();
    final anyOf = {for (final group in muscleGroups) group.toLowerCase()};
    if (muscleGroup == null && anyOf.isEmpty) return results;

    return results.where((e) {
      final groups = {
        for (final group in _decodeJsonList(e.muscleGroupsJson))
          group.toLowerCase(),
      };
      return (muscleGroup == null ||
              groups.contains(muscleGroup.toLowerCase())) &&
          (anyOf.isEmpty || groups.any(anyOf.contains));
    }).toList();
  }

  /// Distinct stored equipment values, for the Filters sheet.
  Future<List<String>> distinctEquipment() async {
    final query = selectOnly(exercises, distinct: true)
      ..addColumns([exercises.equipment])
      ..where(exercises.equipment.isNotNull());
    final rows = await query.get();
    return [for (final row in rows) row.read(exercises.equipment)!];
  }

  Future<List<Exercise>> getSourceExercises() {
    return (select(exercises)..where((t) => t.isCustom.equals(false))).get();
  }

  Future<List<Exercise>> getCustomExercises() {
    return (select(exercises)..where((t) => t.isCustom.equals(true))).get();
  }

  Future<Exercise?> getCustomExerciseByUuid(String customExerciseUuid) {
    return (select(exercises)
          ..where((t) => t.customExerciseUuid.equals(customExerciseUuid)))
        .getSingleOrNull();
  }

  Future<int> getLowestExerciseId() async {
    final rows =
        await (select(exercises)..orderBy([
              (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
            ]))
            .get();
    if (rows.isEmpty) return 0;
    return rows.first.id;
  }

  Future<void> insertCustomExercise(ExercisesCompanion entry) async {
    await into(exercises).insert(entry);
  }

  Future<void> updateCustomExercise(ExercisesCompanion entry) async {
    final id = entry.id.value;
    await (update(exercises)..where((t) => t.id.equals(id))).write(entry);
  }

  /// Managed paths of every stored custom exercise demo photo or video.
  Future<Set<String>> getDemoMediaPaths() async {
    final query = selectOnly(exercises)
      ..addColumns([exercises.demoMediaPath])
      ..where(exercises.demoMediaPath.isNotNull());
    final rows = await query.get();
    return {
      for (final row in rows)
        if (row.read(exercises.demoMediaPath) case final String path) path,
    };
  }

  Future<void> deleteCustomExerciseById(int id) async {
    await (delete(exercises)..where((t) => t.id.equals(id))).go();
  }

  Future<void> setFavorite({
    required int exerciseId,
    required bool isFavorite,
  }) async {
    await (update(exercises)..where((t) => t.id.equals(exerciseId))).write(
      ExercisesCompanion(
        isFavorite: Value(isFavorite),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setSubstitutedOut({
    required int exerciseId,
    required bool isSubstitutedOut,
  }) async {
    await (update(exercises)..where((t) => t.id.equals(exerciseId))).write(
      ExercisesCompanion(
        isSubstitutedOut: Value(isSubstitutedOut),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Stores the user's private note for one exercise; null clears it.
  Future<void> setUserNotes({
    required int exerciseId,
    required String? userNotes,
  }) async {
    await (update(exercises)..where((t) => t.id.equals(exerciseId))).write(
      ExercisesCompanion(
        userNotes: Value(userNotes),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String?> getUserNotes(int exerciseId) async {
    final row = await getExerciseById(exerciseId);
    return row?.userNotes;
  }

  Future<
    Map<int, ({bool isFavorite, bool isSubstitutedOut, String? userNotes})>
  >
  getUserStateByExerciseIds(List<int> ids) async {
    final rows = await (select(exercises)..where((t) => t.id.isIn(ids))).get();
    final map =
        <int, ({bool isFavorite, bool isSubstitutedOut, String? userNotes})>{};
    for (final row in rows) {
      map[row.id] = (
        isFavorite: row.isFavorite,
        isSubstitutedOut: row.isSubstitutedOut,
        userNotes: row.userNotes,
      );
    }
    return map;
  }

  Future<List<Exercise>> getExercisesForCandidateEngine({
    bool includeCustomExercises = true,
  }) {
    var q = select(exercises)..where((t) => t.deletedAt.isNull());
    if (!includeCustomExercises) {
      q.where((t) => t.isCustom.equals(false));
    }
    return q.get();
  }

  Future<void> deleteSourceExercises() async {
    await (delete(exercises)..where((t) => t.isCustom.equals(false))).go();
  }

  Future<void> insertExercisesBulk(List<ExercisesCompanion> entries) =>
      batch((batch) => batch.insertAllOnConflictUpdate(exercises, entries));

  Future<void> restoreUserState(
    Map<int, ({bool isFavorite, bool isSubstitutedOut, String? userNotes})>
    state,
  ) async {
    final now = DateTime.now();
    for (final entry in state.entries) {
      await (update(exercises)..where((t) => t.id.equals(entry.key))).write(
        const ExercisesCompanion(
          isFavorite: Value(true),
          isSubstitutedOut: Value(true),
          userNotes: Value(null),
        ).copyWith(
          isFavorite: Value(entry.value.isFavorite),
          isSubstitutedOut: Value(entry.value.isSubstitutedOut),
          userNotes: Value(entry.value.userNotes),
          updatedAt: Value(now),
        ),
      );
    }
  }

  List<String> _decodeJsonList(String json) {
    try {
      return (jsonDecode(json) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }
}
