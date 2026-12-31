import 'package:drift/drift.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/tables/programs.dart';
part 'program_dao.g.dart';

@DriftAccessor(tables: [Programs])
class ProgramDao extends DatabaseAccessor<AppDatabase> with _$ProgramDaoMixin {
  ProgramDao(super.db);

  Future<Program?> getById(String id) =>
      (select(programs)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<Program>> getAll() =>
      (select(programs)..where((t) => t.deletedAt.isNull())).get();

  Future<List<Program>> getByStatus(String status) =>
      (select(programs)
            ..where((t) => t.status.equals(status))
            ..where((t) => t.deletedAt.isNull()))
          .get();

  Future<Program?> getActiveProgram() =>
      (select(programs)..where((t) => t.active.equals(true))).getSingleOrNull();

  Future<void> upsertProgram(ProgramsCompanion entry) =>
      into(programs).insertOnConflictUpdate(entry);

  Future<void> clearActiveProgram({required DateTime updatedAt}) async {
    // A completed programme keeps that status when it stops being active.
    await (update(programs)..where(
          (t) => t.active.equals(true) & t.status.equals('completed').not(),
        ))
        .write(const ProgramsCompanion(status: Value('inactive')));
    await (update(programs)..where((t) => t.active.equals(true))).write(
      ProgramsCompanion(
        active: const Value(false),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  /// Marks a programme completed. [keepActive] leaves an active programme
  /// active until its completion options are answered; it never activates one.
  Future<void> completeProgram({
    required String id,
    required bool keepActive,
    required DateTime updatedAt,
  }) async {
    await (update(programs)..where((t) => t.id.equals(id))).write(
      ProgramsCompanion(
        status: const Value('completed'),
        active: keepActive ? const Value.absent() : const Value(false),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<void> setProgramActive({
    required String id,
    required bool active,
    required DateTime updatedAt,
  }) async {
    await (update(programs)..where((t) => t.id.equals(id))).write(
      ProgramsCompanion(
        active: Value(active),
        status: Value(active ? 'active' : 'inactive'),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<void> archiveProgram({
    required String id,
    required DateTime archivedAt,
    required DateTime updatedAt,
  }) async {
    await (update(programs)..where((t) => t.id.equals(id))).write(
      ProgramsCompanion(
        status: const Value('archived'),
        archivedAt: Value(archivedAt),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<void> softDeleteProgram({
    required String id,
    required DateTime deletedAt,
    required DateTime updatedAt,
  }) async {
    await (update(programs)..where((t) => t.id.equals(id))).write(
      ProgramsCompanion(
        status: const Value('inactive'),
        active: const Value(false),
        deletedAt: Value(deletedAt),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<int> countSessionsReferencingProgram(String programId) async {
    final db = this.db;
    final rows =
        await (db.workoutSessions.select()
              ..where((t) => t.programId.equals(programId)))
            .get();
    return rows.length;
  }

  Future<Set<String>> getReferencedProgramWorkoutIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    final sessions =
        await (db.workoutSessions.select()
              ..where((t) => t.programWorkoutId.isIn(ids)))
            .get();
    return sessions.map((session) => session.programWorkoutId!).toSet();
  }
}
