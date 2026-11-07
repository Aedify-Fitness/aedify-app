import 'dart:convert';
import 'dart:io';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_failure.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_result.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_manifest.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_source.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Loads the user's supplied catalogue without Firebase or connectivity checks.
class BundledExerciseDatasetSource extends ExerciseDatasetSource {
  BundledExerciseDatasetSource({
    required LocalFileStore fileStore,
    AssetBundle? assets,
  }) : _fileStore = fileStore,
       _assets = assets ?? rootBundle;

  static const manifestAsset = 'assets/datasets/exercises/manifest.json';
  static const datasetAsset = 'assets/datasets/exercises/exercises.json';
  static const _stagedFilename = 'bundled_exercises.json';
  final LocalFileStore _fileStore;
  final AssetBundle _assets;

  @override
  bool get requiresNetwork => false;

  @override
  Future<ExerciseDatasetManifest> fetchManifest() async {
    try {
      final decoded = jsonDecode(await _assets.loadString(manifestAsset));
      if (decoded is! Map<String, Object?>) throw const FormatException();
      final manifest = ExerciseDatasetManifest.fromJson(decoded);
      if (manifest.schemaVersion !=
              DbConstants.supportedExerciseDatasetSchemaVersion ||
          manifest.manifestVersion < 1 ||
          manifest.exerciseCount <= 0 ||
          manifest.datasetVersion.trim().isEmpty ||
          manifest.active.sizeBytes <= 0 ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(manifest.active.sha256) ||
          manifest.active.contentType != 'application/json') {
        throw const FormatException();
      }
      return manifest;
    } catch (_) {
      throw const ExerciseDatasetDownloadFailure(
        code: ExerciseDatasetDownloadFailureCode.invalidManifest,
        message: AppErrorStrings.bundledExerciseLibraryUnavailable,
        retryable: false,
      );
    }
  }

  @override
  Future<ExerciseDatasetDownloadResult> downloadActiveDataset() async {
    final manifest = await fetchManifest();
    if (!hasCompatibleMinimumAppSchema(manifest) ||
        manifest.active.schemaVersion !=
            DbConstants.supportedExerciseDatasetSchemaVersion) {
      throw const ExerciseDatasetDownloadFailure(
        code: ExerciseDatasetDownloadFailureCode.unsupportedAppSchema,
        message: AppErrorStrings.datasetUpdateRequired,
        retryable: false,
      );
    }
    try {
      final data = await _assets.load(datasetAsset);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      if (bytes.length != manifest.active.sizeBytes) {
        throw const ExerciseDatasetDownloadFailure(
          code: ExerciseDatasetDownloadFailureCode.sizeMismatch,
          message: AppErrorStrings.bundledExerciseLibraryUnavailable,
          retryable: false,
        );
      }
      if (sha256.convert(bytes).toString() != manifest.active.sha256) {
        throw const ExerciseDatasetDownloadFailure(
          code: ExerciseDatasetDownloadFailureCode.checksumMismatch,
          message: AppErrorStrings.bundledExerciseLibraryUnavailable,
          retryable: false,
        );
      }
      final directory = await _fileStore.exerciseDatasetTempDir();
      final file = File(p.join(directory.path, _stagedFilename));
      await file.writeAsBytes(bytes, flush: true);
      return ExerciseDatasetDownloadResult(
        manifest: manifest,
        localRelativePath: await _fileStore.toRelativePath(file.path),
        localAbsolutePath: file.path,
        downloadedAt: DateTime.now(),
        sizeBytes: bytes.length,
      );
    } on ExerciseDatasetDownloadFailure {
      rethrow;
    } catch (_) {
      throw const ExerciseDatasetDownloadFailure(
        code: ExerciseDatasetDownloadFailureCode.datasetDownloadFailed,
        message: AppErrorStrings.bundledExerciseLibraryUnavailable,
      );
    }
  }
}
