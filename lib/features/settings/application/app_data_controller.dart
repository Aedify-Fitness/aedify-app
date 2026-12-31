import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/settings/data/app_data_eraser.dart';
import 'package:aedify/features/settings/data/app_data_export_destination.dart';
import 'package:aedify/features/settings/data/app_data_export_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppDataActivity { idle, exporting, deleting }

/// Runs "export all data" and "delete all data", one at a time.
class AppDataController extends Notifier<AppDataActivity> {
  static final provider = NotifierProvider<AppDataController, AppDataActivity>(
    AppDataController.new,
  );

  static final exportServiceProvider = Provider(
    (ref) => AppDataExportService(ref.watch(AppProviders.appDatabaseProvider)),
  );
  static final destinationProvider = Provider<AppDataExportDestination>(
    (_) => const NativeAppDataExportDestination(),
  );
  static final eraserProvider = Provider(
    (ref) => AppDataEraser(
      database: ref.watch(AppProviders.appDatabaseProvider),
      databaseFiles: ref.watch(AppProviders.databaseFilesProvider),
      secureStorage: ref.watch(AppProviders.secureStorageProvider),
      preferences: ref.watch(AppProviders.preferencesServiceProvider),
      files: ref.watch(AppProviders.localFileStoreProvider),
    ),
  );

  static final _logger = AppLogger(name: 'AppDataController');

  @override
  AppDataActivity build() => AppDataActivity.idle;

  Future<AppDataExportResult> export() async {
    if (state != AppDataActivity.idle) return AppDataExportResult.cancelled;
    state = AppDataActivity.exporting;
    try {
      final bytes = await ref
          .read(exportServiceProvider)
          .build(now: DateTime.now());
      return await ref.read(destinationProvider).save(bytes);
    } catch (error) {
      // Type only: a database error can quote the row it failed on.
      _logger.error('export failed — ${error.runtimeType}');
      return AppDataExportResult.failed;
    } finally {
      state = AppDataActivity.idle;
    }
  }

  /// Whether everything was deleted. On false the user can try again.
  Future<bool> deleteAll() => _delete((eraser) => eraser.eraseAll());

  /// The same for a database that can no longer be unlocked.
  Future<bool> deleteUnreadable() =>
      _delete((eraser) => eraser.eraseUnreadable());

  Future<bool> _delete(Future<void> Function(AppDataEraser) erase) async {
    if (state != AppDataActivity.idle) return false;
    state = AppDataActivity.deleting;
    try {
      await erase(ref.read(eraserProvider));
      return true;
    } catch (error) {
      _logger.error('deleteAll failed — ${error.runtimeType}');
      return false;
    } finally {
      state = AppDataActivity.idle;
    }
  }
}
