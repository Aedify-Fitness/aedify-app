/// Kind of on-device demo media attached to a custom exercise.
enum DemoMediaType {
  photo,
  video;

  String get dbValue => name;

  static DemoMediaType? fromDb(String? value) {
    for (final type in DemoMediaType.values) {
      if (type.dbValue == value) return type;
    }
    return null;
  }
}

/// A custom exercise's demo photo or video.
///
/// [savedPath] is the managed, app-relative path of a file already stored on
/// the device. [pendingSourcePath] is a file the user just picked that is
/// copied into app storage only when the exercise is saved. Demo media never
/// leaves the device: it is not exported, shared or uploaded.
class CustomExerciseDemoMedia {
  const CustomExerciseDemoMedia.saved({
    required this.type,
    required String this.savedPath,
  }) : pendingSourcePath = null;

  const CustomExerciseDemoMedia.pending({
    required this.type,
    required String this.pendingSourcePath,
  }) : savedPath = null;

  final DemoMediaType type;
  final String? savedPath;
  final String? pendingSourcePath;

  bool get isPending => pendingSourcePath != null;

  @override
  bool operator ==(Object other) =>
      other is CustomExerciseDemoMedia &&
      other.type == type &&
      other.savedPath == savedPath &&
      other.pendingSourcePath == pendingSourcePath;

  @override
  int get hashCode => Object.hash(type, savedPath, pendingSourcePath);
}
