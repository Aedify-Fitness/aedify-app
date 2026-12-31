import 'dart:math';

import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the database key in the iOS Keychain or behind the Android Keystore.
///
/// It lives apart from the AI provider keys, because clearing those must never
/// take this one with it: without it the database can't be read again.
class DatabaseKeyStore {
  DatabaseKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? _separateStorage;

  static const storageName = 'aedify_database';
  static const _entry = 'database_key';
  static const _keyBytes = 32;

  static const _apple = IOSOptions(
    accountName: storageName,
    accessibility: KeychainAccessibility.first_unlock,
  );

  static const _separateStorage = FlutterSecureStorage(
    // By default Android answers a read error by deleting the entry.
    aOptions: AndroidOptions(
      storageNamespace: storageName,
      resetOnError: false,
    ),
    iOptions: _apple,
  );

  final FlutterSecureStorage _storage;

  /// The saved key, or null when there is none. Throws when it can't be read,
  /// which is not the same as it being lost.
  Future<String?> read() async {
    final key = await _run(
      'database_key_read_failed',
      () => _storage.read(key: _entry),
    );
    return key == null || key.isEmpty ? null : key;
  }

  /// The saved key, or a new random one that has been saved and read back.
  Future<String> readOrCreate() async {
    final saved = await read();
    if (saved != null) return saved;
    final random = Random.secure();
    final key = [
      for (var i = 0; i < _keyBytes; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    await _run(
      'database_key_write_failed',
      () => _storage.write(key: _entry, value: key),
    );
    if (await read() != key) throw _failure('database_key_not_saved');
    return key;
  }

  Future<void> delete() =>
      _run('database_key_delete_failed', () => _storage.delete(key: _entry));

  Future<T> _run<T>(String code, Future<T> Function() action) async {
    try {
      return await action();
    } catch (_) {
      // The original error is dropped: it could quote the key.
      throw _failure(code);
    }
  }

  static SecureStorageFailure _failure(String code) => SecureStorageFailure(
    code: code,
    message: AppErrorStrings.secureStorageUnavailableMessage,
  );
}
