import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageFailure implements Exception {
  const FirebaseStorageFailure({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => 'FirebaseStorageFailure($code): $message';
}

class FirebaseStorageClient {
  static final _logger = AppLogger(name: 'FirebaseStorageClient');

  FirebaseStorageClient({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<String> getText(String remotePath) async {
    try {
      final ref = _storage.ref(remotePath);
      final data = await ref.getData();
      if (data == null) {
        throw FirebaseStorageFailure(
          code: AppErrorCodes.notFound,
          message: 'No data at $remotePath',
        );
      }
      return utf8.decode(data);
    } on FirebaseException catch (e) {
      throw FirebaseStorageFailure(
        code: e.code,
        message: e.message ?? AppErrorStrings.storageErrorMessage,
      );
    }
  }

  /// [onProgress] receives the finished share of the download, 0–1.
  Future<void> downloadToFile({
    required String remotePath,
    required String localPath,
    void Function(double progress)? onProgress,
  }) async {
    _logger.info(
      'downloadToFile — start',
      metadata: {'remotePath': remotePath, 'localPath': localPath},
    );
    StreamSubscription<TaskSnapshot>? progress;
    try {
      final ref = _storage.ref(remotePath);
      final file = File(localPath);
      final task = ref.writeToFile(file);
      if (onProgress != null) {
        progress = task.snapshotEvents.listen(
          (snapshot) {
            if (snapshot.totalBytes <= 0) return;
            onProgress(
              (snapshot.bytesTransferred / snapshot.totalBytes).clamp(0, 1),
            );
          },
          // The awaited task below reports the failure.
          onError: (Object _) {},
        );
      }
      await task;
      _logger.info(
        'downloadToFile — complete',
        metadata: {'localPath': localPath},
      );
    } on FirebaseException catch (e) {
      _logger.error('downloadToFile failed', error: e);
      throw FirebaseStorageFailure(
        code: e.code,
        message: e.message ?? AppErrorStrings.downloadFailedMessage,
      );
    } finally {
      await progress?.cancel();
    }
  }
}
