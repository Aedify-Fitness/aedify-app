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

/// Copy for check-in reminders (design `ProgReminders`).
abstract final class ProgressReminderStrings {
  static const hint =
      'A regular check-in makes slow change visible. Pick a rhythm. '
      'You can snooze or skip any reminder.';
  static const recommended = 'Recommended';
  static const time = 'Time';
  static const timeHint = 'Morning light is most consistent';
  static String next(String date, String time) => 'Next reminder: $date, $time';
}

/// Copy for the progress storage page (design `ProgStorage`).
abstract final class ProgressStorageStrings {
  static const onDevice = 'on this device';
  static String photos(int count) => 'Photos · $count';
  static String videos(int count) => 'Videos · $count';
  static const thumbnails = 'Thumbnails';
  static const neverExported = 'Progress media is never included in exports.';
  static const deleteAllHint =
      "This can't be undone. Workouts and stats are kept.";
  static String kb(String size) => '$size KB';
  static String mb(String size) => '$size MB';
  static String gb(String size) => '$size GB';
}

/// Byte sizes for people: "0 KB", "940 KB", "4.2 MB", "412 MB", "1.3 GB".
abstract final class ProgressStorageFormat {
  static const _kb = 1024;
  static const _mb = 1024 * 1024;
  static const _gb = 1024 * 1024 * 1024;

  static String size(int bytes) {
    if (bytes < _mb) {
      return ProgressStorageStrings.kb((bytes / _kb).ceil().toString());
    }
    if (bytes < _gb) {
      final mb = bytes / _mb;
      return ProgressStorageStrings.mb(
        mb < 10 ? mb.toStringAsFixed(1) : mb.round().toString(),
      );
    }
    return ProgressStorageStrings.gb((bytes / _gb).toStringAsFixed(1));
  }
}

/// Copy for the recovered video sheet (design `ShVideoRecovered`).
abstract final class ProgressRecoveredStrings {
  static const stopped = 'Recording stopped before it was saved.';
  static const preview = 'Recovered video';
  static const newCheckin = 'A new check-in';
  static const delete = 'Delete it';
  static const attach = 'Attach video';
  static const deleteVideo = 'Delete video';
  static String added(String checkin) => 'Video added to $checkin.';
}
