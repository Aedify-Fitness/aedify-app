import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/shared/domain/change_type.dart';
import 'package:aedify/shared/domain/program_status.dart';
import 'package:drift/drift.dart';

/// Copies a stored programme row by row under new ids, so week-specific
/// prescriptions such as deloads survive. Sessions already logged keep
/// pointing at the original.
class ProgrammeCopier {
  const ProgrammeCopier({
    required AppDatabase database,
    required String Function() newId,
  }) : _db = database,
       _newId = newId;

  final AppDatabase _db;
  final String Function() _newId;

  /// Must run inside a transaction. Workouts and weeks removed by past edits
  /// are left out; skipped workouts are planned again.
  Future<void> copy({
    required Program source,
    required String newProgramId,
    required String startDateLocal,
    required DateTime now,
  }) async {
    await _db
        .into(_db.programs)
        .insert(
          source.copyWith(
            id: newProgramId,
            status: ProgramStatus.inactive.dbValue,
            active: false,
            startDateLocal: Value(startDateLocal),
            endDateLocal: const Value(null),
            externalShareId: const Value(null),
            createdAt: now,
            updatedAt: now,
            archivedAt: const Value(null),
            deletedAt: const Value(null),
          ),
        );
    await _copyBlocks(source.id, newProgramId);
    final templates = await _copyTemplates(source.id, newProgramId, now);
    await _copySchedule(source, newProgramId, templates, now);
    await _db
        .into(_db.programRevisions)
        .insert(
          ProgramRevisionsCompanion.insert(
            id: _newId(),
            programId: newProgramId,
            revisionNumber: 1,
            changeType: ChangeType.created.dbValue,
            summary: 'Program repeated',
            createdAt: now,
          ),
        );
  }

  Future<void> _copyBlocks(String from, String to) async {
    final table = _db.programTrainingBlocks;
    final rows = await (_db.select(
      table,
    )..where((t) => t.programId.equals(from))).get();
    await _db.batch(
      (batch) => batch.insertAll(table, [
        for (final row in rows) row.copyWith(id: _newId(), programId: to),
      ]),
    );
  }

  Future<_TemplateIds> _copyTemplates(
    String from,
    String to,
    DateTime now,
  ) async {
    final ids = _TemplateIds();
    final templates = await (_db.select(
      _db.programWorkoutTemplates,
    )..where((t) => t.programId.equals(from))).get();
    for (final row in templates) {
      ids.templates[row.id] = _newId();
    }
    final exercises = await (_db.select(
      _db.programTemplateExercises,
    )..where((t) => t.workoutTemplateId.isIn(ids.templates.keys))).get();
    final groups = <String, String>{};
    for (final row in exercises) {
      ids.exercises[row.id] = _newId();
    }
    final sets = await (_db.select(
      _db.programTemplateExerciseSets,
    )..where((t) => t.templateExerciseId.isIn(ids.exercises.keys))).get();
    for (final row in sets) {
      ids.sets[row.id] = _newId();
    }
    await _db.batch((batch) {
      batch
        ..insertAll(_db.programWorkoutTemplates, [
          for (final row in templates)
            row.copyWith(
              id: ids.templates[row.id]!,
              programId: to,
              createdAt: now,
              updatedAt: now,
            ),
        ])
        ..insertAll(_db.programTemplateExercises, [
          for (final row in exercises)
            row.copyWith(
              id: ids.exercises[row.id]!,
              workoutTemplateId: ids.templates[row.workoutTemplateId]!,
              supersetGroupId: Value(_group(groups, row.supersetGroupId)),
              createdAt: now,
            ),
        ])
        ..insertAll(_db.programTemplateExerciseSets, [
          for (final row in sets)
            row.copyWith(
              id: ids.sets[row.id]!,
              templateExerciseId: ids.exercises[row.templateExerciseId]!,
              createdAt: now,
            ),
        ]);
    });
    return ids;
  }

  Future<void> _copySchedule(
    Program source,
    String to,
    _TemplateIds templates,
    DateTime now,
  ) async {
    final allWeeks = await (_db.select(
      _db.programWeeks,
    )..where((t) => t.programId.equals(source.id))).get();
    final limit = source.weeksTotal ?? allWeeks.length;
    final weeks = allWeeks.where((week) => week.weekNumber <= limit).toList();
    final weekIds = {for (final week in weeks) week.id: _newId()};
    final workouts =
        await (_db.select(_db.programWorkouts)..where(
              (t) =>
                  t.programId.equals(source.id) &
                  t.programWeekId.isIn(weekIds.keys) &
                  t.status.equals('removed').not(),
            ))
            .get();
    final workoutIds = {for (final row in workouts) row.id: _newId()};
    final exercises = await (_db.select(
      _db.programExercises,
    )..where((t) => t.programWorkoutId.isIn(workoutIds.keys))).get();
    final exerciseIds = {for (final row in exercises) row.id: _newId()};
    final sets = await (_db.select(
      _db.programExerciseSets,
    )..where((t) => t.programExerciseId.isIn(exerciseIds.keys))).get();
    final groups = <String, String>{};

    await _db.batch((batch) {
      batch
        ..insertAll(_db.programWeeks, [
          for (final row in weeks)
            row.copyWith(
              id: weekIds[row.id]!,
              programId: to,
              startsOnLocal: const Value(null),
            ),
        ])
        ..insertAll(_db.programWorkouts, [
          for (final row in workouts)
            row.copyWith(
              id: workoutIds[row.id]!,
              programId: to,
              programWeekId: Value(weekIds[row.programWeekId]),
              workoutTemplateId: Value(
                templates.templates[row.workoutTemplateId],
              ),
              scheduledDateLocal: const Value(null),
              status: 'planned',
              revisionId: const Value(null),
              createdAt: now,
              updatedAt: now,
            ),
        ])
        ..insertAll(_db.programExercises, [
          for (final row in exercises)
            row.copyWith(
              id: exerciseIds[row.id]!,
              programWorkoutId: workoutIds[row.programWorkoutId]!,
              sourceTemplateExerciseId: Value(
                templates.exercises[row.sourceTemplateExerciseId],
              ),
              supersetGroupId: Value(_group(groups, row.supersetGroupId)),
            ),
        ])
        ..insertAll(_db.programExerciseSets, [
          for (final row in sets)
            row.copyWith(
              id: _newId(),
              programExerciseId: exerciseIds[row.programExerciseId]!,
              sourceTemplateSetId: Value(
                templates.sets[row.sourceTemplateSetId],
              ),
              createdAt: now,
            ),
        ]);
    });
  }

  String? _group(Map<String, String> groups, String? id) =>
      id == null ? null : groups.putIfAbsent(id, _newId);
}

/// Old id → new id for everything under a programme's templates.
class _TemplateIds {
  final templates = <String, String>{};
  final exercises = <String, String>{};
  final sets = <String, String>{};
}
