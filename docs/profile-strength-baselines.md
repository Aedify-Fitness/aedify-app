# Profile max lifts in analytics

Updated 2026-11-07. User-requested correction within the accepted M0–M6 implementation; M7 remains unstarted.

The optional bench press, squat and deadlift 1RM fields now refer to the exact catalogue exercises. Stats presents saved values under **Starting strength**, including before any workout has been logged. Each entry opens that exercise's existing analytics route. Its strength chart includes the entered max on its saved date, with explicit user-entered provenance; later working-set estimates remain separate evidence.

| Profile field | Exercise | Catalogue ID | Preserved anchor row ID |
| --- | --- | --- | --- |
| Bench press 1RM | Barbell Bench Press | 4 | `known_1rm_1` |
| Squat 1RM | Barbell Squat | 8 | `known_1rm_5` |
| Deadlift 1RM | Barbell Deadlift | 39 | `known_1rm_6` |

The original implementation mistakenly used placeholder exercise IDs 1, 5 and 6. Schema v22 corrects only those three profile-owned, user-entered known-1RM rows with their original placeholder links and no source set log. It preserves row IDs, values, timestamps and all other data. No table shape, package, dataset or native configuration change is required; generated Drift files are unchanged.

Onboarding completion and profile edits use a shared transactional writer. An unchanged max keeps its recorded date; an explicit change uses the new save date. Clearing an optional profile field now clears the persisted max and removes its analytics baseline. Completed onboarding reloads the saved max fields. Unfinished onboarding drafts retain their existing persistence behavior.

The query joins actual local catalogue rows, updates when anchors/catalogue change, excludes missing/deleted/custom exercises and invalid, empty or unrelated anchors, and returns a minimal feature DTO. Failures show the existing safe retry state. Catalogue import runs during normal bootstrap; no Firebase or additional network service is required with the temporary bundled source.

Baseline cards remain visible regardless of the selected chart range. Chart points respect their saved dates and the selected range; use **All time** for older values. A max entered after existing workout history is not backdated. The previous implementation overwrote `logged_at` on profile saves, so an earlier entry date cannot be reconstructed; the migration preserves the date actually stored. Profile anchors hold the current entered value rather than a revision history.

No synthetic workouts or set logs are created. Working-set metrics, Epley calculations, PR detection, plateau detection, volume, adherence and CSV source data are unchanged. Values remain local and canonical in kg; display follows the saved kg/lb preference.

## Changed files

- `lib/shared/domain/profile_strength_lift.dart`, `lib/core/db/profile_strength_anchor_writer.dart`, `lib/core/db/app_database.dart`: canonical identities, shared writer, bounded data migration.
- `lib/features/onboarding/data/drift_onboarding_repository.dart`, `lib/features/profile/data/drift_profile_repository.dart`, `lib/features/profile/presentation/profile_screen.dart`: save/read/clear behavior.
- `lib/features/analytics/domain/strength_baseline.dart`, `data/strength_baseline_repository.dart`, `application/strength_baseline_providers.dart`, `application/strength_baseline_trend.dart`, `presentation/widgets/strength_baseline_panel.dart`: local baseline reads, reactive state, chronological trend and shared cards.
- Existing analytics strings, view providers, chart DTO/widget, Stats and exercise-history screens: refresh, navigation and labeled chart evidence.
- Analytics baseline repository/trend tests, analytics screen tests, profile clearing tests and onboarding rollback regression. Current schema expectations updated in database, plateau and progress-media tests.
- `integration_test/profile_strength_baselines_test.dart`: isolated file-backed native acceptance using the real bundled catalogue, onboarding save, simulated v21 migration/reopen, all three analytics links and no fabricated training rows. Firebase providers throw if touched; Dart HTTP is blocked. Synthetic screen captures are temporary device files.
- `docs/changelog.md`, `docs/implementation.md`, this file: implementation and verification records.

## Verification

- `dart format .`: 930 files formatted/checked.
- `flutter analyze`: clean (11.5s).
- `flutter test`: **2,048/2,048 passed**, zero failures/skips (1m27s).
- Native migration/reopen and all three exercise links passed on iOS (13s) and Android (15s), with the real 1,902-record bundled catalogue, zero Dart HTTP attempts and no Firebase provider access.
- Host widget coverage includes kg/lb, light/dark, 320px and doubled text, plus safe retry states and clearing all three optional profile fields.
- Synthetic dashboard and exercise-chart captures visually reviewed. Baseline-only chart copy describes a starting max without claiming a logged workout. Both normal entrypoints restored/rebuilt; actual iOS metadata confirms schema v22 and 1,902 catalogue rows. The owned headless Android emulator was closed. Existing platform plugin migration notices remain unchanged; no dependencies were modified.

M2/M3 live Firebase/real-key BYOK checks and M6 physical-device checks remain held by the user. No later milestone work was started.
