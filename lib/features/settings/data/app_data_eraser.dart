import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/encryption/database_files.dart';
import 'package:aedify/core/notifications/local_notifications_host.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/core/storage/preferences_service.dart';
import 'package:aedify/core/storage/secure_storage_service.dart';
import 'package:drift/drift.dart';

/// Deletes everything the user put into the app (FR-9.4): records, files, API
/// keys, preferences and scheduled notifications.
///
/// The downloaded exercise library stays, so the app still works offline, but
/// favourites, avoided marks and notes on it are cleared. Every step can run
/// again, so a failed deletion is safe to retry.
class AppDataEraser {
  const AppDataEraser({
    required AppDatabase database,
    required DatabaseFiles databaseFiles,
    required SecureStorageService secureStorage,
    required PreferencesService preferences,
    required LocalFileStore files,
    Future<void> Function() cancelNotifications = _cancelNotifications,
  }) : _db = database,
       _databaseFiles = databaseFiles,
       _secureStorage = secureStorage,
       _preferences = preferences,
       _files = files,
       _cancel = cancelNotifications;

  final AppDatabase _db;
  final DatabaseFiles _databaseFiles;
  final SecureStorageService _secureStorage;
  final PreferencesService _preferences;
  final LocalFileStore _files;
  final Future<void> Function() _cancel;

  static Future<void> _cancelNotifications() async {
    if (!LocalNotificationsHost.supported) return;
    await LocalNotificationsHost.instance.plugin.cancelAll();
  }

  /// Downloaded or bookkeeping tables, which hold nothing about the user.
  static const keptTables = {
    'exercises',
    'exercise_videos',
    'library_meta',
    'schema_meta',
    'schema_migrations_log',
  };

  static const _fileCategories = [
    FileCategory.media,
    FileCategory.imports,
    FileCategory.exports,
    FileCategory.audioCache,
    FileCategory.temp,
  ];

  Future<void> eraseAll() => _erase(() async {
    await _eraseRecords();
    // One of these can be the unencrypted original.
    await _databaseFiles.deleteCopies();
  });

  /// For a database whose key is lost: its records can't be deleted one by
  /// one, so the file goes, and the exercise library with it.
  Future<void> eraseUnreadable() => _erase(_databaseFiles.deleteAll);

  Future<void> _erase(Future<void> Function() eraseDatabase) async {
    // Secrets first: they matter most if a later step fails.
    await _secureStorage.deleteAll();
    await _cancel();
    await eraseDatabase();
    for (final category in _fileCategories) {
      await _files.clearCategory(category);
    }
    await _files.ensureCoreDirectories();
    // Last, so onboarding only reopens once everything else is gone.
    await _preferences.clearAll();
  }

  Future<void> _eraseRecords() async {
    await _db.transaction(() async {
      for (final table in _db.allTables) {
        if (keptTables.contains(table.actualTableName)) continue;
        await _db.delete(table).go();
      }
      await (_db.delete(
        _db.exercises,
      )..where((row) => row.isCustom.equals(true))).go();
      await _db
          .update(_db.exercises)
          .write(
            const ExercisesCompanion(
              isFavorite: Value(false),
              isSubstitutedOut: Value(false),
              userNotes: Value(null),
            ),
          );
    });
    // Without this the deleted text stays readable inside the database file.
    await _db.customStatement('VACUUM');
  }
}
