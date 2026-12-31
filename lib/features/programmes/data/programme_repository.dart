import 'package:aedify/features/programmes/domain/programme_aggregate.dart';
import 'package:aedify/features/programmes/domain/programme_draft.dart';
import 'package:aedify/features/programmes/domain/programme_exercise_draft.dart';

abstract class ProgrammeRepository {
  Future<ProgrammeAggregate?> getProgramme(String id);

  Future<List<ProgrammeAggregate>> listProgrammes({
    String? status,
    bool activeOnly = false,
  });

  Future<String> saveProgramme(ProgrammeDraft draft);

  Future<void> archiveProgramme(String id);

  Future<void> deleteProgramme(String id);

  Future<void> activateProgramme(String id);

  Future<void> deactivateProgramme(String id);

  /// Marks the programme completed. With [keepOnHome] it stays the active
  /// programme until its completion options are answered on Home.
  Future<void> completeProgramme(String id, {bool keepOnHome = false});

  /// Copies the programme as a fresh one starting on [startDate] and makes
  /// the copy active. The original is marked completed. Returns the new id.
  Future<String> repeatProgramme(String id, {required DateTime startDate});

  Future<List<ProgrammeExerciseDraft>> getTemplateExercises(String templateId);
}
