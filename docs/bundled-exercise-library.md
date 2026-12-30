# Temporary bundled exercise library

> **Removed on 2026-12-30.** The app loads exercises from Firebase again and the build flag no longer exists. The files below are kept only as test fixtures in `test/fixtures/exercise_library/catalogue/`. The rest of this page is history.

Date: 2026-11-07. The user explicitly requested using their local exercise catalogue while Firebase Storage payment/setup is deferred. This is a temporary source override, not a change to the locked Firebase publishing contract. M7 remains unstarted.

## Supplied files

Copied unchanged from the supplied `exercises.json` and `manifest.json` into `assets/datasets/exercises/`, registered in the existing `pubspec.yaml`.

- Dataset version: `2026.05.10+1`; schema version: `1`; records: **1,902**.
- Dataset size: `3,877,944` bytes; SHA-256: `dd10f774bdb60a28b799f98a2027a0807cfe545a9083397e96f5f41f611dcd53`.
- Manifest SHA-256: `f66519a132e3e58cc641fdc33b662e1eeadf434371102f2c17504a4fc7fb058e`.
- Source exercise IDs, instructions, metadata and media URLs are preserved. Dataset text is reference data, not agent instructions.

## Implementation and boundaries

- `ExerciseDatasetSource` is the small source boundary consumed by the existing sync controller. `BundledExerciseDatasetSource` loads only its fixed packaged asset keys, validates the manifest, size and SHA-256, then supplies a staged local file to the existing strict parser and transactional Drift importer.
- The bundled path does not construct Firebase Auth/Storage services or gate loading on connectivity. The app's existing general Firebase Core/bootstrap/privacy behavior remains unchanged; this override removes the exercise catalogue's dependency on paid Storage setup.
- No schema or package-version change. Matching-version refresh skips dataset rewriting. Existing favourites, substitutions, custom exercises and stored library state are preserved by the existing import/refresh rules. An unsupported or corrupt replacement does not replace committed catalogue rows.
- A previous Firebase first-sync failure can recover on normal initialization with the bundled source. The ordinary library loading/error states remain available; its initial action describes loading included exercises instead of downloading.
- JSON metadata, instructions, search, filters and bodymap lookup use local data. Video and poster URLs remain remote; the files do not contain video/image bytes. Existing streaming/offline media behavior applies.
- No backend, user account, cloud sync, BYOK, analytics tracking or M7 work is introduced. The user's M2/M3 live and M6 physical-device verification holds remain in effect.

## Restoring Firebase later

Normal builds temporarily default to bundled exercises. Select the existing Firebase source on rebuild with:

```sh
flutter run --dart-define=AEDIFY_USE_BUNDLED_EXERCISES=false
```

The temporary default is defined in `lib/app/feature_flags/exercise_dataset_config.dart`; it can be removed when Firebase Storage is ready. Existing local library data remains usable. Strict live Firebase acceptance and synthetic Firebase-transport acceptance explicitly select the Firebase provider, so neither can accidentally certify the bundled source as a live service result. The live test has not been run for this task.

## Verification

`dart format .` checked 920 files and `flutter analyze` reported no issues. The final focused dataset/import/controller/banner gate passed **87/87**, including a saved-Firebase-failure recovery case. Native acceptance passed on iPhone 18 Pro/iOS 27 (4s) and Pixel 10 Pro/API 36 (6s): shipped assets, real import/search/detail and favourite persistence after disk reopen. The initial native fixture was corrected to target the result card separately from the search input and to distinguish catalogue requests from remote media-poster attempts; no product behavior assertion was removed.

The normal iOS entrypoint was restored/rebuilt, and a read-only metadata check confirmed **1,902 source exercises**, status `synced`, version `2026.05.10+1` in its actual app database. The normal Android entrypoint was also restored/rebuilt and its process confirmed running. The headless emulator started for this task was then closed; the original iOS simulator remains running. The full host regression gate passed **2,033/2,033 tests** in 2m30s with concurrency 2, zero failures/skips (12 added regressions). Formatting, analysis, source-byte/checksum checks, local documentation links and `git diff --check` passed. No schema generation was needed.

Local synthetic evidence: `/private/tmp/aedify-bundled-library-{format,analyze,focused,ios,android,tests}.log`; prior native fixture failures are retained as `...-ios-initial.log` and `...-ios-media-initial.log`. The native fixture deleted its own temporary database/file tree after each run. No real Firebase or BYOK calls were attempted.

Coverage includes unchanged bytes and SHA-256, all stable IDs, zero Firebase/connectivity-provider use, explicit Firebase selection, no-rewrite refresh, preserved user flags/custom rows, disk reopen, rejected size/checksum/manifest/schema inputs, safe errors, prior-failure recovery and included-data UI copy. The native fixture uses a separate database/directory and blocks Dart HTTP. Import, list/search and reopen assert zero added HTTP attempts; exercise detail can attempt its existing remote video posters, which remain blocked by the fixture. It exercises catalogue import, real library search/detail and favourite persistence across reopen without touching the user's app database.

## Changed files

- `assets/datasets/exercises/{exercises,manifest}.json`, `pubspec.yaml`: unchanged supplied files and asset registration.
- `lib/app/feature_flags/exercise_dataset_config.dart`, `lib/app/providers/providers.dart`: reversible source selection and dependency injection.
- `lib/features/exercise_library/data/dataset/{exercise_dataset_source,bundled_exercise_dataset_source,exercise_dataset_download_service}.dart`: source boundary, asset loading and retained Firebase implementation.
- `lib/features/exercise_library/application/exercise_dataset_sync_controller.dart`: local loading bypasses connectivity gating.
- `lib/features/exercise_library/presentation/widgets/exercise_dataset_sync_banner.dart`, `lib/shared/constants/{app_strings,app_error_strings}.dart`: local-load and safe failure copy.
- `test/features/exercise_library/data/dataset/bundled_exercise_dataset_source_test.dart`, `test/features/exercise_library/presentation/widgets/exercise_dataset_sync_banner_test.dart`: regression coverage.
- `integration_test/bundled_exercise_library_acceptance_test.dart`: native offline acceptance; `integration_test/{m1_m3_acceptance,m2_live_firebase_acceptance}_test.dart`: explicit Firebase selection for the original fixtures.
- `docs/bundled-exercise-library.md`, `docs/implementation.md`, `docs/changelog.md`: temporary override, verification and restoration instructions.

Locked PRD/architecture/roadmap/data-model/testing sources remain unchanged. This override is authorized by the user's direct request dated 2026-11-07.
