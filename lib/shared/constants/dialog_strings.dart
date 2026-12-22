/// Copy for v2 confirmation dialogs (design: Dlg*). Labels that already exist
/// in `AppStrings` (Cancel, Discard changes, Delete exercise…) are reused there.
abstract final class DialogStrings {
  static const keepEditing = 'Keep editing';
  static const keepBuilding = 'Keep building';
  static const continueEditing = 'Continue editing';

  // Runner.
  static const cancelWorkoutTitle = 'Cancel workout?';

  // Custom exercise.
  static const deleteExerciseTitle = 'Delete exercise?';

  // Programmes.
  static const activeProgramTitle = 'This program is active';
  static const activeProgramMessage =
      'Changing weeks or workouts may affect ongoing sessions. Completed '
      'history stays as it is.';
  static const leaveNewProgramMessage =
      'Your new program is not published yet. Leaving now discards it.';
  static const archiveProgramMessage =
      'It leaves your Plan. Its completed workout history is kept.';
  static const archiveProgram = 'Archive program';
  static const deleteProgramMessage =
      'Your completed workout history is kept. The program and its schedule '
      'are removed from your Plan.';
  static const deleteProgram = 'Delete program';
  static const removeDay = 'Remove day';
  static const removeBlock = 'Remove block';
  static const shortenProgram = 'Shorten program';

  // Saved workouts.
  static const archiveWorkoutMessage =
      'It moves to Archived on the Saved tab. You can restore it any time.';
  static const deleteWorkoutMessage =
      'It is removed from your saved workouts. Your completed workout history '
      'is kept.';

  // Progress media.
  static const deleteMediaTitle = 'Delete media?';
  static const deleteCheckInTitle = 'Delete check-in?';
  static const deleteAllMediaTitle = 'Delete all progress media?';
  static const deleteEverything = 'Delete everything';
  static const deleteAllAcknowledge =
      'I understand my photos cannot be recovered';

  // Bodyweight.
  static const logBodyweight = 'Log bodyweight';
  static const bodyweightHint =
      'Weigh in at the same time of day for a steadier trend.';
}
