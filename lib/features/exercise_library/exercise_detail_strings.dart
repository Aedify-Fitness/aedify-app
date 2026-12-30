/// Copy for the exercise detail page (ExerciseDetail design).
abstract final class ExerciseDetailStrings {
  static const guide = 'Guide';
  static const playAudio = 'Play audio';
  static const stopAudio = 'Stop audio';
  static const audioUnavailable = 'Audio isn’t available on this device';
  static String playStep(int number) => 'Play step $number';
  static const notesHint =
      'Seat height, grip, cues — anything you want to remember. '
      'Shown when you do this lift. Stays on this device.';
  static const notesSaved = 'Note saved';
  static const notesUnsaved = 'Unsaved changes';
  static const substitutionsHint =
      'Other exercises for the same muscles. Avoided exercises are hidden.';
  static String substitutionsFor(String muscle) =>
      'Other $muscle exercises. Avoided exercises are hidden.';
  static const noSubstitutions = 'No similar exercises found.';
  static const sameEquipment = 'Same equipment';
}
