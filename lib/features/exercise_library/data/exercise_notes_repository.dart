import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/daos/exercise_dao.dart';

/// Reads and writes the user's private per-exercise note.
///
/// Notes stay in the local database. They are never exported, shared or sent
/// to an AI provider.
abstract class ExerciseNotesRepository {
  Future<String?> getNotes(int exerciseId);

  /// Saves [notes]; blank text clears the note.
  Future<void> saveNotes({required int exerciseId, required String notes});
}

class DriftExerciseNotesRepository implements ExerciseNotesRepository {
  DriftExerciseNotesRepository(AppDatabase database)
    : _dao = ExerciseDao(database);

  final ExerciseDao _dao;

  @override
  Future<String?> getNotes(int exerciseId) => _dao.getUserNotes(exerciseId);

  @override
  Future<void> saveNotes({required int exerciseId, required String notes}) {
    final trimmed = notes.trim();
    return _dao.setUserNotes(
      exerciseId: exerciseId,
      userNotes: trimmed.isEmpty ? null : trimmed,
    );
  }
}
