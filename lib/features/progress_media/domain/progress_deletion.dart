import 'package:aedify/shared/constants/app_error_strings.dart';

enum ProgressDeletionFailure implements Exception {
  unavailable;

  String get message => AppErrorStrings.progressDeletionFailed;
}

/// Aggregate local storage state; no private paths, notes or record IDs.
class ProgressCleanupStatus {
  const ProgressCleanupStatus({
    this.sessionCount = 0,
    this.activeBytes = 0,
    this.pendingFiles = 0,
    this.pendingBytes = 0,
    this.retryNeeded = false,
    this.photoCount = 0,
    this.photoBytes = 0,
    this.videoCount = 0,
    this.videoBytes = 0,
  });
  final int sessionCount;
  final int activeBytes;

  /// Saved originals, split by kind; [otherBytes] is the rest of
  /// [activeBytes] (thumbnails, extracted frames).
  final int photoCount;
  final int photoBytes;
  final int videoCount;
  final int videoBytes;
  int get otherBytes {
    final rest = activeBytes - photoBytes - videoBytes;
    return rest < 0 ? 0 : rest;
  }

  final int pendingFiles;
  final int pendingBytes;
  final bool retryNeeded;
  bool get pending => retryNeeded || pendingFiles > 0;
}
