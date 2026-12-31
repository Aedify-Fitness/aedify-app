import 'dart:io';

import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/encryption/database_cipher.dart';
import 'package:aedify/core/db/encryption/database_files.dart';
import 'package:aedify/core/db/encryption/database_key_store.dart';
import 'package:aedify/core/db/encryption/database_unreadable.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Encrypts and converts a database with the phone's own key storage and the
/// SQLCipher library the app ships. Uses separate key entries and a temporary
/// folder, so an installed app's data is not touched.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  FlutterSecureStorage storage(String name) => FlutterSecureStorage(
    aOptions: AndroidOptions(storageNamespace: name, resetOnError: false),
    iOptions: IOSOptions(
      accountName: name,
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  testWidgets('converts, reopens and guards a database', (_) async {
    const marker = 'Pause at the bottom';
    const rows = 2000;
    final now = DateTime.utc(2026, 12, 31);
    final directory = await (await getTemporaryDirectory()).createTemp('enc_');
    final databaseKeys = storage('aedify_test_database');
    final otherKeys = storage('aedify_test_other');
    await databaseKeys.deleteAll();
    addTearDown(() async {
      await databaseKeys.deleteAll();
      await otherKeys.deleteAll();
      await directory.delete(recursive: true);
    });
    final files = DatabaseFiles(
      keyStore: DatabaseKeyStore(storage: databaseKeys),
      directory: () async => directory,
    );
    final live = File(p.join(directory.path, DbConstants.databaseFileName));
    final backup = File(
      p.join(directory.path, DbConstants.unencryptedBackupFileName),
    );

    final plain = AppDatabase(NativeDatabase(live));
    await plain.batch((batch) {
      batch.insertAll(plain.exercises, [
        for (var id = 1; id <= rows; id++)
          ExercisesCompanion.insert(
            id: Value(id),
            source: 'musclewiki',
            name: 'Exercise $id',
            nameNormalized: 'exercise $id',
            primaryMusclesJson: '[]',
            muscleGroupsJson: '["Chest"]',
            modality: 'strength',
            gripsJson: '[]',
            stepsJson: '["${'Lower the bar slowly. ' * 60}"]',
            userNotes: Value('$marker $id'),
            createdAt: now,
            updatedAt: now,
          ),
      ]);
    });
    await plain.close();
    expect(DatabaseCipher.isPlain(live), isTrue);

    Future<int> open() async {
      final db = AppDatabase(files.executor());
      try {
        final saved = await db.select(db.exercises).get();
        return saved.where((r) => r.userNotes!.startsWith(marker)).length;
      } finally {
        await db.close().catchError((_) {});
      }
    }

    final watch = Stopwatch()..start();
    expect(await open(), rows);
    debugPrint(
      'CONVERTED ${live.lengthSync() ~/ 1024} KB '
      'in ${watch.elapsedMilliseconds} ms',
    );
    expect(DatabaseCipher.isPlain(live), isFalse);
    expect(
      String.fromCharCodes(live.readAsBytesSync()).contains(marker),
      isFalse,
    );
    expect(backup.existsSync(), isTrue);

    // Clearing other keys, as "delete all data" does, keeps the database key.
    await otherKeys.write(key: 'x', value: 'y');
    await otherKeys.deleteAll();
    expect(await otherKeys.read(key: 'x'), isNull);
    expect(await open(), rows);
    expect(backup.existsSync(), isFalse);

    await databaseKeys.deleteAll();
    await expectLater(open(), throwsA(isA<DatabaseUnreadable>()));
    expect(live.existsSync(), isTrue);

    await files.deleteAll();
    expect(await open(), 0);
    expect(DatabaseCipher.isPlain(live), isFalse);
  });
}
