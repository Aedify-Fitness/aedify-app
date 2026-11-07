import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_result.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_manifest.dart';
import 'package:aedify/shared/constants/db_constants.dart';

/// Supplies a versioned catalogue to the existing validator and atomic importer.
abstract class ExerciseDatasetSource {
  bool get requiresNetwork;
  Future<ExerciseDatasetManifest> fetchManifest();
  Future<ExerciseDatasetDownloadResult> downloadActiveDataset();

  bool hasCompatibleMinimumAppSchema(ExerciseDatasetManifest manifest) =>
      DbConstants.supportedExerciseDatasetSchemaVersion >=
      manifest.active.minimumSupportedAppSchemaVersion;
}
