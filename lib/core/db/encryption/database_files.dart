import 'dart:io';
import 'dart:isolate';

import 'package:aedify/core/db/encryption/database_cipher.dart';
import 'package:aedify/core/db/encryption/database_key_store.dart';
import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the app's encrypted database, first converting one from before the
/// app encrypted it.
///
/// The unencrypted original is kept until a later opening has read the key
/// back from secure storage and unlocked the converted database with it.
class DatabaseFiles {
  DatabaseFiles({
    required DatabaseKeyStore keyStore,
    Future<Directory> Function() directory = getApplicationDocumentsDirectory,
  }) : _keyStore = keyStore,
       _directory = directory;

  static final _logger = AppLogger(name: 'DatabaseFiles');

  /// Files SQLite may keep next to a database.
  static const _companions = ['', '-journal', '-wal', '-shm'];

  final DatabaseKeyStore _keyStore;
  final Future<Directory> Function() _directory;

  QueryExecutor executor() => LazyDatabase(open);

  /// Throws [DatabaseUnreadable] when the key is lost, and other errors when
  /// trying again may work. Never removes data it can't read.
  Future<QueryExecutor> open() async {
    final live = await _file(DbConstants.databaseFileName);
    final key = await _prepare(live);
    return NativeDatabase(
      live,
      setup: key == null ? null : (raw) => DatabaseCipher.unlock(raw, key),
    );
  }

  /// Removes the copies conversion may have left, but not the database.
  Future<void> deleteCopies() async {
    for (final name in const [
      DbConstants.unencryptedBackupFileName,
      DbConstants.convertingFileName,
      DbConstants.unreadableFileName,
    ]) {
      await _delete(await _file(name));
    }
  }

  /// Removes the database, its copies and its key. The next opening starts
  /// empty.
  Future<void> deleteAll() async {
    await deleteCopies();
    await _delete(await _file(DbConstants.databaseFileName));
    await _keyStore.delete();
  }

  /// Leaves [live] ready to open and returns its key, or null if it had to
  /// stay unencrypted for now.
  Future<String?> _prepare(File live) async {
    final backup = await _file(DbConstants.unencryptedBackupFileName);
    if (!await live.exists() && await backup.exists()) {
      // The app stopped halfway through swapping the files.
      await backup.rename(live.path);
    }
    if (!await live.exists() || await live.length() == 0) {
      return _keyStore.readOrCreate();
    }
    if (DatabaseCipher.isPlain(live)) return _convert(live, backup);

    final key = await _keyStore.read();
    if (key != null && DatabaseCipher.opens(live.path, key)) {
      await deleteCopies();
      return key;
    }
    if (!await backup.exists()) throw const DatabaseUnreadable();

    _logger.warn('converted database unreadable, going back to the original');
    final unreadable = await _file(DbConstants.unreadableFileName);
    await _delete(unreadable);
    await live.rename(unreadable.path);
    await backup.rename(live.path);
    return _convert(live, backup);
  }

  /// Null when it failed. The user then keeps working in the original, and
  /// the next launch tries again.
  Future<String?> _convert(File live, File backup) async {
    final converting = await _file(DbConstants.convertingFileName);
    final String key;
    try {
      key = await _keyStore.readOrCreate();
      await _delete(converting);
      await _convertInBackground(live.path, converting.path, key);
    } catch (error) {
      _logger.error('conversion failed', error: error);
      await _delete(converting);
      return null;
    }
    await live.rename(backup.path);
    await converting.rename(live.path);
    _logger.info('database converted');
    return key;
  }

  /// Static, so the isolate is sent only these three values.
  static Future<void> _convertInBackground(
    String plain,
    String encrypted,
    String key,
  ) => Isolate.run(() => DatabaseCipher.convert(plain, encrypted, key));

  Future<File> _file(String name) async =>
      File(p.join((await _directory()).path, name));

  static Future<void> _delete(File file) async {
    for (final suffix in _companions) {
      final part = File('${file.path}$suffix');
      if (await part.exists()) await part.delete();
    }
  }
}
