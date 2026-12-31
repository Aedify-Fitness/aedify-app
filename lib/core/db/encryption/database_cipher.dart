import 'dart:io';

import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:sqlite3/sqlite3.dart';

/// The SQLCipher steps, on plain files. Synchronous, so it can run in its own
/// isolate.
///
/// SQLite errors quote the statement that failed, and here that can hold the
/// key, so none of them leave this class.
abstract final class DatabaseCipher {
  static const _plainHeader = 'SQLite format 3';

  /// SQLite's codes for a damaged file and for "not a database", which is also
  /// what a wrong key looks like.
  static const _unreadableCodes = {11, 26};

  /// Whether [file] is an ordinary, unencrypted database.
  static bool isPlain(File file) {
    final reader = file.openSync();
    try {
      return String.fromCharCodes(reader.readSync(_plainHeader.length)) ==
          _plainHeader;
    } finally {
      reader.closeSync();
    }
  }

  /// Hands [key] to a newly opened database, and refuses to go on if this
  /// build can't encrypt: plain SQLite would silently ignore the key.
  static void unlock(Database database, String key) {
    final bool encrypts;
    try {
      database.execute("PRAGMA key = \"x'$key'\"");
      encrypts = database.select('PRAGMA cipher_version').isNotEmpty;
    } on SqliteException {
      throw const DatabaseEncryptionFailed('key');
    }
    if (!encrypts) throw const DatabaseEncryptionFailed('no_cipher');
  }

  /// Whether [key] opens the database at [path]. Throws when it can't be told,
  /// for example because the file is busy.
  static bool opens(String path, String key) {
    Database? database;
    try {
      database = sqlite3.open(path, mode: OpenMode.readWrite);
      unlock(database, key);
      database.select('SELECT count(*) FROM sqlite_master');
      return true;
    } on SqliteException catch (error) {
      if (_unreadableCodes.contains(error.resultCode)) return false;
      throw const DatabaseEncryptionFailed('open');
    } finally {
      database?.close();
    }
  }

  /// Writes an encrypted copy of the plain database at [plain] to [encrypted]
  /// and checks that nothing was lost. The original is not changed.
  static void convert(String plain, String encrypted, String key) {
    try {
      _export(plain, encrypted, key);
    } on SqliteException {
      throw const DatabaseEncryptionFailed('convert');
    }
    verifyCopy(plain, encrypted, key);
  }

  /// Throws unless [encrypted] is undamaged and has the same schema, version
  /// and rows as [plain].
  static void verifyCopy(String plain, String encrypted, String key) {
    try {
      _compare(plain, encrypted, key);
    } on SqliteException {
      throw const DatabaseEncryptionFailed('verify');
    }
  }

  static void _export(String plain, String encrypted, String key) {
    // The attached copy inherits this mode, so it has to allow creating files.
    final database = sqlite3.open(plain);
    try {
      if (database.select('PRAGMA cipher_version').isEmpty) {
        throw const DatabaseEncryptionFailed('no_cipher');
      }
      database.execute('ATTACH DATABASE ? AS encrypted KEY ?', [
        encrypted,
        "x'$key'",
      ]);
      database.select("SELECT sqlcipher_export('encrypted')");
      database.execute(
        'PRAGMA encrypted.user_version = ${database.userVersion}',
      );
      database.execute('DETACH DATABASE encrypted');
    } finally {
      database.close();
    }
  }

  static void _compare(String plain, String encrypted, String key) {
    final database = sqlite3.open(encrypted, mode: OpenMode.readWrite);
    try {
      unlock(database, key);
      _require(database.select('PRAGMA cipher_integrity_check').isEmpty);
      final integrity = database.select('PRAGMA integrity_check');
      _require(integrity.single.values.single == 'ok');

      database.execute("ATTACH DATABASE ? AS plain KEY ''", [plain]);
      int number(String sql) =>
          database.select(sql).single.values.single as int;
      _require(
        number('PRAGMA main.user_version') ==
            number('PRAGMA plain.user_version'),
      );
      _require(_schema(database, 'main') == _schema(database, 'plain'));

      final tables = database.select(
        "SELECT name FROM plain.sqlite_master WHERE type = 'table'",
      );
      for (final row in tables) {
        final table = '"${(row['name'] as String).replaceAll('"', '""')}"';
        _require(
          number('SELECT count(*) FROM main.$table') ==
              number('SELECT count(*) FROM plain.$table'),
        );
        _require(
          number(
                'SELECT count(*) FROM (SELECT * FROM plain.$table '
                'EXCEPT SELECT * FROM main.$table)',
              ) ==
              0,
        );
      }
    } finally {
      database.close();
    }
  }

  static String _schema(Database database, String name) => database
      .select(
        'SELECT type, name, tbl_name, sql FROM $name.sqlite_master '
        'ORDER BY type, name',
      )
      .rows
      .join('\n');

  static void _require(bool same) {
    if (!same) throw const DatabaseEncryptionFailed('copy_differs');
  }
}
