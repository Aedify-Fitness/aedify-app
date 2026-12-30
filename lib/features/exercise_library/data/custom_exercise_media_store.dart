import 'dart:io';

import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/exercise_library/domain/custom_exercise_demo_media.dart';
import 'package:aedify/shared/constants/directory_constants.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// Size limits for custom exercise demo media.
class CustomExerciseMediaLimits {
  CustomExerciseMediaLimits._();

  static const int maxPhotoBytes = 25 * 1024 * 1024;
  static const int maxVideoBytes = 100 * 1024 * 1024;
  static const Duration maxVideoDuration = Duration(seconds: 60);

  static int maxBytes(DemoMediaType type) =>
      type == DemoMediaType.photo ? maxPhotoBytes : maxVideoBytes;
}

/// Why demo media could not be stored.
enum CustomExerciseMediaFailure implements Exception { tooLarge, unreadable }

/// Keeps custom exercise demo photos and videos in the app's private media
/// folder. Files stay on the device; nothing here exports or uploads them.
abstract interface class CustomExerciseMediaStore {
  /// Copies a picked file into app storage and returns its managed path.
  Future<String> importDemo({
    required String sourcePath,
    required DemoMediaType type,
  });

  /// Deletes one stored demo file. Missing files are ignored.
  Future<void> deleteDemo(String managedPath);

  /// Deletes stored demo files no exercise refers to, such as a copy left by
  /// a save that was interrupted.
  Future<void> removeUnreferenced();
}

class LocalCustomExerciseMediaStore implements CustomExerciseMediaStore {
  LocalCustomExerciseMediaStore(
    this._files, {
    required Future<Set<String>> Function() referencedPaths,
    Uuid? uuid,
  }) : _referencedPaths = referencedPaths,
       _uuid = uuid ?? const Uuid();

  final LocalFileStore _files;
  final Future<Set<String>> Function() _referencedPaths;
  final Uuid _uuid;

  static final String folder = p.join(
    DirectoryConstants.media,
    DirectoryConstants.customExerciseDemos,
  );

  @override
  Future<String> importDemo({
    required String sourcePath,
    required DemoMediaType type,
  }) async {
    final source = File(sourcePath);
    final int size;
    try {
      size = await source.length();
    } on FileSystemException {
      throw CustomExerciseMediaFailure.unreadable;
    }
    final maxBytes = CustomExerciseMediaLimits.maxBytes(type);
    if (size > maxBytes) throw CustomExerciseMediaFailure.tooLarge;
    final extension = p.extension(sourcePath).toLowerCase();
    final target = p.join(folder, '${_uuid.v4()}$extension');
    try {
      await _files.writeManagedStream(
        target,
        source.openRead(),
        maxBytes: maxBytes,
      );
    } on ManagedFileFailure {
      throw CustomExerciseMediaFailure.tooLarge;
    } on FileSystemException {
      throw CustomExerciseMediaFailure.unreadable;
    }
    return target;
  }

  @override
  Future<void> deleteDemo(String managedPath) async {
    if (!p.isWithin(folder, managedPath)) return;
    try {
      await _files.deleteManagedRelativeFile(managedPath);
    } on Object {
      // A file that cannot be removed now is swept by removeUnreferenced.
    }
  }

  @override
  Future<void> removeUnreferenced() async {
    final List<ManagedFileEntry> entries;
    final Set<String> referencedPaths;
    try {
      entries = await _files.listManagedFiles(folder);
      if (entries.isEmpty) return;
      referencedPaths = await _referencedPaths();
    } on Object {
      return;
    }
    for (final entry in entries) {
      if (!referencedPaths.contains(entry.relativePath)) {
        await deleteDemo(entry.relativePath);
      }
    }
  }
}
