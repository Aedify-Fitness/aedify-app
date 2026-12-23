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
