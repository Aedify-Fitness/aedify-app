import 'dart:io';

import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/encryption/database_cipher.dart';
import 'package:aedify/core/db/encryption/database_files.dart';
import 'package:aedify/core/db/encryption/database_key_store.dart';
import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' hide Database;

class _Storage extends FlutterSecureStorage {
  final values = <String, String>{};
  bool failReads = false;
  bool failWrites = false;
  bool dropWrites = false;

  @override
  Future<String?> read({
    required String key,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async => failReads ? throw StateError('locked') : values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    if (failWrites) throw StateError('no room for $value');
    if (!dropWrites) values[key] = value!;
  }

  @override
  Future<void> delete({
    required String key,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async => values.remove(key);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const marker = 'Pause at the bottom';
  final now = DateTime.utc(2026, 12, 31, 10);
  late Directory directory;
  late _Storage storage;
  late DatabaseFiles files;

  File file(String name) => File(p.join(directory.path, name));
  File live() => file(DbConstants.databaseFileName);
  File backup() => file(DbConstants.unencryptedBackupFileName);
  File converting() => file(DbConstants.convertingFileName);
  bool holdsMarker(File file) =>
      String.fromCharCodes(file.readAsBytesSync()).contains(marker);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('aedify_encryption');
    storage = _Storage();
    files = DatabaseFiles(
      keyStore: DatabaseKeyStore(storage: storage),
      directory: () async => directory,
    );
  });
  tearDown(() => directory.delete(recursive: true));

  Future<void> addExercise(AppDatabase db, int id, String note) => db
      .into(db.exercises)
      .insert(
        ExercisesCompanion.insert(
          id: Value(id),
          source: 'musclewiki',
          name: 'Bench Press',
          nameNormalized: 'bench press',
          primaryMusclesJson: '[]',
          muscleGroupsJson: '["Chest"]',
          modality: 'strength',
          gripsJson: '[]',
          stepsJson: '[]',
          userNotes: Value(note),
          createdAt: now,
          updatedAt: now,
        ),
      );

  /// The database as earlier versions of the app wrote it.
  Future<void> writePlain() async {
    final db = AppDatabase(NativeDatabase(live()));
    for (var id = 1; id <= 300; id++) {
      await addExercise(db, id, '$marker $id');
    }
    await db.close();
    expect(holdsMarker(live()), isTrue);
  }

  Future<T> withApp<T>(Future<T> Function(AppDatabase db) action) async {
    final db = AppDatabase(files.executor());
    try {
      return await action(db);
    } finally {
      await db.close().catchError((_) {});
    }
  }

  Future<int> noteCount() => withApp((db) async {
    final rows = await db.select(db.exercises).get();
    return rows.where((row) => row.userNotes!.startsWith(marker)).length;
  });

  test('a new database is encrypted and opens again with its key', () async {
    await withApp((db) => addExercise(db, 1, marker));
    expect(DatabaseCipher.isPlain(live()), isFalse);
    expect(holdsMarker(live()), isFalse);
    expect(storage.values.values.single, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(await noteCount(), 1);
  });

  test('an existing database is converted without losing a row', () async {
    await writePlain();
    final version = await withApp((db) async {
      expect(await db.select(db.exercises).get(), hasLength(300));
      final row = await db.customSelect('PRAGMA user_version').getSingle();
      final log = await db.select(db.schemaMigrationsLog).get();
      expect(log, hasLength(1), reason: 'Drift must not start from scratch.');
      return row.data.values.single;
    });
    expect(version, 26);
    expect(DatabaseCipher.isPlain(live()), isFalse);
    expect(holdsMarker(live()), isFalse);
    expect(await converting().exists(), isFalse);
  });

  test('the original stays until a later opening succeeds', () async {
    await writePlain();
    await withApp((db) => db.readiness());
    expect(await backup().exists(), isTrue);
    expect(await noteCount(), 300);
    expect(await backup().exists(), isFalse);
    expect(directory.listSync().map((f) => p.basename(f.path)), [
      DbConstants.databaseFileName,
    ]);
  });

  test('a key lost right after converting brings the original back', () async {
    await writePlain();
    await withApp((db) => db.readiness());
    storage.values.clear();
    expect(await noteCount(), 300);
    expect(DatabaseCipher.isPlain(live()), isFalse);
    expect(storage.values, hasLength(1));
  });

  test('stopping between the two renames loses nothing', () async {
    await writePlain();
    await live().rename(backup().path);
    await converting().writeAsString('half a copy');
    expect(await noteCount(), 300);
    expect(DatabaseCipher.isPlain(live()), isFalse);
  });

  test('leftovers of a stopped conversion are replaced', () async {
    await writePlain();
    await converting().writeAsString('half a copy');
    expect(await noteCount(), 300);
    expect(DatabaseCipher.isPlain(live()), isFalse);
  });

  for (final (name, fail) in [
    ('is not kept', () => storage.dropWrites = true),
    ('can’t be saved', () => storage.failWrites = true),
    ('can’t be read', () => storage.failReads = true),
  ]) {
    test('a key that $name leaves the original in use', () async {
      await writePlain();
      fail();
      expect(await noteCount(), 300);
      expect(DatabaseCipher.isPlain(live()), isTrue);

      storage
        ..dropWrites = false
        ..failWrites = false
        ..failReads = false;
      expect(await noteCount(), 300);
      expect(DatabaseCipher.isPlain(live()), isFalse);
    });
  }

  test('without its key a database is reported, not replaced', () async {
    await withApp((db) => addExercise(db, 1, marker));
    final saved = Map.of(storage.values);
    final bytes = live().readAsBytesSync();

    for (final wrong in [
      <String, String>{},
      {saved.keys.single: 'ab' * 32},
    ]) {
      storage.values
        ..clear()
        ..addAll(wrong);
      await expectLater(noteCount(), throwsA(isA<DatabaseUnreadable>()));
      expect(live().readAsBytesSync(), bytes);
      expect(storage.values, wrong);
    }

    storage.values.addAll(saved);
    expect(await noteCount(), 1);
  });

  test('unreadable secure storage is not taken for a lost key', () async {
    await withApp((db) => addExercise(db, 1, marker));
    storage.failReads = true;
    await expectLater(noteCount(), throwsA(isA<SecureStorageFailure>()));
    storage.failReads = false;
    expect(await noteCount(), 1);
  });

  test('deleteAll removes every file and the key, then starts empty', () async {
    await writePlain();
    await withApp((db) => db.readiness());
    await files.deleteAll();
    expect(directory.listSync(), isEmpty);
    expect(storage.values, isEmpty);
    expect(await noteCount(), 0);
  });

  test('a copy that differs is refused', () async {
    await writePlain();
    final key = await DatabaseKeyStore(storage: storage).readOrCreate();
    DatabaseCipher.convert(live().path, converting().path, key);
    expect(DatabaseCipher.opens(converting().path, key), isTrue);
    void check() =>
        DatabaseCipher.verifyCopy(live().path, converting().path, key);
    check();

    for (final change in [
      "UPDATE exercises SET user_notes = 'changed' WHERE id = 7",
      'DELETE FROM exercises WHERE id = 8',
      'DROP TABLE set_logs',
      'PRAGMA user_version = 3',
    ]) {
      final copy = sqlite3.open(converting().path);
      DatabaseCipher.unlock(copy, key);
      copy
        ..execute('PRAGMA foreign_keys = OFF')
        ..execute(change)
        ..close();
      expect(check, throwsA(isA<DatabaseEncryptionFailed>()), reason: change);
      await converting().delete();
      DatabaseCipher.convert(live().path, converting().path, key);
    }
  });

  test('errors never carry the key', () async {
    storage.failWrites = true;
    final failure = await DatabaseKeyStore(storage: storage)
        .readOrCreate()
        .then<Object?>((_) => null, onError: (Object error) => error);
    expect('$failure', isNot(contains('no room')));

    final closed = sqlite3.openInMemory()..close();
    final key = 'cd' * 32;
    try {
      DatabaseCipher.unlock(closed, key);
      fail('expected an error');
    } catch (error) {
      expect('$error', isNot(contains(key)));
    }
  });
}
