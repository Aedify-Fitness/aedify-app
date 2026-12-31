import 'dart:convert';
import 'dart:io';

import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/encryption/database_files.dart';
import 'package:aedify/core/db/encryption/database_key_store.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/core/storage/preference_key.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:aedify/features/settings/data/app_data_eraser.dart';
import 'package:aedify/features/settings/data/app_data_export_destination.dart';
import 'package:aedify/features/settings/data/app_data_export_service.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SecureStorage extends SecureStorageService {
  _SecureStorage({this.fail = false});

  final bool fail;
  bool cleared = false;

  @override
  Future<void> deleteAll() async {
    if (fail) {
      throw const SecureStorageFailure(code: 'locked', message: 'locked');
    }
    cleared = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const secret = 'SECRET_SENTINEL';
  final now = DateTime.utc(2026, 12, 31, 10);
  late AppDatabase db;
  late Directory directory;
  late DatabaseFiles databaseFiles;

  Future<void> exercise(int id, String name, {bool favourite = false}) => db
      .into(db.exercises)
      .insert(
        ExercisesCompanion.insert(
          id: Value(id),
          isCustom: Value(id < 0),
          source: id < 0 ? 'custom' : 'musclewiki',
          name: name,
          nameNormalized: name.toLowerCase(),
          primaryMusclesJson: '[]',
          muscleGroupsJson: '["Chest"]',
          modality: 'strength',
          gripsJson: '[]',
          stepsJson: '[]',
          isFavorite: Value(favourite),
          userNotes: Value(favourite ? 'Seat on 4' : null),
          demoMediaPath: Value(id < 0 ? 'media/$secret.jpg' : null),
          createdAt: now,
          updatedAt: now,
        ),
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    directory = await Directory.systemTemp.createTemp('aedify_erase_test');
    databaseFiles = DatabaseFiles(
      keyStore: DatabaseKeyStore(),
      directory: () async => directory,
    );
    await exercise(1, 'Bench Press', favourite: true);
    await exercise(2, 'Squat');
    await exercise(-1, 'My press');
    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: 'session',
            source: 'standalone',
            name: 'Push day',
            startedAt: now,
            status: 'completed',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.customStatement(
      "INSERT INTO chat_threads (id, title, source, created_at, updated_at) "
      "VALUES ('t', '$secret', 'chat', 0, 0)",
    );
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('every table is either exported or withheld on purpose', () {
    final names = {for (final table in db.allTables) table.actualTableName};
    expect(
      AppDataExportService.exported.union(AppDataExportService.withheld),
      names,
      reason: 'Decide whether a new table belongs in the user’s export.',
    );
    expect(
      AppDataExportService.exported.intersection(AppDataExportService.withheld),
      isEmpty,
    );
  });

  test(
    'exports readable records without secrets, paths or the library',
    () async {
      final bytes = await AppDataExportService(db).build(now: now);
      final text = utf8.decode(bytes);
      final document = jsonDecode(text) as Map<String, Object?>;
      final data = document['data']! as Map<String, Object?>;

      expect(document['format'], AppDataExportService.format);
      final session =
          (data['workout_sessions']! as List).single as Map<String, Object?>;
      expect(session['name'], 'Push day');
      expect(session['started_at'], now.toIso8601String());
      final exercises = (data['exercises']! as List)
          .cast<Map<String, Object?>>();
      expect(exercises.map((row) => row['name']), {'Bench Press', 'My press'});
      expect(
        exercises.firstWhere((row) => row['id'] == -1)['muscle_groups_json'],
        ['Chest'],
      );
      expect(text, isNot(contains(secret)));
      expect(text, isNot(contains('secure_key_alias')));
    },
  );

  test('erase removes user data and keeps a clean exercise library', () async {
    SharedPreferences.setMockInitialValues({
      PreferenceKey.exerciseViewChoices.key: '{}',
    });
    final storage = _SecureStorage();
    final files = LocalFileStore(basePath: directory.path);
    final photo = await files.fileAt(FileCategory.media, 'photo.jpg');
    await photo.writeAsString('x');
    final original = File(
      '${directory.path}/${DbConstants.unencryptedBackupFileName}',
    );
    await original.writeAsString('x');
    final preferences = PreferencesService();
    var cancelled = false;

    await AppDataEraser(
      database: db,
      databaseFiles: databaseFiles,
      secureStorage: storage,
      preferences: preferences,
      files: files,
      cancelNotifications: () async => cancelled = true,
    ).eraseAll();
    expect(cancelled, isTrue);

    expect(storage.cleared, isTrue);
    expect(await photo.exists(), isFalse);
    expect(await original.exists(), isFalse);
    expect(
      await preferences.getString(PreferenceKey.exerciseViewChoices),
      isNull,
    );
    for (final table in db.allTables) {
      if (AppDataEraser.keptTables.contains(table.actualTableName)) continue;
      expect(
        await db.select(table).get(),
        isEmpty,
        reason: table.actualTableName,
      );
    }
    final kept = await db.select(db.exercises).get();
    expect(kept.map((row) => row.id), unorderedEquals([1, 2]));
    expect(kept.any((row) => row.isFavorite || row.userNotes != null), isFalse);
  });

  test('a key-storage failure stops before any record is deleted', () async {
    await expectLater(
      AppDataEraser(
        database: db,
        databaseFiles: databaseFiles,
        secureStorage: _SecureStorage(fail: true),
        preferences: PreferencesService(),
        files: LocalFileStore(basePath: directory.path),
      ).eraseAll(),
      throwsA(isA<SecureStorageFailure>()),
    );
    expect(await db.select(db.workoutSessions).get(), hasLength(1));
  });

  test('the file picker result is reported without platform details', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = NativeAppDataExportDestination.channel;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const destination = NativeAppDataExportDestination();
    final bytes = Uint8List.fromList([1]);
    for (final (answer, expected) in [
      (true, AppDataExportResult.saved),
      (false, AppDataExportResult.cancelled),
    ]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'saveJson');
        return answer;
      });
      expect(await destination.save(bytes), expected);
    }
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: secret),
    );
    expect(await destination.save(bytes), AppDataExportResult.failed);
    expect(
      await destination.save(
        Uint8List(NativeAppDataExportDestination.maxBytes + 1),
      ),
      AppDataExportResult.tooLarge,
    );
  });
}
