import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/shared/constants/db_constants.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/enums/library_sync_status.dart';
import 'package:aedify/core/logging/app_logger.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_failure.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_service.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_manifest.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_parser.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_library_importer.dart';
import 'package:aedify/shared/constants/app_error_codes.dart';

class ExerciseDatasetSyncController
    extends AsyncNotifier<ExerciseDatasetSyncState> {
  static final _logger = AppLogger(name: 'ExerciseDatasetSyncController');

  static const _updateRequiredCode = 'unsupportedAppSchema';

  Future<ExerciseDatasetUpdateResult>? _updating;

  @override
  Future<ExerciseDatasetSyncState> build() async {
    final dao = ref.read(AppProviders.libraryMetaDaoProvider);
    final meta = await dao.getLibraryMeta();
    if (meta == null) {
      return const ExerciseDatasetSyncState.neverSynced();
    }
    final status = LibrarySyncStatus.fromValue(meta.syncStatus);
    return ExerciseDatasetSyncState(
      phase: _phaseForStatus(status),
      libraryVersion: meta.libraryVersion,
      schemaVersion: meta.schemaVersion,
      exerciseCount: meta.exerciseCount,
      isOffline: !ref.read(AppProviders.networkStatusProvider).isOnline,
    );
  }

  ExerciseDatasetSyncPhase _phaseForStatus(LibrarySyncStatus status) {
    switch (status) {
      case LibrarySyncStatus.synced:
        return ExerciseDatasetSyncPhase.synced;
      case LibrarySyncStatus.failed:
        return ExerciseDatasetSyncPhase.failed;
      case LibrarySyncStatus.syncing:
      case LibrarySyncStatus.neverSynced:
        return ExerciseDatasetSyncPhase.neverSynced;
    }
  }

  /// First launch downloads the library. Later launches only look for a newer
  /// dataset, without holding up startup or touching a library that works.
  Future<void> initialize() async {
    final buildResult = await future;
    if (buildResult.isSynced) {
      unawaited(checkForUpdates());
      return;
    }
    await _runSync();
  }

  /// Replaces the saved library when the published dataset is newer.
  Future<ExerciseDatasetUpdateResult> checkForUpdates() => _update();

  /// Downloads the published dataset again even when its version matches.
  Future<ExerciseDatasetUpdateResult> refresh() => _update(force: true);

  Future<void> retry() async {
    state = const AsyncLoading();
    await _runSync();
  }

  /// Updates a library that is already usable. Any failure leaves the saved
  /// exercises and the synced state as they were.
  Future<ExerciseDatasetUpdateResult> _update({bool force = false}) async {
    final running = _updating;
    if (running != null) return running;
    final work = _runUpdate(force: force);
    _updating = work;
    try {
      return await work;
    } finally {
      _updating = null;
    }
  }

  Future<ExerciseDatasetUpdateResult> _runUpdate({required bool force}) async {
    ExerciseDatasetSyncState? saved;
    try {
      final current = await future;
      final dao = ref.read(AppProviders.libraryMetaDaoProvider);
      if (!current.hasLibrary ||
          !_hasLocalDataset(await dao.getLibraryMeta())) {
        await _runSync();
        if (!ref.mounted) return ExerciseDatasetUpdateResult.failed;
        final next = state.asData?.value;
        if (next?.isSynced == true) return ExerciseDatasetUpdateResult.updated;
        return next?.isOffline == true
            ? ExerciseDatasetUpdateResult.offline
            : ExerciseDatasetUpdateResult.failed;
      }
      saved = current;
      final service = ref.read(
        AppProviders.exerciseDatasetDownloadServiceProvider,
      );
      final importer = ref.read(AppProviders.exerciseLibraryImporterProvider);
      if (!await ref.read(AppProviders.networkStatusProvider).check()) {
        return ExerciseDatasetUpdateResult.offline;
      }
      final manifest = await service.fetchManifest();
      if (!ref.mounted) return ExerciseDatasetUpdateResult.failed;
      if (!_isSupported(service, manifest)) {
        state = AsyncData(
          current.copyWith(
            phase: ExerciseDatasetSyncPhase.updateRequired,
            failure: const ExerciseDatasetSyncFailure(
              code: _updateRequiredCode,
              message: AppErrorStrings.datasetUpdateRequired,
              retryable: false,
            ),
          ),
        );
        return ExerciseDatasetUpdateResult.appUpdateRequired;
      }
      if (!force && manifest.datasetVersion == current.libraryVersion) {
        return ExerciseDatasetUpdateResult.upToDate;
      }
      final result = await _downloadAndImport(
        service: service,
        importer: importer,
        base: current,
      );
      if (ref.mounted) state = AsyncData(result);
      return ExerciseDatasetUpdateResult.updated;
    } catch (error) {
      _logger.error('_runUpdate — kept the saved library', error: error);
      if (saved != null && ref.mounted) state = AsyncData(saved);
      return ExerciseDatasetUpdateResult.failed;
    }
  }

  bool _isSupported(
    ExerciseDatasetDownloadService service,
    ExerciseDatasetManifest manifest,
  ) =>
      service.hasCompatibleMinimumAppSchema(manifest) &&
      manifest.active.schemaVersion ==
          DbConstants.supportedExerciseDatasetSchemaVersion;

  /// Downloads, parses and imports the active dataset, reporting progress in
  /// [state] on top of [base]. The import is one transaction.
  Future<ExerciseDatasetSyncState> _downloadAndImport({
    required ExerciseDatasetDownloadService service,
    required ExerciseLibraryImporter importer,
    required ExerciseDatasetSyncState base,
  }) async {
    final dao = ref.read(AppProviders.libraryMetaDaoProvider);
    var shown = -1;
    void show(double progress) {
      final percent = (progress * 100).floor();
      if (percent <= shown || !ref.mounted) return;
      shown = percent;
      state = AsyncData(
        base.copyWith(
          phase: ExerciseDatasetSyncPhase.downloading,
          downloadProgress: progress,
        ),
      );
    }

    show(0);
    _logger.info('_downloadAndImport — phase: downloading');
    final download = await service.downloadActiveDataset(onProgress: show);
    if (ref.mounted) {
      state = AsyncData(
        base.copyWith(
          phase: ExerciseDatasetSyncPhase.importing,
          manifest: download.manifest,
          clearDownloadProgress: true,
        ),
      );
    }
    _logger.info('_downloadAndImport — phase: importing');
    final file = File(download.localAbsolutePath);
    final dataset = const ExerciseDatasetParser().parse(
      rawJson: await file.readAsString(),
      supportedSchemaVersion: DbConstants.supportedExerciseDatasetSchemaVersion,
      minimumSupportedAppSchemaVersion:
          download.manifest.active.minimumSupportedAppSchemaVersion,
    );
    final imported = await importer.importDataset(
      dataset: dataset,
      manifest: download.manifest,
      downloadedAt: download.downloadedAt,
    );
    _logger.info(
      '_downloadAndImport — import complete',
      metadata: {'exercises': imported.importedExerciseCount},
    );
    final meta = await dao.getLibraryMeta();
    return ExerciseDatasetSyncState(
      phase: ExerciseDatasetSyncPhase.synced,
      manifest: download.manifest,
      libraryVersion: imported.libraryVersion,
      schemaVersion: meta?.schemaVersion,
      exerciseCount: meta?.exerciseCount,
      downloadProgress: 1,
    );
  }

  Future<void> clearFailure() async {
    final dao = ref.read(AppProviders.libraryMetaDaoProvider);
    final current = await future;
    if (current.isSynced || !_hasLocalDataset(await dao.getLibraryMeta())) {
      return;
    }
    await dao.setSyncStatus(syncStatus: LibrarySyncStatus.synced);
    state = AsyncData(
      current.copyWith(
        phase: ExerciseDatasetSyncPhase.synced,
        clearFailure: true,
      ),
    );
  }

  bool _hasLocalDataset(LibraryMetaData? meta) =>
      meta != null &&
      meta.exerciseCount > 0 &&
      meta.libraryVersion != null &&
      meta.schemaVersion == DbConstants.supportedExerciseDatasetSchemaVersion;

  Future<void> _runSync() async {
    _logger.info('_runSync — start');
    final dao = ref.read(AppProviders.libraryMetaDaoProvider);
    final networkStatus = ref.read(AppProviders.networkStatusProvider);
    final downloadService = ref.read(
      AppProviders.exerciseDatasetDownloadServiceProvider,
    );
    final importer = ref.read(AppProviders.exerciseLibraryImporterProvider);

    final isOnline = await networkStatus.check();
    if (!isOnline) {
      _logger.info('_runSync — offline, checking local meta');
      final meta = await dao.getLibraryMeta();
      if (!_hasLocalDataset(meta)) {
        state = AsyncData(
          const ExerciseDatasetSyncState(
            phase: ExerciseDatasetSyncPhase.unavailableOffline,
            isOffline: true,
          ),
        );
        return;
      }
      state = AsyncData(
        ExerciseDatasetSyncState(
          phase: ExerciseDatasetSyncPhase.synced,
          libraryVersion: meta!.libraryVersion,
          schemaVersion: meta.schemaVersion,
          exerciseCount: meta.exerciseCount,
          isOffline: true,
        ),
      );
      return;
    }

    try {
      state = AsyncData(
        const ExerciseDatasetSyncState(
          phase: ExerciseDatasetSyncPhase.checkingManifest,
        ),
      );
      _logger.info('_runSync — phase: checkingManifest');
      await dao.setSyncStatus(syncStatus: LibrarySyncStatus.syncing);

      final manifest = await downloadService.fetchManifest();
      final meta = await dao.getLibraryMeta();

      if (!_isSupported(downloadService, manifest)) {
        throw const ExerciseDatasetDownloadFailure(
          code: ExerciseDatasetDownloadFailureCode.unsupportedAppSchema,
          message: AppErrorStrings.datasetUpdateRequired,
          retryable: false,
        );
      }

      // Short-circuit if the local dataset version matches the manifest version
      if (_hasLocalDataset(meta) &&
          meta!.libraryVersion == manifest.datasetVersion) {
        _logger.info(
          '_runSync — local version matches manifest, skipping download',
        );
        final version = meta.libraryVersion ?? '';
        await dao.updateManifestMetadata(
          libraryVersion: version,
          schemaVersion: meta.schemaVersion,
          exerciseCount: meta.exerciseCount,
          downloadedAt: meta.downloadedAt ?? DateTime.now(),
          manifestLastUpdatedAt: DateTime.now(),
        );
        await dao.setSyncStatus(syncStatus: LibrarySyncStatus.synced);
        state = AsyncData(
          ExerciseDatasetSyncState(
            phase: ExerciseDatasetSyncPhase.synced,
            manifest: manifest,
            libraryVersion: meta.libraryVersion,
            schemaVersion: meta.schemaVersion,
            exerciseCount: meta.exerciseCount,
          ),
        );
        return;
      }

      final result = await _downloadAndImport(
        service: downloadService,
        importer: importer,
        base: const ExerciseDatasetSyncState(
          phase: ExerciseDatasetSyncPhase.downloading,
        ),
      );
      state = AsyncData(result);
      _logger.info('_runSync — phase: synced');
    } on ExerciseDatasetDownloadFailure catch (e) {
      _logger.error('_runSync — download failure', error: e);
      final retryable = e.retryable;
      final isUnsupported =
          e.code == ExerciseDatasetDownloadFailureCode.unsupportedAppSchema;

      await dao.setSyncStatus(
        syncStatus: LibrarySyncStatus.failed,
        errorCode: e.code.name,
        errorMessage: e.message,
      );

      state = AsyncData(
        ExerciseDatasetSyncState(
          phase: isUnsupported
              ? ExerciseDatasetSyncPhase.updateRequired
              : ExerciseDatasetSyncPhase.failed,
          failure: ExerciseDatasetSyncFailure(
            code: e.code.name,
            message: e.message,
            retryable: retryable,
          ),
        ),
      );
    } catch (e) {
      _logger.error('_runSync — unexpected error', error: e);
      await dao.setSyncStatus(
        syncStatus: LibrarySyncStatus.failed,
        errorCode: AppErrorCodes.unknown,
        errorMessage: AppErrorStrings.downloadFailedMessage,
      );

      state = AsyncData(
        ExerciseDatasetSyncState(
          phase: ExerciseDatasetSyncPhase.failed,
          failure: ExerciseDatasetSyncFailure(
            code: AppErrorCodes.unknown,
            message: AppErrorStrings.downloadFailedMessage,
            retryable: true,
          ),
        ),
      );
    }
  }
}
