import 'dart:convert';
import 'dart:io';
import 'package:aedify/app/providers/providers.dart';
import 'package:aedify/core/db/app_database.dart';
import 'package:aedify/core/db/enums/library_sync_status.dart';
import 'package:aedify/core/firebase/firebase_auth_service.dart';
import 'package:aedify/core/firebase/firebase_storage_client.dart';
import 'package:aedify/core/storage/local_file_store.dart';
import 'package:aedify/features/exercise_library/application/exercise_dataset_sync_state.dart';
import 'package:aedify/features/exercise_library/data/dataset/bundled_exercise_dataset_source.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_failure.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_download_service.dart';
import 'package:aedify/features/exercise_library/data/dataset/exercise_dataset_parser.dart';
import 'package:aedify/features/exercise_library/domain/exercise_filter_state.dart';
import 'package:aedify/shared/constants/app_error_strings.dart';
import 'package:aedify/shared/domain/exercise_modality.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDatabase db;
  late ProviderContainer container;
  late _Assets assets;
  late LocalFileStore files;
  late BundledExerciseDatasetSource source;
  late Uint8List shippedBytes;
  late Map<String, Object?> shippedManifest;

  setUpAll(() async {
    final data = await rootBundle.load(
      BundledExerciseDatasetSource.datasetAsset,
    );
    shippedBytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    shippedManifest =
        jsonDecode(
              await rootBundle.loadString(
                BundledExerciseDatasetSource.manifestAsset,
              ),
            )
            as Map<String, Object?>;
  });
  setUp(() async {
    root = await Directory.systemTemp.createTemp('aedify_bundle_');
    files = LocalFileStore(basePath: root.path);
    db = AppDatabase(NativeDatabase(File(p.join(root.path, 'fixture.sqlite'))));
    assets = _Assets(shippedManifest, shippedBytes);
    source = BundledExerciseDatasetSource(fileStore: files, assets: assets);
    container = ProviderContainer(
      overrides: [
        AppProviders.appDatabaseProvider.overrideWithValue(db),
        AppProviders.localFileStoreProvider.overrideWithValue(files),
        AppProviders.exerciseDatasetDownloadServiceProvider.overrideWith(
          (_) => source,
        ),
        AppProviders.firebaseAuthServiceProvider.overrideWith(
          (_) => throw StateError('Firebase auth must not be constructed'),
        ),
        AppProviders.firebaseStorageClientProvider.overrideWith(
          (_) => throw StateError('Firebase storage must not be constructed'),
        ),
        AppProviders.networkStatusProvider.overrideWith(
          (_) => throw StateError(
            'A bundled catalogue must not check connectivity',
          ),
        ),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
    await root.delete(recursive: true);
  });
  Future<ExerciseDatasetSyncState> sync() async {
    await container
        .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
        .initialize();
    return container
        .read(AppProviders.exerciseDatasetSyncControllerProvider)
        .requireValue;
  }

  test(
    'shipped assets match the supplied checksum and strict parser accepts all 1902 stable IDs',
    () async {
      final source = BundledExerciseDatasetSource(fileStore: files);
      final result = await source.downloadActiveDataset();
      final copied = await File(result.localAbsolutePath).readAsBytes();
      expect(source.requiresNetwork, isFalse);
      expect(copied.length, 3877944);
      expect(
        sha256.convert(copied).toString(),
        'dd10f774bdb60a28b799f98a2027a0807cfe545a9083397e96f5f41f611dcd53',
      );
      final dataset = const ExerciseDatasetParser().parse(
        rawJson: utf8.decode(copied),
        supportedSchemaVersion: 1,
        minimumSupportedAppSchemaVersion: 1,
      );
      expect(dataset.exercises.length, result.manifest.exerciseCount);
      expect(dataset.exercises.length, 1902);
      final originalIds =
          (jsonDecode(utf8.decode(shippedBytes))['exercises'] as List)
              .map((e) => e['id'])
              .toList();
      expect(dataset.exercises.map((e) => e.id), originalIds);
      expect(dataset.exercises.map((e) => e.id).toSet(), hasLength(1902));
    },
  );

  test(
    'first import works without Firebase/connectivity and exposes searchable local details',
    () async {
      final state = await sync();
      expect(state.phase, ExerciseDatasetSyncPhase.synced);
      expect(state.libraryVersion, '2026.05.10+1');
      expect(state.exerciseCount, 1902);
      expect(assets.datasetLoads, 1);
      final repo = container.read(AppProviders.exerciseRepositoryProvider);
      final found = await repo.searchExercises(
        const ExerciseFilterState(searchQuery: 'Barbell Curl'),
      );
      expect(found.any((e) => e.id == 1), isTrue);
      final detail = await repo.getExerciseDetail(1);
      expect(detail, isNotNull);
      expect(detail!.name, 'Barbell Curl');
      expect(
        (await db.select(db.exerciseVideos).get()).length,
        greaterThan(1902),
      );
      for (final modality in ExerciseModality.values) {
        final rows = await repo.searchExercises(
          ExerciseFilterState(modality: modality),
        );
        if (rows.isNotEmpty) {
          expect(rows.every((row) => row.modality == modality), isTrue);
        }
      }
    },
  );

  test(
    'a saved Firebase failure recovers through bundled initialization',
    () async {
      final dao = container.read(AppProviders.libraryMetaDaoProvider);
      await dao.setSyncStatus(
        syncStatus: LibrarySyncStatus.failed,
        errorCode: 'authFailed',
        errorMessage: 'Synthetic previous failure',
      );
      expect((await sync()).phase, ExerciseDatasetSyncPhase.synced);
      final meta = await dao.getLibraryMeta();
      expect(meta!.exerciseCount, 1902);
      expect(meta.lastSyncErrorCode, isNull);
      expect(meta.lastSyncErrorMessage, isNull);
    },
  );

  test(
    'default provider chooses bundled assets without constructing Firebase services',
    () async {
      final defaults = ProviderContainer(
        overrides: [
          AppProviders.localFileStoreProvider.overrideWithValue(files),
          AppProviders.firebaseAuthServiceProvider.overrideWith(
            (_) => throw StateError('Firebase auth is not needed'),
          ),
          AppProviders.firebaseStorageClientProvider.overrideWith(
            (_) => throw StateError('Firebase storage is not needed'),
          ),
        ],
      );
      addTearDown(defaults.dispose);
      expect(
        defaults.read(AppProviders.useBundledExerciseDatasetProvider),
        isTrue,
      );
      expect(
        defaults.read(AppProviders.exerciseDatasetDownloadServiceProvider),
        isA<BundledExerciseDatasetSource>(),
      );
    },
  );

  test('Firebase source remains explicitly selectable', () {
    final firebase = ProviderContainer(
      overrides: [
        AppProviders.useBundledExerciseDatasetProvider.overrideWithValue(false),
        AppProviders.localFileStoreProvider.overrideWithValue(files),
        AppProviders.firebaseAuthServiceProvider.overrideWithValue(_Auth()),
        AppProviders.firebaseStorageClientProvider.overrideWithValue(
          _Storage(),
        ),
      ],
    );
    addTearDown(firebase.dispose);
    expect(
      firebase.read(AppProviders.exerciseDatasetDownloadServiceProvider),
      isA<ExerciseDatasetDownloadService>(),
    );
    expect(
      firebase
          .read(AppProviders.exerciseDatasetDownloadServiceProvider)
          .requiresNetwork,
      isTrue,
    );
  });

  test(
    'unchanged bundled refresh preserves rows, favourites, substitutions and custom entries',
    () async {
      expect((await sync()).isSynced, isTrue);
      await (db.update(db.exercises)..where((e) => e.id.equals(1))).write(
        const ExercisesCompanion(
          isFavorite: Value(true),
          isSubstitutedOut: Value(true),
          userNotes: Value('SYNTHETIC_PRIVATE_NOTE'),
        ),
      );
      await db.customStatement(
        "INSERT INTO exercises(id,is_custom,source,name,name_normalized,primary_muscles_json,muscle_groups_json,modality,grips_json,steps_json,created_at,updated_at) VALUES(-1,1,'custom','Synthetic custom','synthetic custom','[]','[]','strength','[]','[]',1,1)",
      );
      final before = await db
          .customSelect('SELECT * FROM exercises ORDER BY id')
          .get();
      await container
          .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
          .refresh();
      final after = await db
          .customSelect('SELECT * FROM exercises ORDER BY id')
          .get();
      expect(after.map((row) => row.data), before.map((row) => row.data));
      expect(assets.datasetLoads, 1);
    },
  );

  test(
    'file-backed library survives restart without reading the asset payload again',
    () async {
      expect((await sync()).isSynced, isTrue);
      container.dispose();
      await db.close();
      db = AppDatabase(
        NativeDatabase(File(p.join(root.path, 'fixture.sqlite'))),
      );
      container = ProviderContainer(
        overrides: [
          AppProviders.appDatabaseProvider.overrideWithValue(db),
          AppProviders.exerciseDatasetDownloadServiceProvider.overrideWithValue(
            BundledExerciseDatasetSource(
              fileStore: files,
              assets: _Assets({}, Uint8List(0)),
            ),
          ),
          AppProviders.networkStatusProvider.overrideWith(
            (_) => throw StateError('Connectivity is not needed after restart'),
          ),
        ],
      );
      expect((await sync()).exerciseCount, 1902);
      expect((await db.select(db.exercises).get()).length, 1902);
    },
  );

  for (final corruption in ['size', 'checksum']) {
    test(
      'rejects $corruption corruption before creating library rows',
      () async {
        final manifest =
            jsonDecode(jsonEncode(shippedManifest)) as Map<String, Object?>;
        final active = manifest['active']! as Map<String, Object?>;
        if (corruption == 'size') {
          active['size_bytes'] = 1;
        } else {
          active['sha256'] = '0' * 64;
        }
        source = BundledExerciseDatasetSource(
          fileStore: files,
          assets: _Assets(manifest, shippedBytes),
        );
        container.invalidate(
          AppProviders.exerciseDatasetDownloadServiceProvider,
        );
        final state = await sync();
        expect(state.phase, ExerciseDatasetSyncPhase.failed);
        expect(
          state.failure!.code,
          corruption == 'size' ? 'sizeMismatch' : 'checksumMismatch',
        );
        expect(
          state.failure!.message,
          AppErrorStrings.bundledExerciseLibraryUnavailable,
        );
        expect(await db.select(db.exercises).get(), isEmpty);
      },
    );
  }

  test(
    'unsupported replacement retains the already committed local catalogue',
    () async {
      expect((await sync()).isSynced, isTrue);
      final manifest =
          jsonDecode(jsonEncode(shippedManifest)) as Map<String, Object?>;
      (manifest['active']!
              as Map<String, Object?>)['minimum_supported_app_schema_version'] =
          99;
      source = BundledExerciseDatasetSource(
        fileStore: files,
        assets: _Assets(manifest, shippedBytes),
      );
      container.invalidate(AppProviders.exerciseDatasetDownloadServiceProvider);
      await container
          .read(AppProviders.exerciseDatasetSyncControllerProvider.notifier)
          .refresh();
      final state = container
          .read(AppProviders.exerciseDatasetSyncControllerProvider)
          .requireValue;
      expect(state.phase, ExerciseDatasetSyncPhase.updateRequired);
      expect((await db.select(db.exercises).get()).length, 1902);
    },
  );

  test(
    'invalid asset manifests fail with safe copy instead of raw content',
    () async {
      final source = BundledExerciseDatasetSource(
        fileStore: files,
        assets: _Assets({'PRIVATE_MANIFEST': 'not a contract'}, shippedBytes),
      );
      await expectLater(
        source.fetchManifest(),
        throwsA(
          isA<ExerciseDatasetDownloadFailure>().having(
            (e) => e.message,
            'safe message',
            AppErrorStrings.bundledExerciseLibraryUnavailable,
          ),
        ),
      );
    },
  );
}

class _Assets extends CachingAssetBundle {
  _Assets(Map<String, Object?> manifest, this.dataset)
    : manifest = Uint8List.fromList(utf8.encode(jsonEncode(manifest)));
  final Uint8List manifest;
  final Uint8List dataset;
  int datasetLoads = 0;
  @override
  Future<ByteData> load(String key) async {
    if (key == BundledExerciseDatasetSource.manifestAsset) {
      return ByteData.sublistView(manifest);
    }
    if (key == BundledExerciseDatasetSource.datasetAsset) {
      datasetLoads++;
      return ByteData.sublistView(dataset);
    }
    throw StateError('Unexpected asset');
  }
}

class _Auth implements FirebaseAuthService {
  @override
  Future<void> ensureAnonymousSignIn() async {}
}

class _Storage implements FirebaseStorageClient {
  @override
  Future<String> getText(String remotePath) async =>
      throw StateError('Not used');
  @override
  Future<void> downloadToFile({
    required String remotePath,
    required String localPath,
  }) async => throw StateError('Not used');
}
