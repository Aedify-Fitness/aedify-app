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

  // Workout recovery (launch after the app closed mid-workout).
  static const recoverWorkoutTitle = 'Recover your workout?';
  static const finishAndSave = 'Finish and save it';
  static const discardIt = 'Discard it';

  /// "Aedify closed during Upper A. You had logged 9 sets, 24 minutes in."
  static String recoverWorkoutMessage({
    required String workoutName,
    required int loggedSets,
    required int minutes,
  }) {
    final closed = 'Aedify closed during $workoutName.';
    if (loggedSets == 0) return '$closed You had not logged any sets yet.';
    final sets = loggedSets == 1 ? '1 set' : '$loggedSets sets';
    final time = minutes == 1 ? '1 minute' : '$minutes minutes';
    return '$closed You had logged $sets, $time in.';
  }

  // Publishing a new programme.
  static const readyToPublishTitle = 'Ready to publish';
  static const publishAndActivate = 'Publish and make active';
  static const publishOnly = 'Publish only';

  /// "Powerbuilding goes to your library on this device. Make it your active
  /// program now?" plus, when another program is active, that it will stop.
  static String readyToPublishMessage({
    required String programName,
    String? currentActiveName,
  }) {
    final name = programName.trim().isEmpty ? 'This program' : programName;
    final base =
        '$name goes to your library on this device. Make it your active '
        'program now?';
    if (currentActiveName == null || currentActiveName.trim().isEmpty) {
      return base;
    }
    return '$base $currentActiveName will stop being active.';
  }
}
