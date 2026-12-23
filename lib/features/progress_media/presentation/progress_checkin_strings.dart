/// Copy for the new check-in page (design `ProgCapture`) and its photo
/// source sheet (design `ShPhotoSource`).
abstract final class ProgressCheckinStrings {
  static const newCheckin = 'New check-in';
  static String views(int added, int total) => '$added of $total views';
  static const added = 'Added';
  static const tapToAdd = 'Tap to add';
  static const addVideo = 'Add all-sides video';
  static const videoHint = 'Optional · plays muted';
  static const measurements = 'Measurements at check-in';
  static String measure(String name, String unit) => '$name ($unit)';
  static const notMeasured = '—';
  static const save = 'Save check-in';
  static const savedLocally = 'Saved only on this device.';

  // Source sheet.
  static String addPhoto(String pose) => 'Add ${pose.toLowerCase()} photo';
  static String photoTitle(String pose) => '$pose photo';
  static const takePhoto = 'Take photo';
  static const recordVideo = 'Record video';
  static const opensCamera = 'Opens your camera';
  static const chooseLibrary = 'Choose from library';
  static const libraryPhotoHint = 'Only the photo you pick is copied in';
  static const libraryVideoHint = 'Only the video you pick is copied in';
  static const poseTip =
      'Same light, same distance, same pose each time makes changes easier '
      'to see. Photos stay on this device.';
}

/// Copy for check-in detail and Compare (designs `ProgSession`,
/// `ProgCompare`).
abstract final class ProgressDetailStrings {
  static String title(String date) => '$date check-in';
  static const options = 'Check-in options';
  static const compare = 'Compare';
  static const isBaseline = 'This check-in is your baseline.';
  static const noNotes = 'No notes yet.';
  static const deletePhoto = 'Delete this photo';
  static const deleteVideo = 'Delete this video';
  static const deleteMediaHint = 'Keeps the rest of the check-in';
  static const deleteCheckinHint = 'Photos, video, notes and measurements';

  // Compare.
  static const previous = 'Previous';
  static const anyTwo = 'Any two';
  static const before = 'Before';
  static const after = 'After';
  static const dragToCompare = 'Drag to compare';
  static String sliderValue(int percent) => '$percent% before';
  static const change = 'Change';
  static String metric(String name, String unit) => '$name ($unit)';
  static String labelled(String label, String value) => '$label: $value';
}
