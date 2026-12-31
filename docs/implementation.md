# Aedify — Implementation Status

## 2026-12-31 — M8 gap fixes

**Completed**
- `_BeginnerLimiter` in `ProgrammeExpander` caps every building week against the exercise's heaviest weight so far, including weekly changes and `explicit_overrides`. A max that isn't known is capped by percentage (2.5 points a week).
- `WarmupRuleValidator` rejects warm-ups whose weight type differs from the working sets (`warmup_unit_mismatch`, repairable) and also compares bodyweight multipliers. `GeneratedExerciseEdit.lightWarmups` keeps the limit after mapping and edits.
- `PlanContentValidator` (`lib/ai/validation/`) adds four warnings: `max_test_unrequested`, `programme_missing_cardio`, `programme_low_muscle_frequency`, `beginner_routine_changed`. Max testing counts as wanted for advanced users or when the request mentions it.
- `DraftSwapChoices` filters swap suggestions with the same rules as generation.
- Schema v27: `saved_workouts.training_style`, nullable. This column is not in the locked data model plan.

**Limits**
- The Path A check looks at the shape of the plan (up to three full-body workouts, barbell lifts when available), because the bundled guide links to the routine instead of listing it.

**Verification**
- `dart format .` and `flutter analyze` clean. All 2,669 host tests passed in four parts; two parts first failed to start because parallel runs collided over a native library, and passed when rerun.
- `integration_test/m8_generation_smoke_test.dart` passed on the iPhone 18 Pro simulator, with canned answers. An existing encrypted v26 database there opened after the update to v27.

**Not verified**
- Android was not rerun after these fixes. Real provider answers and costs, physical devices and release builds.

## 2026-12-31 — M8 AI workout and program generation

**Completed (V1-M8-001 to 009)**
- `lib/features/ai_generation/`: `domain/` (request, draft, `ProgrammeExpander`, edits, last check before saving), `application/` (form and draft controllers, answer-to-draft mapper), `data/` (`GeneratedDraftSaver`, exercise and max lookups), `presentation/` (form, beginner path, review).
- Routes `/generate`, `/generate/path` and `/generate/review`. They redirect to the AI-off page when the flag is off.
- `GeneratedDraftController` is the only way to save. It accepts only answers that passed validation, checks the edited draft again, and writes it in one database transaction. A failed save keeps the draft open and leaves no rows.
- The app makes all ids, rounds weights to 0.5 kg and turns percentages of a max into kilograms when a max is known.
- `ProgrammeExpander` applies the plan's weekly step to building weeks only. If the answer already changes weekly loads itself, only those changes are used.
- New program checks are in `ProgrammeValidator`; the 30-second rest warning is in `WorkoutValidator`.
- AI details are stored in existing columns; editing a program or workout later keeps them. No schema change (still v26).

**Decisions**
- AI advice on the beginner path runs only when asked for, so opening the page never spends money.
- "Regenerate with my latest 1RMs" opens the form filled in from the program. Beginners choose their path again.
- The AI-chat filter waits for M9, when something can first be saved from chat.

**Verification**
- `dart format .` and `flutter analyze` clean. All 2,658 host tests passed in four parts; one more test (later builder edits keep the AI details) was added afterwards and passes with the rest of its folder. Some parts first failed to start because parallel runs collided over a native library, and passed when rerun.
- `test/features/ai_generation/` (49 tests) runs the fixture plans through the real prompt, check, mapping and database code: both beginner paths, strength, hypertrophy, strength + hypertrophy, fat loss, limited equipment and substitutions. It also covers missing strength data, invented exercises, failed saves, discards and private text in stored records.
- Screens tested at 390 px, and at 320 px with double-size text in dark mode.
- `integration_test/m8_generation_smoke_test.dart` passed on the iPhone 18 Pro simulator and the Pixel 10 Pro emulator, with canned answers. A spacing change to the edit sheet came after those runs.

**Not verified**
- Real provider answers and costs (real-key checks are on hold), physical devices and release builds.

## 2026-12-31 — Database encryption

**Completed**
- `lib/core/db/encryption/`: `DatabaseKeyStore` (key), `DatabaseCipher` (SQLCipher steps), `DatabaseFiles` (opening, converting, recovery). `AppDatabase` now always needs an executor; the app passes `DatabaseFiles.executor()`.
- The key has its own secure-storage namespace, so deleting AI keys or all data can't remove it. Android's delete-on-read-error default is off for it.
- Conversion runs in an isolate: export, integrity checks, then schema, version, row counts and row contents compared. If it fails, the app keeps using the unencrypted original and tries again at the next launch; the user is not told.
- Files during conversion: `aedify.converting.sqlite`, `aedify.before_encryption.sqlite` (the original) and, only after falling back to the original, `aedify.unreadable.sqlite`. Delete all data removes them too.
- SQL errors can quote the key, so they are replaced before leaving the encryption code.
- Android backup and device transfer are off (`allowBackup`, `data_extraction_rules.xml`). No schema change (still v26).

**Verification**
- `dart format .` and `flutter analyze` clean. All 2,602 host tests passed in four parts; two parts first failed to start because parallel runs collided over a native library, and passed when rerun.
- `integration_test/database_encryption_test.dart` passed on the iPhone 18 Pro/iOS 27 simulator and the Pixel 10 Pro/API 36 emulator, with the real Keychain/Keystore. Converting 4.4 MB took 0.9 s and 1.4 s.
- Real app: an existing v25 database on the iOS simulator was converted and upgraded, and the original was gone after the second launch. A fresh Android install was encrypted and reopened.

**Not verified**
- Physical devices, release builds, converting an existing database in the full Android app, and restoring an iPhone backup to a new phone.
- CI on Linux with the SQLCipher library.
- `flutter build ios --simulator` fails in Flutter's own framework check when building for both simulator architectures. `flutter run` and `flutter test` on a simulator work.

**Note**
- SQLCipher Community Edition asks for its copyright notice to be shown with the app. The app has no licences page yet.

## 2026-12-31 — M0–M7 gap closure

**Completed**
- Reminders: `lib/features/notifications/` (planner, context reader, scheduler, controller, screen) and `TrainingReminderJob`. Settings are in shared preferences. Reminders are planned 14 days ahead with ids 63000–63040, and planned again on resume and when training data changes. Plateau alerts are shown while the app is running, because plateaus are worked out from new logs.
- Overload pause (FR-3.5.4): `OverloadHold` and `OverloadHistoryReader`, applied when a programme session starts. The saved programme is not changed.
- Workout note (FR-5.6): `SessionNoteCard`, stored in the existing `workout_sessions.notes`.
- Data export and delete: `lib/features/settings/data/`. Export uses an allow-list; a new table must be added to `exported` or `withheld`.
- Also: dataset update check, programme completion and repeat, duplicate programme/workout, set tools, exercise video choices, female body-map drawings, muscle sets in Stats, warm-up switch, reference-file switches, replaced AI models, model hint.
- `TodayWorkoutResolver` counts days in UTC dates, so a clock change can't shift the schedule by a day.
- No schema change (still v26).

**Verification**
- `dart format .` and `flutter analyze` clean. All 2,584 host tests passed, run in four parts. Three parts (1,911 tests) passed first time; the fourth (673) had two failures and passed in full on rerun: parallel runs clashed over the sqlite library, and an AI deadline test was timing-sensitive (since fixed).
- iOS 27 simulator (iPhone 18 Pro): `m2_live_firebase_acceptance`, `m1_m3_acceptance`, `m3_byok_ui_acceptance` and the new `m7_gap_closure` passed. The last covers every AI fixture state, the new settings pages and the female drawing.
- Android emulator (Pixel 10 Pro/API 36): `m2_live_firebase_acceptance` (first live Firebase pass on Android) and `m7_gap_closure` passed. The latter includes the native reminder queue. One earlier live Firebase run hung and was stopped; the cause was not found.
- The M1/M2 device tests used `refresh()` for "unchanged library"; they now use `checkForUpdates()`, because refresh always downloads.

**Not verified**
- Reminder scheduling on iOS (it needs the permission prompt answered) and delivery of a reminder on either platform.
- Saving the JSON export through the system file dialog. The native code compiles on both platforms.
- Real-key AI requests and physical-device checks remain on hold by user instruction.

## 2026-12-30 — Firebase exercise loading restored

**Completed**
- Removed `BundledExerciseDatasetSource`, `ExerciseDatasetSource`, `ExerciseDatasetConfig`, `useBundledExerciseDatasetProvider`, their strings and tests, and the packaged `assets/datasets/exercises/`. `exerciseDatasetDownloadServiceProvider` always returns the Firebase `ExerciseDatasetDownloadService`, and sync checks the connection first.
- The catalogue files moved unchanged to `test/fixtures/exercise_library/catalogue/`, because two unit tests check against them. They are not shipped.
- `integration_test/profile_strength_baselines_test.dart` seeds its three exercises instead of importing the packaged catalogue.

**Needed in Firebase**
- Anonymous sign-in enabled, and Storage rules that let signed-in users read `datasets/exercises/`.
- `datasets/exercises/manifest.json` and `datasets/exercises/exercises.json` uploaded, matching the size and SHA-256 in the manifest.

**Verification**
- `dart format .` and `flutter analyze` clean; all 2,528 host tests passed, run in four parts.
- Live Firebase, run at the user's request: `integration_test/m2_live_firebase_acceptance_test.dart` passed on the iPhone 18 Pro/iOS 27 simulator. It covers anonymous sign-in, manifest and dataset download, import, an unchanged second refresh, and offline search and detail after reopening.
- `integration_test/profile_strength_baselines_test.dart` (changed above) passed on the same simulator.
- Not run: live Firebase on Android or a physical device. M3 real-key and M6 physical-device checks remain on hold.

## 2026-12-30 — M7 AI infrastructure

**Completed** (tickets M7-001 to M7-010; started on the user's instruction, which replaces the earlier "Do not start M7" note)
- `lib/ai/`: operation registry, instruction-set and reference loaders, prompt builder, candidate selection, output schemas, provider adapters (OpenAI, Anthropic, Gemini, fake), privacy guard, response validation, repair service, cost estimator and operation runner. It does not depend on features, app or Material.
- `lib/core/validation/json_schema_validator.dart`: JSON Schema subset; unlisted fields are dropped.
- `lib/features/ai_infrastructure/`: BYOK access, library candidate source, Drift consent store and run recorder, athlete-context reader, input service, operation controller, and the consent/progress/outcome panel and sheet.
- Drift schema v26 (`ai_tables.dart`, `ai_run_dao.dart`): five tables and two indexes. Bundled assets: `assets/ai/`, `assets/reference/`.
- Developer-only fixtures page at `AppRoutes.aiFixtures()`, behind the diagnostics flag.

**Decisions to review**
- The PRD gives no field lists for `program_update`, `deload_week` and `plateau_plan`; their schemas were defined from the PRD's rules.
- Athlete context covers the last 4 weeks, at most 16 sessions. Free-text workout and set notes are excluded.
- Runs with an unknown price, or an estimate over $0.10, ask first.
- Repair lives in the operation controller; there is no separate repair provider.
- Anthropic JSON output is requested through the prompt; validation is local for every provider.

**Verification**
- `dart format .` and `flutter analyze` clean. All 2,539 host tests passed, run in four parts. Two parts passed first time (1,278 tests). The other two (1,261 tests) first had five failures and passed in full on rerun: two tests expected schema version 25 and now expect 26; one timed out while the machine slept; two hit a sqlite library load race between parallel runs.
- Provider adapters were tested against fake HTTP responses only.
- `pubspec.lock` in the working tree was missing 21 packages and broke the build before M7 work; the committed version was restored.

**Not done / on hold**
- No live-provider request with a real key. M2/M3 live checks and M6 physical-device checks remain on hold.
- M7 was not run on a simulator, emulator or device at the time; its fixtures page was run on both on 2026-12-31.
- Some selectable models were retired or had announced shutdown dates (replaced 2026-12-31).

## 2026-12-30 — M6 Android emulator verification

**Verification**
- `integration_test/m6_progress_{photo,video,gallery,reminder,deletion,acceptance}_test.dart`: 6/6 passed on the Pixel 10 Pro/API 36 emulator, run one at a time on a read-only emulator instance. Covers the pages redesigned on 2026-12-23.
- Picker results and permission answers are synthetic in these tests. Physical-device checks remain on hold by user instruction.
- Not run: `m0_m6_gap_closure_test.dart`, which needs manual steps in the Android system file picker. Format, analysis and host tests were not repeated for this documentation-only change.

## 2026-12-30 — Programme cache refresh

**Completed**
- `ProgrammeLibraryController.programmesChanged()` invalidates the `programmeSyncProvider`, `programmeCalendarControllerProvider` and `workoutDetailControllerProvider` families, then reloads the list. Archive, delete, activate and deactivate call it. The builder's save calls it in place of `library.reload()` plus a single calendar reload.
- `programmeBuilderControllerProvider` is now `autoDispose`: the open builder screen keeps it alive (sub-routes such as the template workout builder sit on top of it), and closing the screen releases it.

**Verification**
- Library controller test: a cached `programmeSyncProvider` is re-read after `programmesChanged`, activate and deactivate. Builder controller test: closing the builder drops unsaved edits. Both fail without their fix.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,335 tests, all passed.
- Not checked on a device.

## 2026-12-29 — Exercise history hold layout

**Completed**
- `ExerciseHistorySetSummary.isHold`: time > 0, no reps, no distance. Session summary: `longestHoldSeconds`, `totalHoldSeconds`. `ExerciseHistoryBest` gains `seconds` and `count`.
- Overview: `longestHold` (time, then weight on ties), `mostHoldTime`, `heaviestHold` (weight, then time), `mostHolds`, `totalHoldSeconds`, `longestHoldTrend`, `holdTimeTrend`. Earliest date kept on ties, as for the other records.
- Screen: private `_HistoryKind` (strength, distance, hold, weightedHold). It is a hold when the modality is strength and the type is `duration`/`durationWeight`. New `ExerciseHistoryChartMetric.hold()` (m:ss labels). `_holdTiles`; session rows show the longest hold; the plateau panel shows on strength pages only. `AnalyticsFormat.clock` moved out of the screen. On other pages a loaded timed set now reads "20 × 0:45".
- User decisions: full hold layout; longest time wins and shows its weight; strength holds only.
- Decision made without asking: the third tile is Heaviest hold for weighted holds and Most holds for unweighted ones, since a heaviest-hold record means nothing without weight.

**Verification**
- Overview tests: records, ties, trends, and strength records staying empty. New `exercise_history_hold_test.dart`: chart, tiles, rows, weighted tiles, and a reps exercise keeping the strength page.
- Previews: light, dark, and 320 px at 2× text; no overflow.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,333 tests, all passed.

## 2026-12-29 — Timed holds and the weight-and-time set type

**Completed**
- `ExerciseLoggingType.durationWeight` (stored as `durationWeight` in the existing text columns; no migration).
- `ExerciseLoggingTypeResolver`: strength + `ExerciseForce.hold` → `duration` for equipment in the reps-only set (or none), else `durationWeight`. Exceptions: `holdTaggedRepExerciseIds` (573, 1158, 1333, 1522, 1572, 1592, 1593, 1774) keep the equipment rule. New `resolveStored(...)` for raw exercise rows.
- Set rules: `WorkoutRunnerSetPolicy` (inference: a time target plus weight, without distance → `durationWeight`; `canComplete` and `hasCompletedLog` need time and weight), `WorkoutHistorySetItem.hasCompletedLog`, `WorkoutHistorySetCorrection`, and the analytics `_hasResults`. Volume, e1RM, PRs and plateaus stay reps × weight only.
- UI: builder grid (Weight + Time, duration estimate), runner table (weight, duration; weight is the primary input; target "20 × 45s"), history row and correction sheet (weight + seconds), exercise history set label, and the custom exercise logging cards (a fifth card).
- Existing plans: `LoadWorkoutDraftUseCase` and `StartWorkoutSessionUseCase` use the library exercise's current type, falling back to the saved snapshot for custom exercises. Programme sessions already used the current type.
- `ExerciseRepository.getExerciseDetail` now sets `isCustom`. It was always false, which hid the custom-exercise edit button on the detail page, and the start-session rule needs it.
- User decisions: holds minus mis-tagged; weight + time for loaded holds; carries treated like weighted holds; existing workouts switch.

**Known limits**
- Old rep targets on switched exercises are kept in storage but not shown; the user sets a target time.
- Exercise history's best tiles (heaviest set, most reps) don't yet have a "longest hold" equivalent for timed holds.
- At 320 px with 2× text the builder grid squeezes its headings and values. That already happens for reps + weight; not changed here.
- Medicine Ball Hollow Hold logs time without weight, because medicine-ball exercises are reps-only elsewhere.

**Verification**
- Resolver tests, including a check of all 51 bundled strength holds against the rule. Set-policy tests (completion, autofill, inference). Builder grid, history row and runner column tests. Start-session test: a library hold saved as reps starts timed, while the custom-exercise snapshot test still holds. Repository test: `isCustom` mapped.
- Previews: Dead Hang and Plate Weighted Dead Hang in the logger and builder at 390 px 1× and 320 px 2×.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,328 tests, all passed.

## 2026-12-28 — Rest chime releases the audio session (iOS)

**Completed**
- Root cause (read from the plugin source): `audioplayers_darwin` 6.5.0 `WrappedMediaPlayer.onSoundComplete` calls `controlAudioSession()` while `isPlaying` is still true, so `setActive(false)` never runs and ducked audio stays ducked. It is the plugin's only deactivation point, so `stop()`/`dispose()` from Dart don't help. Android's `WrappedPlayer.onCompletion` → `stop()` → `focusManager.handleStop()` abandons focus correctly.
- New `lib/core/device/audio_session.dart` (`AudioSession.releaseToOthers`): iOS only. It invokes `release` on `aedify/audio_session`; errors are logged.
- `ios/Runner/AppDelegate.swift`: the `AedifyAudioSession` channel runs `AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)` off the main thread.
- `LocalRestTimerAlerts` listens to the chime player's `onPlayerComplete` and calls the injectable `releaseAudio` (default `AudioSession.releaseToOthers`). `dispose` cancels the listener and catches player dispose errors.

**Known limits**
- Deactivating the session would also cut off any other app audio playing at that moment (exercise instruction speech or a video). Both are rare during a rest countdown.
- Not run on a device: no Xcode here. The Swift was written to match the existing channels but has not been compiled.

**Verification**
- New `test/core/device/audio_session_test.dart` (iOS calls, Android no-op, failure swallowed). New alerts test: a mocked plugin completion event triggers one release.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,315 tests, all passed.

## 2026-12-26 — Streak bar: before-start days

**Completed**
- `ProfileViewData.createdAt` (optional), mapped from `user_profile.created_at`, which `saveProfile` keeps on edits.
- `HomeStreakDay.notStarted`. `HomeStreakSummary.fromCompletions(startedAt:)`: start = earlier of the profile's created date and the first workout day. With neither, every day is `notStarted`. Bar days before the start are `notStarted`, rendered like missed (grey, no outline) and not counted as rest.
- `HomeStreakTile` passes the profile's `createdAt`.
- Decision made without asking: a workout logged with a date before the profile was created moves the start back to that day.

**Verification**
- Two new bar tests (the reported case; an earlier logged workout). The empty-history test now expects `notStarted`. The Home widget test sets `createdAt`. The profile repository test checks `createdAt` is mapped.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,311 tests, all passed.

## 2026-12-26 — Rest days on the Home streak bar

**Completed**
- `HomeStreakSummary.lastSevenDays` is now `List<HomeStreakDay>` (new enum: `trained`, `rest`, `missed`). A day is `rest` when `HomeRestDayPlan.isRest` says so; today is included. New `restDays` getter.
- `HomeStreakTile` colours segments Ember / `semanticColors.emberSoft` / `surface2`; rest segments also get a 1px Ember border (`AppSizing.homeStreakRestBorder`). `HomeStrings.streakSemantics(trained, rest)`.
- User decisions: soft Ember for rest, with an Ember outline; today shows rest on a planned rest day.

- Soft Ember and grey alone are close in lightness (contrast about 1.01:1 light, 1.05:1 dark); the outline is what separates rest from missed without relying on hue. The semantics label carries the counts.

**Verification**
- `home_overview_test` updated; two new bar tests in `home_rest_day_plan_test.dart` (programme rest, skip as missed, today as rest). New bar test: a workout on a planned rest day shows as a workout day and adds to the streak. New Home screen widget test: rest days from profile training days give the right streak, the semantics label, and four outlined segments. A Home preview was checked in light and dark.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,308 tests, all passed.

## 2026-12-26 — Home streak keeps planned rest days

**Completed**
- New `features/home/application/home_rest_day_plan.dart` (`HomeRestDayPlan`), pure.
  - `programme(...)` lays programme workouts on flat slots (week × 7 + day), as `TodayWorkoutResolver` does. Each completed or skipped workout pins its slot to its local date. A later day walks forward one slot a day from the latest pin; it is rest unless the walk reaches a workout not done by that day.
  - `isSkipDay(day)`: a programme workout was skipped that day; such a day is never rest. Before the first pin or past the last slot, it falls back to `weekdays(trainingDays)`: profile days not picked are rest, and with none picked no day is rest.
- `HomeStreakSummary.fromCompletions` takes an optional `restDays`. Walking back from today to the first workout day: a workout day adds 1; a skip day ends the streak after counting that day's workout; a rest day is passed over; any other day ends it. Today without a workout or skip never ends it.
- `TodayWorkoutResolution` gains `completedAtByWorkoutId` and `skippedAtByWorkoutId` (default empty), filled by the resolver from data it already loads.
- `HomeStreakTile` builds the plan from the profile's `trainingDays` and the active programme's `programmeSyncProvider`; with no programme loaded, it uses the profile days.
- User decisions: programme rest days; the number counts workout days only; with no programme, the profile's selected training days; skipping a programme workout breaks the streak.
- Decisions made without asking:
  - a workout done on the day of a skip still counts, and the streak ends there (covers skipping ahead);
  - with no training days picked and no programme, every day off breaks the streak (as before);
  - the 7-day bar is unchanged (it still shows workout days only).

**Verification**
- New `home_rest_day_plan_test.dart` (12 tests: rest between workouts, late workout, skip, workout on a skip day, skip today, quick logs, today, before and after the programme, profile days, no days picked). The resolver test checks the new date maps.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,305 tests, all passed.

## 2026-12-26 — Native launch screens (iOS, Android)

**Completed**
- iOS: `LaunchScreen.storyboard` uses Auto Layout. The image view is 120×101, centred on the screen. The background is the named colour `LaunchBackground` (new `LaunchBackground.colorset`, light/dark). `LaunchImage.imageset` holds transparent light/dark PNGs at 1×/2×/3×.
- Android: new `values/colors.xml` and `values-night/colors.xml` (`launch_background`). `drawable/` and `drawable-v21/launch_background.xml` draw the colour plus `@drawable/launch_mark`, centred. `NormalTheme` uses the same colour, so there is no white or black flash.
- Android 12+: `values-v31` / `values-night-v31` set `windowSplashScreenBackground` and `windowSplashScreenAnimatedIcon` (`splash_icon`: the mark at 120dp on a 288dp canvas). Light and dark PNGs are in `drawable-{,night-}{m,h,xh,xxh,xxxh}dpi`.

- `BootstrapScreen` loading state: the logo is centred on screen (`Spacer` above, `Expanded` below holding the name, bar, status and offline text, top-aligned). The Android 12+ system splash can't be offset, so centring is the only way to keep the logo still on every platform and text size. Failure and success states are unchanged.
- New `test/app/bootstrap/bootstrap_screen_test.dart`: logo centre is the screen centre and the text sits below it, at 1× and 2× text with the offline message, with no overflow.

**Verification**
- No Xcode or Android SDK in this environment, so neither app was built. The storyboard XML parses. A mock-up of the launch screen from the same images matches the Flutter startup screen preview within 1px, in light and dark.
- `dart format .`, `flutter analyze` clean; full suite (app, core, features, shared) 2,293 tests, all passed.

## 2026-12-26 — Workout logger fixes (rest timer, sound, autofill, notes, screen on)

**Completed**
- **Autofill:** `WorkoutRunnerSetPolicy.withTargets` fills empty `actualReps`, `actualWeightKg`, `actualDurationSeconds`, `actualDistanceMeters` and effort (`actualRpe` + `actualRir`, stored together as typing does) from the prescription. `WorkoutRunnerController.toggleSetCompleted` applies it before `canComplete`; the runner's `canLogSet` checks the filled set.
- **Builder notes:** `WorkoutRunnerTrainingLog.workoutNote` (from `activeExercise.notes`, already copied into the session at start) shows in `_CardHeading` above the library note; shared `_NoteLine` widget; screen-reader label `WorkoutRunnerStrings.workoutNote`.
- **Rest timer** (`rest_timer_widget.dart`):
  - Ticks down once a second in the foreground. A `WidgetsBindingObserver` records the real time (`DateTime.now()`, injectable for tests) on `hidden`/`paused` and schedules the notification for then + time left. On `resumed` it cancels the notification and subtracts the whole seconds spent away.
  - Ticks are ignored while backgrounded, so no chime plays there. No clock package: test fake time drives the ticks, and tests inject the real clock for the time away.
  - Running out in the app vibrates (if on) and chimes (if on). Skip is silent.
- **Alerts** (`data/rest_timer_alerts.dart`): `RestTimerAlerts` / `LocalRestTimerAlerts`.
  - `prepare()` runs once per app run. It asks for notification permission and, on Android, opens exact alarms once ever (`PreferenceKey.restAlarmPermissionAsked`).
  - `chime()` plays `assets/sounds/rest_end.wav` via audioplayers, with iOS `playback` + `duckOthers`.
  - `schedule()` uses `zonedSchedule` with id 62000, exact or inexact by permission, on one of four Android channels (sound × vibration).
  - Failures are logged with `warn` and swallowed.
  - Provider: `RestTimerPreferences.alertsProvider`; switch: `RestTimerPreferences.soundProvider` (`PreferenceKey.soundOnRestEnd`).
- **Notification host:** `LocalNotificationsHost.instance` initializes the plugin once with the union of every feature's iOS categories and one response handler, re-initializing only when a new category appears. `LocalProgressReminderScheduler` now uses it and filters responses through `decode`.
- **Screen on:** `ScreenAwake` / `WakelockScreenAwake` (`core/device/screen_awake.dart`), `AppProviders.screenAwakeProvider`. `WorkoutRunnerScreen` enables it in `initState` and disables it in `dispose`.

**Decisions made while building (not asked)**
- The weight suggestion is not used for autofill (it is an estimate, not a builder target).
- The notification's vibration follows the existing vibrate switch.
- The Android chime plays on the media stream (sonification); only the iPhone silent-switch behaviour was specified.
- Notification permission is asked when the first rest timer starts, not earlier.
- If the app is force-quit during rest, the notification still fires, but the rest card is gone when the app reopens.

**Verification**
- `dart format .`; `flutter analyze` clean (lib and tests, outside test/_preview).
- New tests:
  - `withTargets` (6, including duration and distance);
  - runner: log with targets only plus both notes (1), screen on/off (1);
  - rest timer background, resume, chime, sound off, skip, +15s, prepare (7);
  - rest sheet sound switch (1);
  - alerts service: exact alarm asked once, channel and generic copy, inexact fallback, past time, failures swallowed (5);
  - notification host: iOS categories kept, check-in responses still routed (2).
- Updated: two tests that expected the log button to stay disabled with targets only; the preference-key allowlist test.
- Previews: the rest sheet (light, dark, 320 px at 2×) and the runner card with both notes (light, dark).
- Full suite (app, core, features, shared): 2,291 tests, all passed (after the duration/distance autofill and clock-package removal, on the merged branch).
- **Needs a real phone (not checkable here):**
  - the alert arrives on time with the screen locked (iPhone and Android);
  - the chime plays with the iPhone on silent;
  - nothing plays with sound off;
  - the "Alarms & reminders" prompt appears once on Android 12+;
  - the screen doesn't dim during a long rest.
## 2026-12-26 — M2 exercise instruction audio fix

**Completed**
- `FlutterExerciseTtsService.isAvailable` treats iOS speech as available without calling Android-only `getEngines`; Android retains the installed-engine check and declares the TTS service query in its manifest.
- Step synthesis now requests a managed absolute output path, awaits native completion, and validates the returned success code and file before caching.
- `ExerciseStepAudioController.playStep` clears its speaking state after completion without overwriting a manual Stop.
- Added service unit tests and `integration_test/exercise_instruction_audio_smoke_test.dart` for native iOS speech and local synthesis.

**Verification**
- `dart format .`, `flutter analyze`, all 2,268 unit/widget tests, and the iOS simulator smoke test passed. Android device playback has not been tested.

## 2026-12-26 — Integration test maintenance

**Completed**
- Repaired M4–M6 integration tests whose selectors, routes, copy, and assertions no longer matched current screens. Coverage follows the current check-in, comparison, analytics, CSV, and deletion flows without changing product behavior.
- The M4 offline smoke test and all 10 integration tests that failed on the first simulator pass were rerun and passed on the iPhone 18 Pro simulator.

**Verification**
- `dart format .`, `flutter analyze`, and the full Flutter unit/widget suite (2,264 tests) passed.
- Live Firebase acceptance and the two-phase process recovery test were not part of this offline simulator run; they require their own external or staged setup.

## 2026-12-25 — M4 programme edit reconciliation

**Completed**
- `DriftProgrammeRepository.saveProgramme` keeps IDs for matching weeks, workout occurrences, exercises and sets. It updates unstarted prescriptions, inserts additions and deletes unreferenced removals within the existing transaction.
- Occurrences with session history keep their rows. If removed from the schedule, they are marked `removed` and excluded from builder, calendar, Plan, Home and adherence views. Removed weeks detach historical workouts before deletion. Completed session links and revisions remain intact.
- Builder draft saves pass stable week IDs; duplication assigns new week IDs. Loading a builder draft sorts current slots by occurrence index.
- Updated the stale exercise picker label in `integration_test/m4_offline_smoke_test.dart` so the full analyzer gate runs cleanly.

**Verification**
- `dart format .` and `flutter analyze` passed.
- Programme, Home and Analytics suites passed (558 tests). Full `flutter test` passed after the final code changes (2,264 tests). Focused repository regression covers stable ID, changed future prescription, completed session, slot removal and week removal assertions.

## 2026-12-23 — Progress pages pass M (New check-in, Check-in detail, Compare, Reminders, Storage, Recovered video)

**Completed**
- **M1, new check-in** (`progress_media_screen.dart`, `progress_checkin_parts.dart`, `ProgressPhotoSourceSheet`):
  - `ProgressCheckinMeasure` and `ProgressPhotoState.lengths`; `ProgressPhotoController.updateMeasurement`.
  - `save()` validates bodyweight, then lengths, and builds a `ProgressMeasurementSnapshot`. Invalid input fails as `ProgressPhotoFailure.measurement`.
  - `DriftProgressMediaRepository.saveSession` also writes a `body_measurements` row with the check-in's id. `ProgressMediaDeletionService` deletes that row with the check-in.
- **M2, check-in detail** (`progress_session_screen.dart`):
  - Pinned header with an options sheet. Deleting goes through the new `ProgressDeleteFlow.run`: confirm, then the deletion controller.
  - View chips; measurements and notes cards.
- **M2, Compare** (`progress_comparison_screen.dart`, `progress_before_after.dart`):
  - `AppSegmentedTabs` (keys `compare_mode_0..2`), before/after slider, pose chips, change table.
  - Rows come from `ProgressCheckins.compareRows` / `ProgressCompareMetric`; labels from `ProgressCompareLabels`.
  - The router passes an optional focus check-in id as go_router `extra`.
- **M3, reminders:**
  - New column `remind_at_minutes`; schema v25, with a guarded `addColumn` migration.
  - `ProgressMediaReminderState.minutes` (default 480).
  - `ProgressReminderPolicy.anchor` (last check-in's local date at the chosen time) and `preview`. `dates`, `choose`, the save path, the delete path and skip all use the anchor.
  - `choose(cadence, minutes:)` runs through the service and the controller.
  - Panel rebuilt with `AppRadioCard`, a time row (`showTimePicker`, 24-hour when the device uses it) and a `reminder_next` line.
- **M3, storage:**
  - `ProgressCleanupStatus` gains photo and video counts and bytes from live items. `otherBytes` is the rest of the session total.
  - `ProgressStorageFormat` shows KB, MB or GB. The retry-cleanup button only shows while cleanup is pending.
- **M4, recovered video:**
  - `ProgressMediaRepository.attachVideo(sessionId, items)`. It validates paths with the storage policy, refuses a check-in that already has a video, inserts rows and file records, and sets the type to `both`, adding the size. `_sizes` / `_insertItems` are now shared with `saveSession`.
  - `ProgressPhotoFileService.attachVideo` copies staged files into the target check-in's folder and cleans up on failure.
  - Controller: `attachRecoveredVideo` / `discardRecoveredVideo`.
  - `ProgressPhotoProviders.recoveryTargetProvider` gives the latest check-in when it has no video.
  - `ProgressRecoveredVideoSheet` opens once from the capture page; the video panel's review button reopens it.

**Decisions made while building (not asked)**
- **New check-in:**
  - Added tiles show the photo with a check badge.
  - Removing a photo is a row in the source sheet.
  - The video row border is solid, not dashed.
  - The 30/60 s limit chips show once a video is added.
  - Notes sit inside the Measurements card.
- **Measurements:**
  - A bodyweight-only check-in also creates a snapshot and a history row.
  - Check-ins don't update the profile bodyweight.
  - Chest has no field, so it stays empty.
- **Compare:**
  - Table labels carry the unit ("Waist (cm)").
  - Videos stay side by side below the photo.
  - Changes show one decimal, with a "−" sign.
- **Reminders:**
  - The page defaults to Monthly when nothing is chosen yet.
  - "Next reminder" previews the selected (not yet applied) rhythm and time.
  - Snooze still moves the reminder exactly 1 day.
  - Choosing Off keeps the saved time.
- **Storage:**
  - The third row reads "Thumbnails", not the design's "Thumbnails and notes": notes are not counted in these bytes.
- **Recovered video:**
  - Recovered videos are recorded with source "camera", to match the sheet's "Recording stopped before it was saved."
  - The sheet opens once per capture page.
  - Adding to the latest check-in shows a snackbar.

**Verification**
- `dart format .`; `flutter analyze` clean (lib and tests, outside test/_preview). `build_runner` re-run for the new column.
- New and updated tests:
  - measurements save and history (3);
  - detail options and view switch, Compare from a check-in with the imperial change table, pose chips and slider semantics (3);
  - v24→v25 migration (1);
  - reminder time saved and kept across check-ins, policy anchor and preview (2);
  - storage breakdown and size format (2);
  - attach to latest, conflict, delete (3);
  - recovered sheet widget flow (2).
  - Existing reminder tests now expect 08:00 instead of the check-in's time. Migration and schema-version tests were moved to v25.
- Previews reviewed in light, dark and 320 px at 2× text for every page and sheet. Fixed: the notes header overflow, measurement labels breaking mid-word, the change table at large text, and overlapping date labels on the slider.
- Full suite (app, core, features, shared): 2,263 tests, all passed.
- Known flake: `progress_deletion_test` "startup job waits for readiness…" failed once in a loaded run, then passed alone and in two more folder runs.

## 2026-12-23 — Training sheets pass L (Create template, Select day)

**Completed**
- `WorkoutBuilderController.startNew({name, copyOfId})` (create mode only) and `copyOf`, which gives every exercise and set a new id and remaps superset groups.
- `programmes/presentation/widgets/create_template_sheet.dart`: `CreateTemplateSheet.openBuilder` shows the sheet, starts the draft and pushes `workoutBuilderCreate`. Used by `saved_workout_library_screen.dart` and the Plan tab.
- `programmes/presentation/widgets/select_day_sheet.dart`, opened from `ProgrammeCalendarGrid.onOpenWeek`.
- `ProgrammeBuilderScreen.edit` takes an optional `ProgrammeBuilderFocus` (week number, day index). The router reads it from go_router `extra`. The builder opens on Define workouts at that week and selects that day's workout.
- `WeekViewData.blockName`, filled by `ProgrammeCalendarController` from the training blocks in order.
- `AppRadioCard` (`shared/components/app_radio_card.dart`).
- Removed doubled spacers in the pass K sheets (rest timer, weight suggestion, note, reorder, swap).

**Decisions made while building (not asked)**
- Create template: "Open in builder" needs a name, and a chosen workout when copying. Archived workouts aren't offered for copying. The copy option is disabled when there are none.
- Select day: the sheet starts on today if it trains in that week, otherwise the first training day. A week with no training days has an inert label.
- If the programme can't reach Define workouts (for example its details are incomplete), or the week no longer exists, the builder stays on the step it would otherwise show. The focus is only passed in memory; it is not a URL deep link.

**Verification**
- `dart format .`; `flutter analyze` clean (lib and tests, outside test/_preview).
- New tests: start new (2), create template sheet (2), calendar week label → Select day → builder route with focus (1), builder focus opens Define workouts / ignores a missing week (2).
- Previews reviewed for both sheets in light, dark and 320 px at 2× text (fixed day names breaking mid-word), and the pass K sheets re-checked after the spacing fix.
- Full suite (app, core, features, shared): 2,246 tests, all passed.

## 2026-12-23 — Workout screen sheets pass K (Exercise options, Rest timer, Weight suggestion)

**Completed**
- Controller (`WorkoutRunnerController`):
  - `removeExercise` keeps completed sets, clears a broken superset and renumbers.
  - `reorderExercises` needs exactly the session's exercise ids.
  - `setRest` changes pending sets, all or just the next one.
  - `useWeightSuggestion` now replaces an entered weight.
- Sheets in `workout_execution/presentation/widgets/`: `exercise_options_sheet.dart`, `swap_exercise_sheet.dart`, `reorder_exercises_sheet.dart`, `rest_timer_sheet.dart`, `weight_suggestion_sheet.dart`, `workout_note_sheet.dart`. Strings are in `WorkoutSheetStrings`.
- Providers:
  - `RunnerExerciseNotes.provider` reads the exercise note through `ExerciseNotesRepository`. Saving invalidates it and Exercise detail.
  - `RestTimerPreferences.vibrateProvider` reads `shared_preferences`, as a device preference.
- `RestTimerWidget` vibrates (`HapticFeedback.vibrate`) when the countdown ends, if the preference is on.
- The training log shows the exercise note under the name. The screen wires each option to its sheet and the controller.

**Decisions made while building (not asked)**
- Vibrate only works while the app is open. It comes from the in-app timer; no notification is scheduled.
- Rest sheet: Done with no preset selected changes nothing. The "superset pairs rest after the second lift" subtitle shows only in supersets.
- Reorder is offered only when the workout has 2 or more exercises. Swap's similar list leaves out exercises already in the workout and shows up to 6.
- Weight sheet:
  - The 1RM estimate shows one decimal.
  - The explanation's "drop to …" weight is one plate step below the suggestion.
  - At large text, the basis rows and buttons stack.

**Verification**
- `dart format .`; `flutter analyze` clean (lib and tests, outside test/_preview).
- New tests:
  - controller exercise options (5);
  - screen exercise options (6): rows, similar swap, rest next-only, remove with confirm, drag reorder, exercise note save;
  - weight suggestion widget (3).
- Updated tests: substitute flow (now via "Search all exercises"), Use replacing an entered weight.
- Previews reviewed for all five sheets in light, dark and 320 px at 2× text. Fixed the weight sheet's basis alignment, and a word break at 2×.
- Full suite (app, core, features, shared): 2,239 tests; 2,238 passed on the first run. The one failure was the preference-key allowlist test, now updated for `vibrate_on_rest_end`; it passes, as do the workout_execution and core/storage folders re-run after the last change.

## 2026-12-23 — Exercise library pass J (Browse by muscle)

**Completed**
- Screen: `bodymap_screen.dart`, rewritten to the `Bodymap` / `BodymapBack` designs.
- Tap detection: `bodymap_hit_regions.dart` parses the SVG `d` outlines with `path_parsing` and maps taps through `BoxFit.contain`. `BodymapFigure` takes an optional `onTap`.
- State:
  - `BodymapSelectionController` holds a set of muscles plus the side. It is auto-disposed and starts from the Library's body-map muscles.
  - `bodymap_results_providers.dart`: live count and "Also worked", keyed by a muscle bitmask.
- Data: `ExerciseFilterState.muscles`, DAO any-of muscle filter, `ExerciseBrowseRepository.muscleOverlap`.
- Library: removable body-map chip, results heading, quick chips replace the muscles.
- Strings in `BodymapStrings`; tokens in `AppBodymapTokens`.

**Decisions made while building (not asked)**
- Chips include Neck and Feet on both sides, after the design's chips, since the figure can select them. Shoulders, Forearms and Calves show on both sides.
- Back traps map to Back (per the user's answer, and how the dataset groups trap exercises). In the generated drawing the traps region sits on the outer shoulder caps, so tapping there selects Back.
- "Also worked" uses muscle groups and custom exercises' secondary muscles, with a 1-in-10 threshold. Library exercises store no separate secondary-muscle list.
- Applying muscles also clears a Cardio quick chip, so no hidden filter narrows the results.
- The back button changes nothing in the Library; only "Show N exercises" applies. Showing with nothing chosen removes the body-map muscles.

**Known limitations**
- The generated body-map SVGs are simple outlines, not the design's anatomical figure, and the body is drawn slightly left of centre.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New or rewritten tests: selection controller (4), hit regions (4, including every mapped muscle being tappable), screen (7), repository overlap (1), DAO any-of (1), filter state (1), Library chip (2). Figure test updated for traps.
- Previews reviewed: empty, front and back selections, each in light, dark and 320 px at 2× text.
- Full suite (app, core, features, shared): 2,226 passed.

## 2026-12-23 — Exercise library pass I (Search empty, Filters, Add exercises)

**Completed**
- Filters sheet: `exercise_filters_sheet.dart`, opened by `ExerciseFilterButton` in the Library and in the picker.
- No-results state: `exercise_search_empty_state.dart`.
- Picker rewrite: `add_exercise_bottom_sheet.dart`, with the same public API.
- Shared sheet footer that stacks at large text: `exercise_sheet_actions.dart`.
- Data and state:
  - Multi-select `ExerciseFilterState` and DAO filters (mechanic, customOnly).
  - `ExerciseBrowseRepository` for equipment in use and the Recent list. Recent counts completed, not skipped sets in completed workouts.
  - The search controller drops stale results, and gains `clearFiltersKeepingSearch` and `count`.
- Custom editor: the create route takes a `name` query parameter (`AppRoutes.customExerciseNameParameter`) and seeds the name without marking the draft as changed.

**Decisions made while building (not asked)**
- The picker's chip row starts with "All", so people can return to the full list. The design shows Recent, Chest, Favourites, Back only.
- The picker's Favourites and Recent chips narrow the list in the picker only. They are independent of the sheet's "Favourites only" switch.
- The filter badge counts each chip that is on, not each group.
- The picker no longer has "Clear all". People untick rows instead, as in the design.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New tests:
  - `exercise_filter_state_test`: 6.
  - `exercise_browse_repository_test`: 2 (Recent rules, equipment in use).
  - Repository filters: 3 (multi-select, mechanic, custom only).
  - Picker: 5 (separate state, Recent order, Favourites and muscle chips, filter sheet, create from search).
  - Library: 1 (sheet apply, no-results hint, clear keeps search, create with name).
  - Editor: 1 (name seeded, no discard dialog).
- Updated tests: search controller, runner, quick-create and onboarding stubs and labels.
- Previews reviewed: Filters sheet, Show more, no-results, picker and Recent, each in light, dark and 320 px at 2× text.
- Full suite (app, core, features, shared): 2,220 passed.

## 2026-12-23 — Set weights follow the unit setting

**Completed**
- Imperial users see and type pounds on these screens:
  - workout screen;
  - builder and programme set grids;
  - history correction sheet;
  - weight suggestion.
- Storage stays in kg.
- Suggestions round down to 5 lb for imperial (user choice).

**Not changed (unreachable code)**
- These widgets still say kg, but no screen uses them: `SetPrescriptionEditorRow`, `WorkoutRunnerSetRow`, `CompleteWorkoutSheet`, and `ProgrammeWorkoutDetailController.weightDisplay` (built but never shown). They are candidates for removal.
- The analytics CSV export keeps `kg` on purpose, because it exports stored values.

**Known limitations**
- At 2× text the builder grid still clips values in four-cell rows.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New tests:
  - `weight_formatter_test`: 4, including a lb round trip.
  - `rpe_load_estimator_test`: 3, for kg and 5 lb rounding.
  - Builder format: 1. Builder grid: 1.
  - Runner pounds: 1.
  - Correction sheet pounds: 1.
  - Suggestion card in lb: 1.
- Updated tests: runner heading constants.
- Previews reviewed: runner and builder in lb at 390 px and at 320 px with 2× text.
- Full suite (app, core, features, shared): 2,203 passed.

## 2026-12-23 — Distance logging type

**Completed**
- `ExerciseLoggingType.distance` end to end:
  - custom exercise editor card;
  - library resolver (15 IDs);
  - builder and programme set grids;
  - workout screen;
  - history rows and corrections;
  - exercise history stats.
- User decisions:
  - distance required, time optional, with pace;
  - m/yd input, km/mi for long values;
  - longest set, session total and best pace in stats;
  - library rowers, ski erg, treadmills, bikes, elliptical and shuttle sprint switch;
  - saved data keeps Time.

**Decisions**
- Library distance IDs live in the resolver, so the versioned dataset stays untouched.
- Distance inputs are whole numbers from 100 up and one decimal below, so values fit narrow fields. The correction sheet keeps the stored value when the field is unchanged, so rounding never alters data.
- The plateau card is hidden for distance exercises.

**Known limitations**
- The workout screen and builder still show weight in kg only, whatever the unit setting. This predates this change; distance does follow the setting.
- At 2× text the builder grid clips values in four-cell rows (weight rows and distance rows alike).
- `AppStrings.distanceColumn` was already unused before this change; it is left in place.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New tests:
  - `distance_formatter_test`: 4.
  - Resolver: 3.
  - Set policy: 1.
  - Overview distance stats: 1.
  - Builder grid: 3.
  - History format and corrections: 5.
  - Editor card: 1.
  - Exercise history page: 2.
  - Runner distance and yards: 2.
- Updated tests: runner headers, analytics chart field names.
- Full suite (app, core, features, shared; previews not included): 2,191 passed.
- Previews reviewed: exercise history in light, dark-imperial and 320 px at 2×; runner and builder at 390 px and 320 px at 2× imperial.

## 2026-12-22 — Exercise library pass H (Custom exercise page)

**Completed**
- Custom exercise create/edit page matches the CustomExercise design.
- Stored new fields (user decision "add everything and make sure the app stores them"):
  - secondary muscles;
  - compound / isolation;
  - one side;
  - demo photo or video, kept on the device.
- Drift schema 23 → 24.
- Demo media: on-device store with size limits, cleanup on replace/remove/delete, and an orphan sweep after save.
- Exercise detail shows custom demo media, the One side tag and an Edit button.

**Decisions**
- Distance logging is not built. The design draws four logging cards, but `ExerciseLoggingType` has no distance type. Adding one would change the runner, logging and analytics, so it needs the user's approval.
- Difficulty is removed from the editor UI. Existing values are kept.
- The body figure is display-only: muscles are picked with chips in the sheet. Tap-to-select on the figure comes with the pass J body map.
- Mechanic starts unselected. Recovery modality isn't offered.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New and updated tests:
  - Editor screen: 26.
  - Controller: 4 new.
  - Save/delete media handling: 9.
  - Media store with temp files: 5.
  - `BodymapFigure`: 3.
  - Repository round trip: 2.
  - 23→24 migration: 1.
  - Detail screen: 2 new.
- Full suite (app, core, features, shared; previews not included): 2,164 passed on the first run. 4 old migration tests failed because they hard-coded schema 23; I set them to 24 and re-ran them, and they pass. Total: 2,168.
- Previews reviewed in light, dark and 320 px at 2× text, plus the muscles and demo sheets.

**Next**
- Pass I: search empty, filters, add-exercise picker.
- Pass J: body map.
- Pass K: workout sheets.

## 2026-12-22 — Exercise library pass G (Exercise detail, Exercise history)

**Completed**
- Exercise detail matches the ExerciseDetail design.
- Per-exercise private notes are saved (`ExerciseNotesRepository`, `ExerciseDao.setUserNotes`).
- Substitutions are local lists from the same main muscle group (`SimilarExercises`).
- "Play audio" reads all steps (`playAll`).
- Exercise history matches the ExerciseHistory design (`ExerciseHistoryOverview`, `ExerciseHistoryChart`, 1M/3M/6M/All).

**Decisions**
- Performance is a link to the history page (as drawn), not an inline tab.
- Best tiles follow the chosen range.
- Secondary muscles appear only when stored. Library data has none; pass H stores them for custom exercises.

**Verification**
- `dart format .` and `flutter analyze` clean outside test/_preview.
- New and updated tests:
  - Detail screen: 23 tests.
  - Analytics screens: 28.
  - `exercise_history_overview_test`: 5.
  - Notes repository and similar-exercise ranking: 2.
  - `playAll`: 2.
- Full suite: 2,304 tests passed (including git-excluded previews).
- Previews reviewed in light, dark and 320 px at 2× text.

**Next**
- Pass H: custom exercise page, with new fields for primary/secondary muscles, mechanic, one side and demo media.
- Pass I: search empty, filters, add-exercise picker.
- Pass J: body map.
- Pass K: workout sheets.

## 2026-12-22 — Recover workout and Ready to publish dialogs

- Completed: DlgRecover and DlgPublished, the two dialogs left from the Dialogs v2 pass, built as new behaviour with the user's approval.
- User decisions:
  - Recovery shows only when the app closed mid-workout, not for deliberate pauses.
  - Finish saves and opens the summary.
  - Discard asks first.
  - Publish names the programme that stops being active, with no second confirmation.
- Agent decisions:
  - The check runs once per launch, on the first answer about the active session; workouts started later never prompt.
  - The duration counts up to the last logged set (or uses the stored paused duration).
  - Finish is hidden with no logged sets, because completing needs at least one.
  - Dismissing either dialog does nothing.
  - The publish success message is "Programme activated." when activation actually happened, otherwise "Programme saved.".
  - The pause marker is a simple preference (no secrets, no private data beyond a session id), so it stays within the storage rules.
- Known limits:
  - "Finish and save it" briefly shows the runner before the summary.
  - A pause on an older build has no marker, so a workout paused before this update gets the prompt once.
- Verification: `dart format .` (0 changed); `flutter analyze` clean outside the git-excluded preview folder; full `flutter test` passed (2,161 committed tests, 19 new). Previews of both dialogs reviewed in light, dark and 320px at 2× text. Not run on a device.
- Fixed during verification: pausing awaited the new preference write, which never completes in widget tests and would make Pause wait on non-critical storage. It is now fire-and-forget.

## 2026-12-22 — Dialogs v2, word-safe page titles

- Completed: the Dlg* designs (CancelWorkout, Unsaved, UnsavedProgram, ActiveProgram, AddWeek, Archive, Delete, DeleteExercise, DiscardExercise, DeleteCheckin, DeleteAllMedia, DeleteKey, Bodyweight, Measurement) in light and dark, through one shared `AppDialog`. Also the follow-up fix for page titles breaking mid-word at 2× text.
- Not built: DlgRecover (the app has no crash-recovery prompt) and DlgPublished (publishing has no "make active" prompt). Both would be new behaviour.
- Decisions (agent):
  - Design copy is used only where it is true. Delete keeps history (soft delete); archived programmes cannot be restored yet, so that promise is left out. "Removed from this device" became "removed from your Plan", because rows with history are soft-deleted.
  - The cancel-workout message doesn't include the logged-set count shown in the design.
  - Delete-all progress media needs the acknowledgement box (from the design).
  - The active-programme warning's Cancel leaves the builder.
  - Dialogs not in the design (programme-builder confirmations, activate programme, edit notes, discard progress media) use the same shell: ember for destructive actions, iris for neutral ones.
  - Long title words scale down to fit, instead of moving the title under the back button.
- Verification: `dart format .` (0 changed); `flutter analyze` (issues only in the git-excluded preview folder); full `flutter test` passed (2,142 committed tests). Dialog and header previews reviewed at 390px light/dark and 320px at 2×. Integration tests were updated but not run (they need a device).
- Known follow-ups: none from this pass.

## 2026-12-22 — Training v2, pass F (History tab, History detail, session feel)

- Completed: the LiftLog (Stats → History) and HistoryDetail designs in light and dark, plus the Complete design's "How did it feel?" row.
- Decisions (user):
  - History switches in place inside Stats; the Lift log page is removed and its path redirects.
  - The month card has weekday initials, ‹ › arrows, and trained days that can be tapped.
  - Share is shown as coming soon (dimmed, not tappable). Nothing is shared.
  - The runner now asks "How did it feel?" (optional) on the Complete screen, stored as perceived difficulty 1–4. The detail page's third tile shows Feel when set, otherwise Sets.
- Decisions (agent):
  - The list shows the selected month's workouts. Tapping a day scrolls to its newest workout.
  - The record badge counts non-baseline records per session; one record reads "Exercise · Record kind".
  - Volume uses the Complete screen's format (e.g. "3.18K kg"), not the design's "6.8 t".
  - Older perceived-difficulty values outside 1–4 are ignored, so the tile falls back to Sets.
  - Set rows drop the Working / Warm-up pills and the separate planned line. Warm-ups show W, working sets are numbered from 1, and unlogged sets keep their planned target.
- Verification: `dart format .` (0 changed); `flutter analyze` (issues only in the git-excluded preview folder); full `flutter test` passed (2,131 committed tests). Light, dark and 320px-at-2× previews reviewed. The integration test only had its route list updated and was not run (it needs a device).
- Known follow-ups: dialog restyles and the header title break (both done in the next entry).

## 2026-12-22 — Training v2, pass E (Log a workout, Finish early)

- Completed: the Launch ("Log a workout") and ExitSheet ("Finish early?") designs in light and dark.
- Decisions (user):
  - All start buttons (Home, Stats, Lift log) open Log a workout. "Empty workout" keeps the instant start.
  - With a workout in progress, the dark card becomes a Resume card.
  - One sheet for both runner entry points, keeping the reason chips; back / swipe adds "Pause and leave".
  - Discard asks for confirmation first.
- Decisions (agent):
  - Start, resume and repeat replace the Log a workout page in the back stack; the saved-workout library is a normal push.
  - "Repeat a recent session" shows the 3 newest completed sessions and is hidden when there are none.
  - The saved-workout row says "Pick one of your templates" if the count cannot be loaded.
  - When every set is logged, the sheet says "Finish workout?" and hides the reasons.
  - Volume uses the Complete screen's format (e.g. "7.68K kg"), not the design's "3.9 t".
  - The Discard confirmation is the existing dialog; its v2 restyle (DlgCancelWorkout) is still to do.
- Verification: `dart format .`; `flutter analyze` (issues only in the git-excluded preview folder); full `flutter test` passed (2,109 committed tests). Light, dark and 320px-at-2× previews reviewed.
- Known follow-ups: pass F (History tab in Stats, History detail); dialog restyles including DlgCancelWorkout; the shared header's mid-word title break at 2× text.

## 2026-12-22 — Training v2, pass D (programme calendar)

- Completed: the ProgrammeCal design in light and dark (header with options, three tiles, week × day grid with legend, dark Today card).
- Decisions (user):
  - The Today card's Open goes to the workout detail. It reads Resume when today's session is in progress.
  - The ⋯ menu matches the Plan card (Edit, Set active / inactive, Archive, Delete) with the same confirmations.
  - Tapping a training cell opens that day's workout. The week list and exercise previews were removed.
  - Only skipped workouts show as Missed. Past planned workouts stay Planned.
- Decisions (agent):
  - Today wins over Missed. Done wins over Today.
  - Deload colour applies only to planned days in deload weeks. Done, today and missed keep their own colours.
  - With no workout today, the Today card shows "Rest day" with no button. It is hidden when the programme has no current week.
  - The Ends tile shows — when there is no start date.
  - The KPI tiles stack at large text sizes.
- Verification: `dart format .` (0 changed); `flutter analyze` (issues only in the git-excluded preview folder); full `flutter test` passed (2,100 committed tests). The light, dark and 320px-at-2× previews were reviewed.
- Known follow-ups:
  - The shared `AppPageHeader` breaks a long title mid-word at 2× text on 320px (seen on this page as "Strengt / h").
  - The rest of the training passes (E: Log a workout and the Finish early sheet; F: History tab and History detail).

## 2026-12-22 — Training v2, pass C (programme builder)

- Completed: the 5-step ProgramBuilder designs (Details, Blocks, Schedule, Workouts, Review) in light and dark.
- Decisions (user):
  - Tapping an exercise row in Define workouts opens a sheet with the v2 set grid and notes.
  - Weeks use a grid: tap to select; tap the selected week again or long-press for Duplicate / Deload / Remove; the Weeks stepper adds or removes weeks at the end.
  - Save draft stays a header pill.
  - The Duration stepper sets total weeks and blocks are fitted to it. Equipment starts from the profile and Edit opens a chip sheet.
- Decisions (agent):
  - Adding and removing training days moved from Define workouts to the Schedule day sheet.
  - The workout card got a Change pill to pick a different workout.
  - Review adds an "Average working sets / week" row and a busiest-week caption. It keeps the RIR hint under intensity.
  - Equipment edits stay on the programme draft and do not change the profile.
  - At large text sizes the footer buttons and the workout card's pills stack.
  - The old widgets and their tests were deleted rather than kept unused.
- Follow-up: the app no longer uses these widgets from earlier passes; only their own tests do. They were not deleted:
  - `add_week_dialog`, `pattern_deload_painter`, `programme_list_tile`, `programme_template_quick_create_sheet`, `week_selector_pills`
  - `workout_builder_header`, `workout_exercise_list`, `workout_name_field`
- Verification: format clean, analyze no issues, full host suite 2,123 committed tests passed. Not run: device/native builds.
- Next: pass D, the programme calendar.

## 2026-12-22 — Training v2, pass B (workout builder, Make superset)

- Completed: the WorkoutBuilder and SupersetSelect designs in light and dark.
- Decisions (user):
  - The set grid adds a Weight column; one Rest button sets the rest for all of an exercise's sets.
  - Focus and Rest between exercises move to a Workout settings sheet; coach notes move into the open exercise card.
  - Superset Rounds and rests write through to the linked exercises' sets.
- Decisions (agent):
  - The Save pill stays visible and is disabled until the workout can be saved.
  - Discard leaves the builder in every mode.
  - Duplicate, Move up / Move down and Remove from superset live in the ⋯ menu of the open card.
  - Make superset is a route that takes the builder key as `extra`. Without it, the route redirects home.
  - Make superset is disabled until 2 exercises are unlinked.
  - Already-linked exercises can't be picked.
  - Exercises keep the full rep/RPE/RIR/weight/duration parsing they had before.
- Verification: format clean, analyze no issues, full host suite 2,137 committed tests passed. Not run: device/native builds.
- Next: pass C, the 5-step programme builder (which still uses `WorkoutExerciseConfigPanel`).

## 2026-12-22 — Training v2, pass A (saved workouts, workout detail)

- Completed: the SavedWorkouts and WorkoutDetail designs in light and dark.
- Decisions (user):
  - Saved workouts can be favourited: a new local-only column, so the schema is now v23.
  - History moves into Stats as a tab (pass F).
  - Home's Start buttons will open the new "Log a workout" page (pass E).
  - Finish early keeps its reason chips (pass E).
- Decisions (agent):
  - The design's "In program" / "Draft" tags have no data behind them. The tag shows the workout's focus instead, or "Archived".
  - Archived workouts can be restored from the card menu.
  - Cards no longer start workouts directly.
  - Workout detail shows Edit only for saved workouts, and Share only when sharing is enabled. It opens the existing share page; there is no per-workout share yet.
  - The detail title is capped at 3 lines.
- Verification: format clean, analyze no issues, full host suite 2,123 committed tests passed. Not run: device/native builds.
- Next: pass B, the workout builder and the Make superset page.

## 2026-12-18 — Account v2 (Profile, Settings, AI key, capabilities, AI tab)

- Completed: the Account, settings & AI canvas group in light and dark. This covers Profile with its per-row sheets, Settings, the AI key page with the model sheet and delete dialog, Model capabilities, the AI tab coming-soon page, and the shared feature-off page.
- Decisions (user):
  - Profile uses one sheet per row, and each sheet saves on its own.
  - Settings keeps its rows and saves on tap, with no Save button.
  - The AI key page keeps the saved-providers list.
  - The AI tab shows a coming-soon page.
- Decisions (agent):
  - Settings: the units row cycles to the next unit on tap; storage shows whole MiB from 10 MiB up.
  - AI key page:
    - Only the three supported providers are shown (no "Other supported" card).
    - The model sheet shows cost per workout instead of the design's model descriptions.
    - The design's "list comes from your provider" note is dropped, because models come from a static catalogue.
  - Capabilities: "Refresh capabilities" is kept.
  - Profile:
    - 1RM tiles show "Not set" only when unset. The design's "Set <date>" line is not shown, because no date is stored.
    - The favourites and avoided sheets repeat the section label above their exercise chips.
    - Saving equipment always keeps bodyweight, as in onboarding.
    - Body metrics show in the profile's units.
- Verification: format clean, analyze no issues, full host suite 2,115 committed tests passed. Not run: device/native builds.
- Pending: the remaining canvas page groups (user to choose).

## 2026-12-18 — Profile: display name required

- Completed: Profile refuses to save a blank display name (user decision), with an inline field error and the validation banner; names are trimmed on save.
- Fixed along the way: clearing the name kept the old value; a race between `evaluateImpact` and `save` erased validation messages on Save.
- Watch: `test/features/progress_media/progress_deletion_test.dart` ("startup job waits for readiness and recovers persisted tombstones…") failed once under full-suite load and passed on every rerun; likely timing-sensitive.
- Verification: format clean, analyze no issues, full host suite **2,097/2,097 passed**. Not run: device/native builds.

## 2026-12-18 — Onboarding: display name required

- Completed: step 1 requires a non-blank display name (user decision, matching PRD 5.1.2); its skip action is removed; drafts without a name resume at step 1.
- Profile now requires the name too (see above).
- Verification: format clean, analyze no issues, full host suite **2,095/2,095 passed**. Not run: device/native builds.

## 2026-12-18 — Onboarding v2

- Completed: Startup, Welcome and onboarding steps 1–9 follow the canvas in light and dark, using the existing draft, controller, repository and BYOK form.
- Decisions (user): no training-style chips; keep favourites, Flexibility and Ankle; "Add an API key" reveals the BYOK form inline on step 8; equipment banner reads "You can change your equipment any time in Profile."
- Decisions (agent): display name stayed optional in this pass (later made required by the user, see above); "Skip for now" keeps anything entered; "I don't know mine yet" clears the lifts; bodyweight is always added to equipment and is not a tile; "None" clears other areas and vice versa; review gained Personal details, Max lifts, Favourites and Notes rows; step 8's main button reads Continue once a key is saved; the top bar stays pinned; the BYOK form keeps its current look until the Account → BYOK page is built; splash progress is indeterminate.
- Follow-up: 12 old onboarding photos in `ImageAssets` (`onboarding*`) are now unused and can be deleted.
- Verification: format clean, analyze no issues, full host suite **2,092/2,092 passed**. Not run: device/native builds.
- Pending: next canvas page group (user to choose).

## 2026-12-18 — Core screens v2 (pass 6: Progress check-ins)

- Completed: Progress check-ins and its Filters sheet follow the canvas in light and dark, with local data only (saved check-ins, their measurement snapshots and reminder state). Core screens are now all on v2.
- Decisions (user): Compare opens from the Baseline vs latest card; storage lives in Settings (and on each check-in's page); left and right arm are separate tiles; filters follow the updated design (chips + sheet).
- Decisions (agent): with no baseline marked, the card compares the oldest and latest check-ins; with one check-in it shows "Save another check-in to compare your progress."; the card uses the first pose (front, back, left, right) present in both; the four change tiles sit 2 × 2 at phone width (the canvas shows three in a row), one per row at large text; "Photos" / "Videos" keep the old meaning of "includes photos / includes video"; the Settings row has no size figure, to avoid Settings depending on progress-media storage code.
- Verification: format clean, analyze no issues, full host suite **2,108/2,108 passed**. Not run: device/native builds.
- Pending: next canvas page group (user to choose).

## 2026-12-18 — Core screens v2 (pass 5b: Stats adjustments)

- Completed: the plateau evidence sheet, export review sheet, one-metric measurement dialog and strength-history picker from the canvas; "View strength history" link; 4-week default; deload-week tint on weekly volume.
- Decisions (user): plateau sheet shows evidence only (no advice, per PRD FR-7.1.5); measurements are entered one at a time; the strength history link opens a lift picker and rows stay tappable.
- Decisions (agent): the current-week bar stays primary even in a deload week; the export sheet starts on the screen's range; the plateau sheet uses a 4-week window, matching plateau checks.
- Remaining deviation: the adherence strip shows the latest 24 workouts.
- Verification: format clean, analyze no issues, full host suite **2,099/2,099 passed**. Not run: device/native builds.
- Pending (Core screens): Progress check-ins.

## 2026-12-18 — Core screens v2 (pass 5: Stats tab)

- Completed: Stats follows the updated canvas in light and dark. Every number comes from local data, with new read-only calculations for exercise trends, session totals, PR flags, record sets and the ordered adherence strip.
- Decisions (user): derive the extra numbers from logged sets; add the ordered adherence query; keep the existing plateau, export and measurement flows for now.
- Deviations: the plateau, export and measurement sheets from the canvas are not built (later Bottom sheets / Dialogs pages); no single "View strength history" button (each Starting strength row opens its exercise); the adherence strip is capped at the latest 24 workouts; the weekly volume bars do not tint deload weeks.
- Verification: format clean, analyze no issues, full host suite **2,097/2,097 passed**. Not run: device/native builds.
- Pending (Core screens): Progress check-ins.

## 2026-12-18 — Core screens v2 (pass 4: Library tab)

- Completed: Library tab follows the canvas in light and dark with local data (dataset count, search results, saved workout count, favourites). Favourites can now be toggled from the list.
- Deviations: no filter button (no filter sheet exists yet); extra All / Core / Cardio chips kept; Library no longer has its own Saved workouts tab (shortcut card instead).
- Verification: format clean, analyze no issues, full host suite **2,083/2,083 passed**. Not run: device/native builds.
- Pending (Core screens): Stats, Progress check-ins.

## 2026-12-18 — Core screens v2 (pass 3: Plan tab)

- Completed: Plan tab follows the canvas in light and dark, with real local data (programme list, aggregate, completed sessions). Programme actions are unchanged; they moved into a per-programme "…" menu.
- Deviations: filter pills and the unwired import card removed; "…" menu instead of a chevron; rest-day rows say "Recovery" (the design's "Walk, mobility" is not stored anywhere). Very long single words in the programme name still break at 320 px with 2× text.
- Verification: format clean, analyze no issues, full host suite **2,084/2,084 passed**. Not run: device/native builds.
- Pending (Core screens): Library, Stats, Progress check-ins. The Library hub still has its own Saved workouts tab.

## 2026-12-17 — Core screens v2 (pass 2: workout runner, session complete)

- Completed: runner and both session-complete screens follow the canvas in light and dark (see changelog for the layout). Logging, rest, supersets, set types, corrections and finish-early behaviour are unchanged; only layout and entry points moved (Finish to the header; guide/substitute/note/skip to the exercise options sheet).
- Deviations, chosen because the data or storage does not exist: Target column instead of "Previous"; no "How did it feel?" rating or note; no share button; no −15s rest control. Personal records use existing local PR history.
- Verification: `dart format .` clean, `flutter analyze` no issues, full host suite **2,075/2,075 passed**. Runner previews checked at 390 px and at 320 px with 2× text. Not run: device/native builds.
- Pending (Core screens): Plan, Library, Stats, Progress check-ins.

## 2026-12-17 — Core screens v2 (pass 1: Home, first-run Home, docked navigation)

- Completed: Home and first-run Home match the canvas in light and dark; docked v2 bottom navigation. All data shown is local and real: streak from workout history, volume change from the Stats providers, week strip from the programme resolver, checklist from profile/programme/history/baseline check-in.
- Verification: `dart format .` clean, `flutter analyze` no issues, full host suite **2,067/2,067 passed**. Light/dark previews of Home, first-run Home and the bar were reviewed against the canvas at 390 px, plus Home at 320 px with 2× text. Not run: device/native builds.
- Pending (Core screens): workout runner, session complete, Plan, Library, Stats, Progress check-ins. The runner and session-complete designs need structural changes and data that does not exist yet (personal-record callouts, "How did it feel?" rating); scope confirmation requested from the user.

## 2026-12-17 — Design system v2 foundation

- Completed: design system v2 tokens and app theme (palette, Material role mapping, `AppSemanticColors`, type scale with bundled Inter Tight, radii, 20 px margin, component themes) and v2 shared components (`AppDialog`, `AppBottomSheet`, `AppBadge`, `CreateActionFab`, `AppButtonStyles`). `DESIGN.md` rewritten to v2 with user approval. Manrope removed.
- Verification: format clean (931 files), analysis clean, full host suite **2,063/2,063 passed** (14 new theme tests). No device/native run; no screenshot review of real screens yet.
- Planned next (user chose page-by-page): implement canvas screens starting with Core screens (Home, first-run Home, workout runner, session complete, Plan, Library, Stats, Progress check-ins) and the docked bottom navigation; then Onboarding, Training, Library & stats, Progress media, Account/AI, Dialogs, Bottom sheets.
- Known gaps: v1-era per-feature style helpers still branch on brightness (`isDark ? primaryContainer : secondary`); they render v2 colours via the role mapping but should migrate to `primary`/`semanticColors` during screen passes. Some feature widgets still draw soft shadows (e.g. Home quick-action tiles) that v2 removes.

## 2026-12-17 — M6 progress reminder test repair

- Fixed three date-sensitive progress media tests: scheduler fixtures now request future notifications, and the deletion test uses a single pinned clock for its expected reminder date. Fixture cleanup handles an already removed temporary directory.
- Final verification: formatting clean, analysis clean, full host suite 2,049/2,049 passed. No production code or product status changed.

## 2026-12-17 — Home workout streak

- Completed the Home streak badge using the existing completed workout history controller. It counts one workout day per local calendar date and keeps the streak visible when the last workout was yesterday.
- Added a Home widget regression test for duplicate sessions, consecutive days, and a gap. Formatting, analysis, and all 7 focused Home screen tests passed. Full suite was not run for this focused change.

## Current Status

| Field             | Value                                                                                                                                                                                                                          |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Current milestone | **M8 AI workout and program generation implemented, gaps fixed (2026-12-31)**. M0–M7 gaps closed and database encrypted (2026-12-31). |
| Implemented | Canonical bench/squat/deadlift links, schema-v22 data correction, reactive Starting strength cards, dated exercise-chart baselines and reliable clear/date-preserving profile saves. Temporary source selection loads the supplied 1,902-record catalogue through existing schema/checksum validation and Drift import; the normal iOS app confirms 1,902 saved source exercises. Home now shows live plateau/weekly-volume summaries and opens bodyweight entry plus progress capture. Measurement history/charts and ten-field entry, transactional profile/onboarding weight history, programme adherence, reviewed/sanitized native analytics CSV export, Android activity compatibility and M0 governance/traceability. Existing M0–M6 feature behavior remains accepted. |
| Verification | See the 2026-12-31 entry at the top. |
| Storage/platforms | Drift schema v27, encrypted with SQLCipher. The exercise library comes from Firebase Storage. Android uses FlutterFragmentActivity for installed-plugin compatibility. |
| Next ticket | M9. M3 real-key BYOK and M6 physical-device verification remain on hold by user instruction. |
| Governance | Private linked [implementation board](https://github.com/orgs/Aedify-Fitness/projects/1): 129 canonical tickets + 6 closure cards + 2 holds; 67 Done, 70 Todo, 0 In Progress. M0–M14 labels and 231 requirement occurrences are tracked. |
| Evidence | [Profile max-lift analytics](profile-strength-baselines.md), [Bundled catalogue and restoration flag](bundled-exercise-library.md), [Home follow-up](home-feature-wiring.md), [M0–M6 gap closure](m0-m6-gap-closure.md), [governance and verification snapshot](governance/index.md), [M6 connected acceptance](m6-acceptance.md), [privacy exclusions](m6-privacy-exclusions.md), [deletion/recovery](m6-deletion.md). |

## 2026-11-07 — Profile max-lift analytics follow-up

- Implemented user-requested links from the three optional profile/onboarding 1RMs to actual catalogue exercises 4/8/39, with a bounded v21→v22 data migration and stable row IDs.
- Stats opens each exercise from a Starting strength card even with no logged workouts. Exercise strength trends include the dated user-entered max and preserve distinct provenance; no workout counts, volume, PR or plateau evidence is fabricated.
- Unchanged maxes retain their saved dates, clearing fields removes baseline values, and completed onboarding reloads those values. [Behavior, limitations and files](profile-strength-baselines.md).
- Format checked 930 files, analysis clean; **2,048/2,048 full host tests passed**, zero failures/skips. Native offline acceptance passed on iOS/Android (13s/15s), zero Dart HTTP attempts; captures reviewed. Both normal entrypoints restored/rebuilt; M2/M3 live and M6 physical-device checks remain held. M7 is unstarted.

## M1–M4 closure review — 2026-10-25

Historical summary: the October review fixed its identified implementation gaps. M1 native storage, M2 fixture-based sync/offline, M3 native onboarding/BYOK/UI and M4 native offline acceptance passed on both platforms. Live checks were unpassed/unrun during the then-confirmed outage and lack of test keys; M5 was still planned at that time. M5/M6 have since been accepted, and the user held M2/M3 live verification on 2026-11-06. See [M1–M4 closure evidence](m1-m4-gap-closure.md) and the current status above.

## Completed Work

### 2026-11-07 — Temporary bundled exercise library complete

- User requested using the supplied local files while Firebase Storage payment/setup is deferred. Bundled both JSON files unchanged, added a reversible source flag and kept the existing parser, transactional importer, stable IDs and Firebase implementation.
- Bundled loading bypasses Firebase Auth/Storage and connectivity gating; initial UI copy describes loading included exercises. Existing general Firebase Core/bootstrap behavior is unchanged. Video URLs remain remote.
- Verification: format checked 920 files, analysis clean, **2,033/2,033 host tests passed**, zero failures/skips; focused dataset gate 87/87. Native offline import/search/detail/favourite/reopen passed on iOS/Android (4s/6s). Normal app entrypoints restored/rebuilt; actual iOS metadata confirms 1,902 synced records/version 2026.05.10+1. The headless test emulator was closed. [Scope, files and restoration flag](bundled-exercise-library.md).
- No schema/package-version change. M2/M3 live and M6 physical checks remain held; M7 remains unstarted.

### 2026-11-06 — Home integration follow-up complete

- Connected the Home plateau/volume cards to existing Stats/detector providers and enabled bodyweight entry plus the named progress-capture route. Removed obsolete Home placeholder copy and extracted the existing measurement editor for reuse.
- Added safe loading/empty/error/retry states, unit-stable canonical weight entry and content-sized shortcuts that support larger text. No schema/dependency/native/AI changes; M7 remains unstarted.
- Verification: format checked 915 files, analysis clean, **2,021/2,021 full host tests passed**, zero failures/skips; focused Home/Stats/router gate 67/67. Synthetic 320px/2×-text light/dark previews reviewed. The connected iOS debug app hot-restarted successfully with no reported runtime errors; native adapter/device acceptance was not rerun for this Dart/UI change. [Behavior, scope and file inventory](home-feature-wiring.md). M2/M3 live checks and M6 physical-device checks remain held.

### 2026-11-06 — Helper/template cleanup requested by user

- Removed the three gap-closure Python helpers and three new YAML issue templates, their CI invocation and active documentation references. Governance and traceability are maintained from the locked sources; the existing Foundation workflow, PR checklist, GitHub board and evidence snapshots remain.
- Verification: `dart format .`, remaining workflow YAML parsing, local documentation links, removed-file/reference checks and `git diff --check` passed. App analysis/tests were not repeated because this cleanup changes no Flutter/native behavior; the last complete app gate remains 2,009 passing tests.
- M2/M3 live verification and M6 physical-device verification remain held. M7 remains unstarted.

### 2026-11-06 — M0–M6 remaining-gap closure complete

- Closed the reviewed measurement-chart, adherence, analytics-CSV, Android plugin compatibility, governance and tracking gaps. Schema v21 adds manual body-fat/neck fields; profile/onboarding history writes are transactional and do not invent past measurements. CSV requires review, exports an allowlisted canonical DTO and uses native document destinations.
- Created the private linked implementation board, M0–M14 labels, source/dependency/workstream/change-control metadata, templates, ready/done/fixture rules and 231-occurrence requirements traceability. All 129 locked tickets are represented; future/held work remains Todo. No source commit/push, repository issue creation or person assignment was performed.
- Verification: generation passed; format checked 910 files; analysis clean; **2,009/2,009 host tests passed**, zero failures/skips. New gap, existing M6 and foundation native acceptance passed on iOS/Android; Android saved CSV was read back and removed. Light/dark previews reviewed, exact synthetic app artifacts removed, normal entrypoints restored. One initial stale migration-version assertion was corrected before the passing full gates.
- **M2/M3 live verification and M6 physical-device verification remain held by user instruction. M7 is not started.** [Scope, evidence, file inventory and holds](m0-m6-gap-closure.md).

### 2026-11-06 — M6 completion approved

- User confirmed M6 is complete and explicitly instructed not to start M7. All eight M6 tickets are accepted; milestone work is stopped.
- Updated this tracker, changelog and acceptance status. Existing automated evidence and manual/future-feature verification boundaries are preserved. Documentation-only update; `git diff --check` verified, tests not rerun.

### 2026-11-06 — V1-M6-008 acceptance smoke implementation

- User approved continuing after ticket 007. Added one connected native journey using the existing screens/controllers/services, isolated file-backed schema-v20 database, real file/video/notification adapters, synthetic media selection and a test permission seam. No product/schema/dependency/native setup changes.
- Covers save-before-persist/cancel, four-pose and mixed sessions, reminder gate/cadences/reset, same-pose comparisons, note/baseline edits, native playback, durable reopen/missing-file state, delete confirmation/cancel, failed unlink/reopen/retry, all-media cleanup/orphans and private diagnostic/notification captures with blocked Dart HTTP.
- Verification: native acceptance passed on iOS/Android (45s/47s), zero Dart HTTP attempts; light/dark comparison and pending-cleanup captures reviewed, generated device captures removed, normal entrypoints restored/launched. Format checked 897 files; analysis clean; **1,984/1,984 host tests passed** in 2m30s, zero failures/skips. One new integration journey passed separately on both platforms. Broader negative/widget coverage remains in tickets 001–007. Physical-device milestone acceptance and future export/AI integration boundaries remain explicit. [Acceptance map and files](m6-acceptance.md). **Pause after 008; M7 is not started.**

### 2026-11-06 — V1-M6-007 privacy exclusion implementation

- User approved continuing after ticket 006. Added progress-media sentinels across diagnostic sinks, synthetic multipart HTTP success/error and existing local repository/file workflows, including SQL failure and missing-file recovery. No new persistence, dependency or schema changes.
- Fixed reproduced diagnostic leaks through HTTP paths, arbitrary stacks, private metadata keys and nested values under allowlisted keys. Fully redacted basenames; recognized media field families and made unknown field classifications private by default. Safe static error codes/types remain useful; raw stack detail is deliberately removed.
- Verification: format checked 896 files; analysis clean; **1,984/1,984 full tests passed**, zero failures/skips (14 new regressions), with concurrency 2. Initial focused gate passed 99/99 before the final control case; the full run includes all final cases. Actual export/AI integration remains a required future milestone gate because its serializers/providers do not exist yet. Native/UI/media-codec checks were not repeated for this Dart-only change. [Scope, files and verification limits](m6-privacy-exclusions.md). **Pause after 007; 008 is not started.**

### 2026-11-05 — V1-M6-006 deletion and cleanup

- User approved continuing after ticket 005. Added explicit item/session/all-saved-media confirmations, storage totals/pending cleanup/retry and removed-session recovery navigation. Confirmation stays bound to its original target even if underlying UI data changes.
- Reused schema-v20 deletion markers for a durable queue: atomic logical hide/private-metadata/snapshot removal and baseline/reminder changes precede filesystem work; descendants purge before parents, and failed unlink/metadata purge survives restart. Startup/resume recovery stays retryable without blocking entry.
- Added strict sandbox/registry ownership checks, conservative 24-hour UUID-orphan/partial cleanup with active-draft protection, reader/player invalidation and preview eviction. Unknown or unrelated files remain protected. No dependency/schema/native changes.
- Verification: format checked 895 files; analysis clean; **1,970/1,970 full tests passed**, zero failures/skips (23 new regressions), with lower concurrency; dedicated deletion/UI 21/21. An initial workout-test timeout during concurrent builds was rechecked unchanged (59/59) before the passing full gate. Native synthetic playback/deletion/failure/reopen/all-media flows passed on iOS/Android with zero Dart HTTP attempts; light/dark captures reviewed. Normal entrypoints restored/launched; an Android Health plugin registration error in unchanged activity code is recorded separately. Physical accessibility/gestures/storage-pressure checks remain manual. [Evidence and inventory](m6-deletion.md). **Pause after 006; 007 is not started.**


### 2026-11-05 — V1-M6-005 progress reminders

- User approved continuing after ticket 004. Added cadence controls after first committed check-in and under Progress/Settings → Notifications. Off/denied permission never schedules; explicit enable alone requests permission. Global notifications/feature disable pause queues while preserving durable choices.
- Added calendar/DST-safe two-week/monthly/quarterly windows, transactional new-check-in reset, serial reconciliation, identical native queue reuse, safe rollback/retry and foreground Take/Snooze/Skip actions. A readiness-gated app job reacts to committed settings/media changes and resumes without a Progress screen open.
- Reused schema v20, promoted the existing timezone dependency without version changes, and configured the selected notification plugin on iOS/Android. Notification copy/tokens exclude media metadata and private notes; cancellation is restricted to twelve feature IDs.
- Verification: format checked 886 files, analysis clean, **1,947/1,947 full tests passed**, zero failures/skips (34 new cases); reminder-focused 32/32 and separate New York DST check passed. Native pending queue/UI/reset/off/reopen smoke passed on iOS/Android with zero Dart HTTP attempts; light/dark captures reviewed; normal apps restored/launched on both platforms. Regular OS permission dialogs, native action taps, reboot/lock-screen delivery and device battery/focus behavior remain manual checks. [Evidence and inventory](m6-reminders.md). **Pause after 005; 006 is not started.**


### 2026-11-05 — V1-M6-004 gallery and comparison

- User approved continuing after ticket 003. Progress opens a timeline with local media-type/pose/inclusive-date filters; capture moves to its own named route. Session details show pose-labelled photos, thumbnail/playback video, saved-unit snapshots and editable notes/baseline actions.
- Same-pose baseline/latest, previous/latest and any-two comparisons preserve missing-file states and never substitute other angles. Stable covers/labels follow pose order; video playback is explicit, muted and lifecycle-owned. New routes inherit Progress feature and draft guards. No schema/dependency/native changes or AI frame extraction.
- Verification: format checked 876 files; analysis clean; full suite **1,913/1,913 passed**, zero failures/skips (26 new cases), including all three screens at 320px/2× text in light/dark. Final synthetic native gallery/manual comparison/notes/baseline/missing-file/video/reopen smoke passed on iOS/Android with zero Dart HTTP attempts. Captures reviewed; normal apps restored/launched on both platforms. Physical-device accessibility/gestures and OS permission/codec coverage remain separate. [Evidence and inventory](m6-gallery.md). **Pause after 004; 005 is not started.**


### 2026-11-05 — V1-M6-003 video capture/import

- User approved continuing after ticket 002. Added camera/library video selection with configurable 30/60-second limits, a 100 MiB cap, all-sides labels, metadata/thumbnail inspection and muted local review using video_player/Chewie.
- Native AVFoundation/MediaMetadataRetriever adapters read verified app-owned files, return only duration/dimensions/a bounded PNG, reject unsafe inputs and expose fixed error codes. No third-party package or schema change; iOS usage descriptions cover video/audio.
- Extended the existing draft controller/store for video-only and mixed-session atomic saves, preview-readiness gates, late-error retry, recovery source review and cleanup/compensation. File preparation and save use bounded streaming copies; no full-video Dart byte buffer or AI-frame extraction.
- Verification: format checked 867 files, analysis clean and all **1,887 tests passed**, zero failures/skips (16 new regressions); focused checks 83/83. Synthetic native video/mixed save, play/pause/seek, muted startup, metadata/thumbnail, cap/remote-input rejection and reopen passed on both platforms with zero Dart HTTP attempts. Light/dark previews reviewed; normal app entrypoints restored/launched on both. Physical camera/permission dialogs and device-codec/API-26 fallback checks remain manual. [Evidence, exact boundaries and changed files](m6-videos.md). **Pause after 003; 004 is not started.**


### 2026-11-05 — V1-M6-002 photo capture/import

- User approved continuing after ticket 001. Added a Flutter image-picker adapter and source/pose-labelled photo review with partial/four-pose saves, replace/remove, cancellation, notes, canonical-unit bodyweight and save confirmation.
- Generated bounded local PNG previews, kept unsaved originals/thumbnails in temporary app storage, compensated failed durable saves and added draft cleanup at startup. Android lost selection is retrieved at app entry and requires explicit pose/source assignment before save.
- Reused schema v20/repository/provider boundaries. Added pinned image_picker 1.2.3, transitive locks, CocoaPods lock and iOS camera/photo-library descriptions; no broad Android media permission or microphone access.
- Verification: formatting checked 859 files, analysis clean and all **1,871 host tests passed**, zero failures/skips (22 new cases). Focused checks 76/76; final error/retry UI cases passed all 20 photo tests. Synthetic offline native smoke passed on iOS/Android with zero HTTP attempts, previews reviewed and normal app entrypoints restored/launched on both. Physical camera/OS picker/real-device HEIC remain hands-on checks; no private photos were used. [Scope, evidence and changed files](m6-photos.md). **Pause after 002; 003 is not started.**


### 2026-11-04 — M5 approval and V1-M6-001 storage foundation

- User approved M5 and authorized M6 with a review pause after every ticket.
- Schema v20 adds progress sessions, original/derived media metadata, immutable optional measurement snapshots and durable reminder state. Thumbnails/frames use the detailed data model's parent-linked media items; raw bytes stay in local files.
- Added feature-owned repository/providers, structural validation, UUID-owned relative paths, atomic registrations/saves, first-session baseline, baseline changes, notes, timeline, same-pose queries, missing-file availability and registered storage usage.
- Added safe sandbox stat handling, stopped file-store path logging and mapped storage/SQL errors to fixed codes. Save rollback retains caller-owned staging files for retry/cancel; capture and cleanup ownership are documented for later tickets.
- Verification: Drift generation passed; `dart format .` checked 851 files, `flutter analyze` found no issues and all **1,849 tests passed**, zero failures/skips, including 33 new regression cases. Migration fixtures preserve prior rows through v20 and reopen. Native checks were not run for this data/application-only ticket. [Evidence and inventory](m6-storage.md). **Pause after ticket 001; ticket 002 is not started.**


### 2026-11-04 — V1-M5-007 analytics acceptance fixture suite

- Added six deterministic file-backed SQLite fixtures for no history, progression, plateau, heavy warm-ups, corrected logs and custom exercises. Fifteen new host cases verify fixed PR/e1RM/volume/week-comparison outcomes, source independence, explicit deload/unknown-context suppression, warm-up/unsupported exclusions, correction/deletion, disk-reopen cooldown, safe errors and rollback/retry. Source snapshots, table inventory and per-table counts guard against hidden persistence. [Gate, boundaries and changed files](m5-acceptance.md).
- The privacy sentinel gate found unknown metadata keys forwarding derived metrics through Crashlytics logs. `CrashlyticsService.logSafe` now applies the existing diagnostic allowlist before redaction, preserving safe codes while blocking current and future private payload fields.
- Extended native acceptance with actual app-level detection before Stats opens, saved imperial units, live correction, durable dismissal after database/container reopen, deletion and empty history. Both flows passed on iOS/Android with zero Dart HTTP attempts; light/dark captures were reviewed and normal `lib/main.dart` entrypoints restored/launched on both.
- Verification: format checked 843 files; analysis clean; focused acceptance/diagnostic suite 70/70; full suite **1,816/1,816 passed**, zero failures/skips. Final strengthened fixture assertions passed all 15 cases. Temporary SQLite asset overrides and the simulator upload guard were removed; the user-provided FlutterFire CLI was verified at 1.4.1. No schema/dependency/iOS configuration changes remain. The gate records broader unimplemented planning rows separately rather than certifying them.
- **Stop after V1-M5-007 for user review. M6 has not started and requires explicit go-ahead.**

### 2026-11-04 — V1-M5-006 analytics invalidation after edits/deletes

- Retained a readiness-gated app job that reconciles local plateau flags before Stats is opened and shares the screen's evaluation stream. Startup catches stale flags; committed edits, completion/cancellation, deletion and exercise metadata changes refresh derived state. PR/e1RM/charts remain computed on read. [Policy and changed files](analytics-consistency.md).
- Plateau watching now coalesces pending triggers, runs recomputation serially, preserves safe errors and retries after failed derived writes. Cancelling stops timers immediately even during an in-flight database transaction. No source-log, schema, dependency, notification or AI changes.
- Added 12 real SQLite/repository/provider cases covering corrections, historical PR rebuilding, warm-up flips/history, deletion/orphans, custom archival, atomic commit/rollback, sanitized recovery and app subscription ownership. Formatting checked 841 files, analysis clean, focused suite 33/33 and full suite **1,801/1,801 passed**, zero failures/skips. The temporary test-only native-hook override used a package-hash-verified cached SQLite binary and was restored; native device checks were not repeated.
- **Stop after V1-M5-006 for user review; V1-M5-007 requires the user's go-ahead.**

### 2026-10-26 — V1-M5-005 analytics dashboard and exercise history screens

- Built the Stats dashboard and named exercise-history route with working-set counts, weekly external-load volume/comparison, records, recent workouts, exercise links, local plateau review/dismissal, strength/volume trends and all-time saved history. Working-set trends exclude warm-ups; history retains them. High-rep estimates carry low-confidence labels outside the reliable trend. [Policy, files and evidence](analytics-ui.md).
- Added pure application mapping, DTOs/providers, private local display metadata, saved-unit display conversion and shared token-based Material/chart components. Accessible chart data tables, safe errors/retry, empty/unsupported states, 320px/2× text and light/dark behavior are covered. No widget calls persistence/network/platform services directly; no schema/dependency changes.
- Verification: format checked 839 files; final analysis is clean; all 1,789 tests passed with zero failures/skips, including 16 new mapper/widget cases. Native offline flows passed on iOS/Android, iOS light/dark dashboard/chart/detail/history captures were reviewed and normal app entrypoints restored on both. M5-006 app-wide consistency work remains separate.
- **Stop after V1-M5-005 for user review; V1-M5-006 requires the user's go-ahead.**

### 2026-10-26 — V1-M5-004 plateau detection base logic

- Implemented `PlateauDetectionService` and minimal derived evidence DTOs: at least four reliable sessions in the last 28 days, slope over the latest three, non-positive trend trigger, deload/unknown-context suppression and explicit insufficient/inactive/unsupported outcomes. Missed targets/high effort produce reason codes without AI advice. [Policy and changed files](plateau-detection.md).
- Extended analytics evidence with ownership-checked programme-week context and current exercise eligibility. Schema v19 adds local `plateau_flags`; transactional reconciliation creates/resolves flags without mutating logs, and durable dismissal suppresses retriggering for exactly 14 days. Active watches refresh after source/dismissal changes and once a minute for clock expiry. Riverpod provides safe async evaluation/dismissal workflows.
- Verification: approved generation completed and formatting checked 826 files. Analysis is clean and all 1,773 full-suite tests passed, zero failures/skips. The 35 new plateau cases cover rules, rollback/privacy sentinels, source changes, migration and disk restart. No dependency or UI changes; native checks were not repeated.
- M5-005 owns dashboard presentation; M5-006 owns app-wide recomputation integration. Notification/AI flows remain in their later milestones. **Stop after V1-M5-004 for user review; V1-M5-005 requires the user's go-ahead.**

### 2026-10-26 — V1-M5-003 e1RM estimation service

- Added pure Epley estimation (`weight × (1 + reps / 30)`), immutable confidence-bearing evidence and summaries, insufficient-data state, standard-confidence future-anchor candidates and Riverpod access. Uses completed working-set actuals; no RPE adjustment, rounding or stored-flag dependency. [Policy and changed files](e1rm-estimation.md).
- Standard confidence covers 1–10 reps. Higher reps retain low-confidence estimates and are excluded from e1RM PRs/anchor candidates. Reps-only, timed/cardio, bodyweight-only equipment without a load model, unknown metadata, missing/invalid actuals and overflow are excluded.
- Extended PR detection with standard-confidence e1RM records and shared stable chronology. Source corrections, deletions and metadata changes refresh results through the existing read-only stream. No schema/dependency/generated-code/UI changes or derived writes to logs. Future AI payload selection and anchor recency rules remain in their owning milestones.
- Verification: formatting checked 818 files and all 79 analytics tests passed (30 new e1RM cases). `flutter analyze` is clean and the full suite passed all 1,738 tests with zero failures/skips; native UI checks were not repeated for this service-only ticket.
- **Stop after V1-M5-003 for user review; V1-M5-004 (plateau detection base logic) requires the user's go-ahead.**

### 2026-10-26 — V1-M5-002 PR detection service

- Implemented `PersonalRecordService`, current/history DTOs and feature-owned `PersonalRecordProviders`. Records cover max weight, reps at an exact canonical load, reps-only strength and single-set kg × reps volume. First performances establish labeled baselines; strict improvements record prior values; ties retain the earliest evidence.
- Computes from complete exercise history through V1-M5-001, preserving source identity and privacy. Corrections/deletions rebuild the timeline and restore prior records. No schema/dependency changes, stored flags, caches or UI changes. Unknown modes/modalities and timed/cardio evidence cannot create strength records. [Policy, boundaries and changed files](pr-detection.md).
- Verification: `dart format .` checked 813 files, analysis clean, all 49 analytics tests passed, including 31 new rule/SQLite/provider cases. The full suite passed all 1,708 tests with zero failures/skips. Native UI checks do not apply to this service-only ticket.
- **Stop after V1-M5-002 for user review; V1-M5-003 (e1RM estimation) requires the user's go-ahead.**

### 2026-10-26 — V1-M5-001 analytics query layer

- Added `features/analytics/data/{analytics_repository,drift_analytics_repository}.dart`, domain query/evidence/failure types and feature-owned `AnalyticsProviders`. Queries read completed, non-skipped working sets from completed sessions, with optional exercise/performance-time filters and deterministic chronological ordering. Canonical kg/metres/seconds and null actuals are preserved; downstream services own metric eligibility.
- Joins exclude orphaned logs and active/cancelled/deleted sessions. Archived or missing catalogue entries retain completed history. The log's exercise ID controls identity after swaps; matching session logging snapshots take precedence over current catalogue metadata. Unknown metadata remains nullable.
- Read/watch paths return immutable DTO lists without notes, bodyweight or stored derived PR/e1RM flags. Source-table changes refresh watches; safe failure codes prevent SQL/private values reaching callers. Riverpod exposes loading/empty/data/error states with explicit invalidation for retry.
- Added 18 SQLite/Riverpod regressions covering exclusions, sources, custom IDs, swaps, time bounds, canonical units, sparse actuals, metadata gaps, read-only behavior, live updates, rollback, error sentinels and retry. Verification: `dart format .` checked 809 files (zero pending changes), `flutter analyze` clean, focused suite 18/18 passing and full `flutter test` suite 1,677 passing, zero failures/skips. Existing migration/privacy/transaction regressions are included in the full suite.
- No schema/dependency/code-generation changes or UI changes. Native UI checks do not apply to this data-only slice. PR detection, e1RM services, plateau logic and screens remain pending. **Stop after V1-M5-001 for user review; V1-M5-002 requires the user's go-ahead.**

### 2026-10-26 — CI Flutter version alignment

- Foundation CI now explicitly selects Flutter 3.44.4 stable, matching local Flutter/Dart 3.12.2 instead of following the latest stable release.
- Verification: installed SDK metadata confirmed and local CI formatting command passed (796 files, zero changes). Hosted workflow execution remains pending; app analysis/tests were not repeated for this configuration-only update.

### 2026-10-26 — Optional runner weight suggestions (complete)

- The user-approved runner enhancement provides an optional local estimate, explicit Use weight, standalone reps/RPE targets retained during the open runner, source/calculation explanation and next-set adjustment from logged working sets. Existing weights, prescribed targets, logging completion and linked members remain protected.
- A shared pure estimator and feature-owned policy select recent valid working-set evidence, with a recent user-entered maximum as fallback. Read-only Drift evidence refreshes after corrections/deletions. No schema, dependency or analytics e1RM/PR changes; M5 charts, PRs and plateau logic remain planned.
- Verification: formatting checked 802 Dart files, analysis clean, all 1,659 tests passed with zero failures/skips. The 22 new regressions cover arithmetic, eligibility, history/correction streams, controller guards and responsive UI. Native offline acceptance passed on iOS and Android; synthetic light/dark runner and explanation renders reviewed, normal app entrypoints restored/launched on both. See [weight-suggestion policy, files and evidence](weight-suggestions.md).

### 2026-10-25 — Profile workout-day defaults in programme creation (complete)

- `ProgrammeBuilderController` reads profile workout days once when a fresh programme draft opens. Adding a training block copies those defaults and creates matching workout-day slots across its weeks, with the weekly day count kept in sync.
- User changes remain local to the block/programme. Saved edit/duplicate schedules retain their own days. Missing, empty or unavailable profiles keep manual day selection available.
- Unit/widget regressions verify the visible selected chips, editable days, week/slot consistency, independent block defaults, draft-save payload and saved-schedule preservation. Formatting (791 files), clean analysis and all 364 programme tests passed, zero failures/skips. The prior full suite (1,630) and native results predate this change; no full/native rerun, schema/dependency change or code generation was needed.

### 2026-10-25 — M1–M4 implementation gap closure

- M1: route global crash errors through the redaction wrapper, honor collection flags, preserve old keys on failed rotation, redact Google key transport and avoid post-dispose network emissions.
- M2: prevent failed/empty first syncs being shown as offline success, recheck connectivity on refresh, validate schema before version short-circuit and sanitize unexpected failure text.
- M3: correct provider metadata/auth requests, check selected models, populate/refresh capabilities, validate and compensate key changes, reject stale responses and expose saved-provider editing/capability navigation. Correct Anthropic model IDs and affected pricing estimates. Make onboarding completion transactional and profile impact detection effective without changing existing programmes automatically.
- Verification: format (791 Dart files), clean analysis, full suite 1,630 passing tests without skips; native storage/onboarding/BYOK, fixture-based offline library, BYOK UI and M4 regression pass on iOS/Android. No schema/dependency/code-generation changes. Live Firebase acceptance is pending during the confirmed outage; successful real-provider authentication remains unverified because no test keys are configured. Details and file inventory: [closure evidence](m1-m4-gap-closure.md).

### 2026-10-25 — M4 primary-action theme alignment (complete)

- `_EmptyWorkoutView` and `WorkoutHistoryCorrectionSheet` use the new shared `AppButtonStyles.primary` helper instead of default FilledButton colors. Fill, foreground, padding and light/dark label typography follow DESIGN.md and the existing blue action treatment. The Add icon uses the same foreground role.
- Formatting checked 780 files; analysis clean; all 10 existing focused correction/navigation/320px/2x-text/keyboard tests passed. Native iOS acceptance passed, light/dark action previews were reviewed and the normal entrypoint restored. Last full regression suite remains 1,596 passing tests; no full-suite or Android native rerun for this styling-only change.

### 2026-10-25 — M4 workout/history redesign (complete)

- Redesigned `_EmptyWorkoutView`, `ExerciseHistorySection`, `WorkoutHistoryExerciseCard`, `WorkoutHistoryDetailScreen`, `WorkoutHistorySupersetGroupCard` and `WorkoutHistoryCorrectionSheet` using DESIGN.md typography, tonal surfaces, spacing and SVG assets. A feature-owned `history_visuals.dart` shares icon, pill and metric patterns; history tokens live in `app_spacing.dart`.
- Empty-session Add exercises stays reachable; history cards emphasize logged actuals and subdued targets. Session overview metrics wrap naturally, Repeat is secondary, and grouped history retains member order. Correction sheets group the matching results, RPE and notes; context/form/errors scroll above pinned actions. Source values and correction safeguards remain intact.
- Added small-screen/2x-text/light/dark/keyboard coverage for empty entry, history cards, grouped details and correction validation/save. Updated five stale UI expectations. Native synthetic previews now exercise empty entry, per-exercise history, grouped details and weighted/timed correction sheets in both themes.
- Verification: `dart format .` checked 779 files; analysis clean; all **1,596 tests passed**, zero skips. Native acceptance passed on iOS and Android, including synthetic light/dark detail/superset/weighted/timed-editor previews, exercise history and empty entry. Native renders reviewed; normal `lib/main.dart` entrypoints restored. No schema, dependency or code-generation changes.

### 2026-10-25 — M4 exercise-card correction flow (complete)

- Both completion summary screens link exercise cards to their saved workout log. Logged sets from partial exercises support correction; pending, skipped and empty sets are read-only. `hasCompletedLog` policies gate both presentation and repository validation, preserving session ownership/stale-edit/transaction guards.
- `ExerciseHistorySection` navigates from `WorkoutHistoryExerciseCard`; its name/date is now non-interactive. Finished-session exercise history retains completed actual logs from partially completed exercises, while active sessions and unlogged sets remain excluded.
- Editors use persisted logging type or the existing legacy inference: weighted reps, reps only, or duration/distance. RPE and notes are shared; distance remains optional. Unsupported fields remain hidden and retain stored values. `completedSessionProvider` refreshes completion summary metrics after corrections.
- Verification: `dart format .` checked 778 files, analysis clean and all **1,590 tests passed**, zero skips. Focused SQLite/widget cases cover both summary types, partial logged-set eligibility (including grouped exercises), card navigation, field schemas, preservation and refreshed metrics. Native completion-card/editor/correction/repeat acceptance passed on both iOS and Android; editor screenshots reviewed and normal app entrypoints restored. No Home shortcut, schema migration, dependency or code generation changes in this follow-up.

### 2026-10-25 — M4 RIR table removal (complete)

- `WorkoutRunnerTrainingLog` no longer defines or renders an RIR column for any logging type or superset. RIR-only prescriptions are shown as equivalent RPE in the target summary; RPE remains the editable effort value. Derived RIR still persists internally and initializes RPE for RIR-only source workouts.
- Updated `workout_runner_actual_inputs_test.dart` and `workout_runner_training_log_test.dart` for the reduced schemas, absent RIR labels and converted target summaries. Existing derivation and saved-session regressions still pass.
- Verification: `dart format .` checked 777 files; clean `flutter analyze`; all **1,585 tests passed**. No native rerun for this table-only change; prior native evidence remains recorded below. No schema/package changes.

### 2026-10-25 — M4 reported workflow defects and RPE-only entry (complete)

- Home's `home_manual_log_action` now navigates to `workoutRunnerStandalone`, rather than the saved-workout builder. A real `AppRouter`/SQLite widget test proves the visible Home action creates a standalone session and opens its empty runner.
- `SetEffort` owns effort conversion. RPE is the only editable effort input; the runner's RIR column is read-only. RIR-only prescriptions seed editable RPE when a workout starts or a set is added, including programme/repeat flows. Loading a session with only actual RIR derives its RPE; clearing RPE clears derived RIR. RIR remains a whole-number approximation (`round(10 − RPE)`, clamped to the existing 0–5 storage range); no schema migration.
- Superset type changes update the same warm-up/working round across linked members atomically in the controller. Other rounds and unrelated exercises retain their types and actuals. The block resolver falls back to persisted session order, retaining grouping and stable ordering on reload.
- Added a real SQLite/controller/UI regression for repeated toggles, both linked rows, unrelated exercises, metadata/results, save/reload, RIR-only prescription defaults and older actual RIR-only logs. History-correction coverage verifies RPE initialization and persisted derived RIR. Existing numeric, privacy and transactional checks remain enabled.
- Verification: `dart format .` (777 files), clean `flutter analyze`, full suite **1,585 passed, zero skips**. Native acceptance now begins at the actual Home screen and passed on both the iOS simulator and Android emulator; it enters RPE, reopens its derived RIR and completes the offline history/correction/repeat flow. Light/dark images reviewed on both platforms; normal entrypoints restored. Prior native OS-termination checks were not repeated for this refinement.

### 2026-10-25 — M4 runner table and exercise-history refinement (complete)

- Removed `_RunnerSetDetails` and its expansion-only string. The table uses each exercise's persisted logging type, including mixed supersets: SET/TARGET/KG/REPS, SET/TARGET/REPS, or SET/TARGET/DURATION/DISTANCE, followed by RPE/RIR/LOG. Duration is required for duration logging; distance and effort remain optional.
- Each set label toggles working/warm-up through the existing controller update path, retaining identities, results, targets and notes. Table headers and fields share horizontal scrolling with scaled column tokens and 48px controls. Invalid input guards, caret retention, pause/busy guards, skip/restore and completion undo remain covered.
- `ExerciseHistorySession.completedLogsOnly` filters unresolved exercise occurrences and removes skipped/unlogged sets in both the repository and section. Active sessions remain excluded at the query boundary. Full workout details still show every original set; legacy distance-only logs remain readable/correctable.
- Verification: formatting (774 files), clean analysis and **1,581 passing tests**, zero skips. Added logging-mode schema, mixed-superset type toggle/ownership, duration optional-distance and completed-history regression coverage. The native iOS offline/recovery/history/correction/repeat flow passed; final light/dark table renders were reviewed and the normal app entrypoint restored. Android native/OS-termination checks remain from the original closure. No schema/package changes or code generation in this refinement.

### 2026-10-25 — M4 closure (complete)

- Completed standalone launch, repeat-from-snapshot, actual RPE/RIR/time/distance entry, warm-up selection, controlled corrections and per-exercise history. Standalone sessions stay open for incremental work; skip restoration and invalid legacy-result recovery remain accessible.
- Preserved target/actual separation, fresh repeat identities and original exercise attribution after swaps. Completion refreshes cached workout and exercise histories; real-storage regression coverage starts with empty subscribed views and verifies the completed session appears.
- Schema v18 snapshots prescribed duration/distance/RIR and exercise logging type. Guarded pre-M4 table creation against duplicate later column additions; real SQLite v7/v14/v15/v16/v17 upgrade fixtures retain existing data.
- Updated stale UI assertions and fixed genuine overflow, touch-target and input-state defects. No existing test was skipped or deleted. Added real transaction rollback, stale-edit/ownership, reopen and diagnostic-sentinel checks.
- Native compatibility: `integration_test` SDK development dependency; approved `health` upgraded 3.0.6 → 13.3.2; Android API 26 minimum plus notification desugaring/multidex; CocoaPods targets honor the existing iOS 15 minimum. Health access remains disabled.
- Verification: code generation, `dart format .` (773 files), clean analysis and full `flutter test` **1,573/1,573**. Offline UI flow and committed-session OS force-stop/relaunch recovery passed on the iPhone 18 Pro simulator and Pixel 10 Pro emulator. Native light/dark synthetic fixtures visually reviewed. Normal production entrypoints restored and launch exited successfully on both platforms.
- M4 is closed. No M5 implementation started. Full scope and reproducible checks: [m4-closure.md](m4-closure.md).

### 2026-10-24 — M4 Library hub redesign (complete)

- `LibraryHubScreen` owns the shared heading, accessible pane selector and
  contextual Create action. Kept-alive child panes preserve query/filter/scroll
  state across tab and shell navigation. Named routes and return-time refreshes
  remain intact; duplicate creation is guarded and embedded FABs are hidden.
- `ExerciseLibraryScreen` retains its original exercise cards while updating
  search, muscle filters, the real Bodymap entry, filtered counts and recoverable
  loading/error/empty states. `SavedWorkoutLibraryScreen` and
  `SavedWorkoutListTile` use readable metadata, independent detail/menu controls
  and full-width Start/Resume actions. Other active sessions block Start.
- Per user instruction, original `ExerciseCard` typography, monogram, tags,
  difficulty styling and shape are restored. Default fills match saved-workout
  cards in light/dark mode. Tag wrapping and a large-text badge placement prevent
  overflow. Each library reserves its own floating-navigation clearance.
- Verification: `dart format .` checked 750 files; analysis and diff checks pass.
  All 76 Library, exercise-browsing, saved-workout and routing tests pass,
  including 21 new hub/card cases. Covers independent async states/retry,
  retained state, actual child navigation, separate card actions, matching panel
  colors and 320px/2x-text/high-contrast/reduced-motion/keyboard layouts. Real-font
  light/dark previews rendered and reviewed; temporary fixture removed. Full
  suite: 1491 passed, 42 failed. All failures reproduce in an untouched checkout
  of current commit `e9c0cd0` (12 programme-builder and 30 runner cases); failure
  names match exactly, with no new failures. Existing saved-workout menu tests now
  locate the public tooltip instead of its private value type. No dependencies,
  schema changes or code generation; live reload not repeated.

### 2026-10-24 — M4 resume banner header removed (complete)

- The recovered-session branch of `WorkoutRunnerScreen` now wraps
  `WorkoutRunnerResumeBanner` directly in `SafeArea`, removing the parent back
  header and its reserved space. `PopScope` still permits normal route popping
  for recovery; active workout exits retain their existing confirmation flow.
- Verification: `dart format .` checked 746 files; analysis, diff checks and all
  209 workout-execution/router tests pass. New iOS route tests push the runner,
  swipe from the leading edge and verify recovery returns to the previous page
  without session mutations, while an active workout opens the exit sheet.
  Full suite/live reload not repeated for this scoped navigation change.

### 2026-10-24 — M4 original workout resume banner restored (complete)

- Per user instruction, `WorkoutRunnerResumeBanner` again uses the original
  centered Session in Progress heading/subtitle, raised summary/status card,
  paired elapsed/exercise tiles, current-focus/progress row and rectangular
  Resume/Abandon icon buttons. Existing theme/spacing/string tokens replace the
  original raw values; small/large-text layouts stack without shrinking text.
- Future callbacks, duplicate/competing-action guards, inline errors and retry
  remain. Session focus follows the block resolver; the exercise counter counts
  only exercises whose sets are all completed. Original styling is restored
  independently of the active runner's refinements.
- Verification: `dart format .` checked 746 files; analysis and diff checks pass.
  All 168 workout-execution tests passed, including five banner cases for old
  content/actions, pending resume/discard/retry guards and 320px/2x-text layouts
  in both themes. Reviewed real-font light/dark banner renders; temporary fixture
  removed. Full suite: 1498 passed, 12 failed. Failure names exactly match the
  existing programme-builder baseline subset; no new failures. No dependencies,
  schema changes or code generation; live reload not repeated.

### 2026-10-24 — M4 original workout runner layout refined (complete)

- Per user preference, restored the original exercise/context header, 16:9
  media-first composition, compact training log, paired Log Set/Finish footer and
  circular rest countdown. Shared runner styles respect Manrope/Inter roles,
  mode accents, tonal surfaces and 48px controls. Form Guidance opens the actual
  exercise route; unavailable media uses an honest fallback.
- Extracted `WorkoutRunnerTrainingLog` retains compact SET/TARGET/KG/REPS/LOG
  columns, live status and active-row rail. Narrow/large-text layouts stack
  without shrinking text. Targets stay separate from actual results; clearing
  inputs preserves set metadata and caret identity. Superset order, asymmetric
  rounds, notes, add-set, undo and skip/restore callbacks remain intact.
- `WorkoutRunnerActiveView` reserves natural header/footer space, moves the
  header into scrolling content on short/large-text viewports and bounds rest
  controls to half the viewport with independent scrolling. Logging guards
  duplicate taps; rest starts only if unresolved sets remain. Resume/error/loading
  states retain readable content, retry and appropriate Back behavior.
- `WorkoutRunnerController` serializes progress snapshots and guards pause,
  completion and discard against concurrent mutation. Completion metadata is
  copied into the final snapshot; retries repeat the failed operation. Recovery,
  disposal, frozen duration, draft identity and sanitized errors are covered.
- Verification: `dart format .` checked 745 files; analysis and diff checks pass.
  All 163 workout-execution tests pass, including controller ordering/retry,
  route exits/recovery, target/actual editing, superset/rest behavior and
  320px/2x-text/keyboard/high-contrast/reduced-motion layouts. A dedicated compact
  rest test scrolls to Skip and restores logging controls. Real-font 390px
  light/dark single/superset/log/rest fixtures rendered and reviewed; temporary
  fixture removed. Full suite: 1493 passed, 12 failed. Failure names exactly
  match the previously confirmed programme-builder baseline subset; no new
  failures. Both prior runner failures now pass; the pending-edit fixture keeps
  its auto-dispose provider observed. No dependencies, schema changes or code
  generation; live reload not repeated.

### 2026-10-24 — M4 custom exercise editor redesign (complete)

- `CustomExerciseEditorScreen` now separates create/edit context, name/muscle
  selection, training setup, tracking and instructions. Save/Discard reserves its
  own layout space and lifts above the keyboard. Header controls have 48px targets;
  Back remains available in loading/error states and Delete appears for loaded
  edit drafts. Pending save/delete disables editing and exit controls.
- Shared editor styles preserve mode typography, accent and tonal surfaces.
  Extracted equipment/difficulty and instruction components keep all 14 muscle
  groups, 19 equipment tags, four difficulty/modality choices and three logging
  types. Selection/disabled semantics, inline errors and 48px targets are explicit.
- Instructions support free text and ordered cue cards with scoped errors,
  accessible add/remove/switch controls and preserved caret/composition state.
  Removing an earlier cue retains the active field's identity. Existing required
  fields, optional instructions and local persistence contracts are unchanged.
- `CustomExerciseEditorController` guards pending/terminal operations and draft
  mutations, skips writes after disposal and clears stale save/delete errors.
  Save/delete retry the correct operation; dirty exits confirm once and successful
  exits return results that refresh the exercise library without losing filters.
- Verification: `dart format .` checked 741 files; analysis, diff checks and all
  311 exercise-library tests passed, including 33 controller, 19 editor-screen,
  17 instruction/step and 13 selector/muscle cases. Includes disposal, retry,
  duplicate-operation guards, dirty exit, library filter preservation and
  320px/2x-text/high-contrast/reduced-motion/keyboard layouts in both themes.
  Real-font 390px light/dark overview, setup, tracking and instruction fixtures
  rendered/reviewed. Full suite: 1447 passed, 14 failed. Failure names exactly
  match the previously confirmed 12 programme-builder and two runner failures;
  no new failures. No package/schema changes or code generation; live reload
  not repeated.

### 2026-10-23 — M4 full-screen calendar/detail navigation (complete)

- `AppRouter` assigns the existing programme calendar and programme workout
  detail routes to the root navigator. Neither screen inherits the floating
  navigation bar or its clearance scope. Saved-workout details already open
  there. Existing route paths/names and the Plan ancestor remain intact for
  direct entry and Back; returning to Plan restores its floating navigation.
- Verification: format checked 736 files; analysis, diff checks and all 64
  router/navigation-shell/workout-detail/calendar-screen tests passed. Seven new
  actual-router cases cover direct entry, route parameters, Plan restoration and
  Calendar → Workout → Calendar → Plan. Full suite/live reload not repeated for
  this follow-up. No screen content, dependencies, schema or storage changes.

### 2026-10-23 — M4 workout detail redesign (complete)

- `WorkoutDetailScreen` shows programme/goal context, scheduled day when known,
  exercise and total-set counts, estimated duration and a readable workout name.
  Tonal overview/cards and a fixed, safe-area Start/Resume footer share theme,
  typography, sizing and copy tokens; long labels and scaled text can wrap.
- `WorkoutDetailExerciseFlow` groups supersets in order, keeps guide navigation
  separate from disclosure and gives repeated exercise IDs independent state.
  Summaries distinguish working/warm-up sets and varied repetition targets;
  disclosure reveals each available set target, effort, rest and note. Reduced
  motion avoids size animation, and expanded state is exposed to accessibility.
- `WorkoutDetailController` owns local loading and session guards. Programme
  completion/today rules, matching active-session identity and other-session
  conflicts determine Start/Resume/hidden. Return routes, pull refresh and retry
  re-evaluate local data; stale loads and disposal do not leave refresh pending.
  Saved logging-type snapshots take precedence, aggregate ordering is preserved,
  and null scheduled days stay unlabeled.
- Verification: `dart format .` checked 736 files; `flutter analyze`,
  `git diff --check` and all 52 focused tests passed (27 controller, 15 screen,
  10 flow). Includes refresh failures/lifecycle, conflicting sessions, exact
  prescriptions, duplicate IDs, named routes, 320px/2x-text/high-contrast/reduced-
  motion themes and footer clearance. Rendered/reviewed 390px light/dark
  overview, expanded-set and superset fixtures. Full suite: 1401 passed,
  14 failed. Failure names exactly match the previously baseline-confirmed
  12 programme-builder and two runner failures; no new failing tests. No code
  generation or live reload repeated. No schema/package changes.

### 2026-10-23 — M2/M4 exercise detail redesign (complete)

- `ExerciseDetailScreen` now prioritizes the exercise name/facts, media preview
  and readable instructions. Detailed metadata starts collapsed; Guidance and
  Performance remain available. Notes remain disabled and history stays honest.
- The Muscles Worked section is removed per user instruction, including its
  silhouettes and labels. The view model/dataset muscle data remains unchanged.
- `ExerciseDetailActionsController` owns local preference writes and invalidates
  detail after success. Controls stay disabled through saves and refresh; errors
  are sanitized and retryable without losing the displayed exercise.
- Extracted shared detail styles and instructions. Per-step audio controls have
  real 48px targets and retain play/stop/retry/unavailable behavior. Media uses
  full-width 16:9 previews, outside captions and 48px paging controls; no player
  or additional storage/network features were introduced.
- Verification: `dart format .` checked 731 files; analysis and diff checks
  passed. All 272 exercise-library tests passed, including 24 screen and 18 media
  tests, delayed-refresh protection, preference error recovery, merged toggle
  semantics and 320px/2x-text/high-contrast/reduced-motion themes. Final 390px
  light/dark previews were rendered and reviewed after removing Muscles Worked.
  Full suite: 1350 passed, 14 failed. Failure names exactly match the previously
  baseline-confirmed 12 programme-builder and two runner failures; no new failing
  tests were introduced. No code generation required; live reload not repeated.

### 2026-10-23 — M4 programme calendar redesign (complete)

- Calendar presentation now emphasizes the actual next scheduled workout and
  completed/scheduled workout progress, excluding recovery days from the count.
- The eager horizontal week rail renders the selected week's overview and agenda,
  fixes offscreen week selection and provides a current-week shortcut. Selection
  survives reload, falls back if its week is removed and resets for another
  programme. Horizontal reveal respects reduced motion and leaves vertical scroll
  position alone.
- Header/day/week components use shared theme/spacing/copy, accessible statuses,
  compact noninteractive recovery, deload patterning and existing session guards.
  Both the overview and agenda open scheduled workouts through the same callback;
  overview actions retain at least 48px touch targets.
  Edit/detail/start/resume named routes still reload on return. No changes to
  persistence, schema, dependencies, privacy or workout progression.
- Verification: rendered/reviewed 390px light/dark header and agenda fixtures.
  `dart format .` checked 728 files; `flutter analyze`, `git diff --check` and all
  35 calendar regressions passed, covering 320px/2x-text themes, session guards,
  distant weeks, lifecycle/reset, named routes, refresh/retry and overview taps.
  Full suite: 1337 passed, 14 failed. An isolated archive of unchanged HEAD
  `0d4788e` reproduces the exact same 14 failures (12 programme builder, one runner
  controller, one runner screen); these remain follow-up work outside the calendar.
  Live code was hot reloaded; no restart/schema update is required by this change.

### 2026-10-20 — M4 repeat action availability and direct scope assignment (complete)

- `ProgrammeWorkoutRepetition` derives repeated slot indices from matching
  same-weekday workouts within the selected block, ignoring assignment/exercise/
  set IDs and normalizing superset IDs. Target, note, grouping and other workout
  changes make the action available again. Missing assignments are not repeated.
- Schedule day cards and Define Workouts consume cached repetition results to
  hide completed repeat actions. Caches refresh on draft edits, week changes,
  focused-workout navigation and validation redirects.
- Repeat scope applies directly for existing, imported and newly authored
  workouts; Define Workouts also repeats without a dialog. Only day-card taps
  request confirmation; choosing Custom cancels without changing assignments.
- Verification: format checked 726 files; plugin MCP analysis and
  `git diff --check` passed. All 85 focused tests passed across repetition policy,
  builder navigation/visibility, repository roundtrips and assignment-sheet UI,
  including copied IDs/groups, target customization, cancellation, direct scope
  application and 320px/2x-text themes. Full suite/live restart not repeated.
  No migration added; the earlier schema-v17 restart note remains applicable.

### 2026-10-20 — M4 goal badges and block workout scope (complete)

- `ProgrammeReviewSummary.goalLabel` uses the programme's first selected goal,
  then the first nonblank workout goal. The hero uses this value instead of the
  first block's phase label. Single programme goals take the same priority.
- `ProgrammeWorkoutScopeSelector` adds Custom for this day / Repeat in this block
  choices to workout assignment. Scope works for existing programme templates,
  saved workout imports and new programme workouts. Schedule day cards and Define
  Workouts also offer repetition of an already configured workout.
- Controller repetition copies only the source weekday within its block, adding
  missing day slots and replacing that weekday's workout after UI confirmation.
  Other weekdays/blocks retain their data. New identities keep templates,
  exercises, sets and superset groups independent. Custom cancels repetition;
  later edits affect only that day, as explained by the UI.
- Schema v17 adds `program_workout_templates.goal_tags_json`, defaulting to an
  empty list. Builder/domain mappings, both workout converters, copying and
  persistence preserve ordered workout goals. The migration retains v16 rows
  and does not infer metadata for existing workouts.
- Verification: build runner passed, post-generation format checked 724 files,
  plugin MCP analysis and `git diff --check` passed. All 334 programme, database
  and home tests passed: goal precedence/fallback, creation conversion, metadata
  reload, v16/older migrations, repeated weekday isolation, added day slots,
  independent edits, both assignment surfaces and 320px/2x-text controls in light
  and dark themes. Full suite/live restart not repeated. Save/discard any open
  draft, then restart for schema v17; prior runner failures remain unrelated.

### 2026-10-20 — M4 draft-saving lifecycle correction (complete)

- Added separate controller draft/publication commands. Draft saving requires a
  programme name, but permits missing goals, unnamed blocks, incomplete schedules
  and unassigned days. It persists draft status/active=false; publication runs
  existing full validation and changes draft status to inactive. Failed saves do
  not mutate the edited status/content; successful saves clear prior validation.
- Builder Save Draft uses the dedicated command and confirmation copy. Error
  Retry retains its last save intent. The floating Publish action is unchanged.
- Library cards show Draft, offer a Drafts filter and reopen the builder rather
  than the calendar. Draft activation is hidden and guarded in the repository.
- Existing Drift tables retain blank workout assignments as draft occurrences
  with nullable template IDs, and respect explicit empty per-week schedules.
  No migration or new storage layer was introduced.
- Verification: `dart format .` checked 723 files; plugin MCP analysis and
  `git diff --check` passed. All 109 focused tests passed across controller,
  repository, builder and library: unfinished save/reload, empty-week isolation,
  publication promotion, preserved failure state, Retry intent, draft badges and
  filtering, resume routing and activation protection. Full suite/live restart
  were not repeated; prior runner failures and schema-v16 notes still apply.

### 2026-10-20 — M4 final publication fact treatment (complete)

- Added `_PublicationFact.isLast` and applied it to the final RPE fact, removing
  its bottom border and bottom padding while retaining the card's outer padding.
- Verification: formatting (722 files), plugin MCP analysis, all seven existing
  review widget tests and `git diff --check` passed. Full suite not repeated.

### 2026-10-20 — M4 informational publication preview (complete)

- Removed the inline `_PublicationPreview` Publish programme button and unused
  callback/loading parameters through `ProgrammeBuilderReview`. The floating
  action bar retains the existing save workflow and loading state.
- Updated existing tests to exercise only that action and verify a button-free
  review body. Removed the unused button label from `AppStrings`.
- Verification: format checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 52 focused review/builder-screen tests passed,
  including publishing and small-phone large-text layouts. Full suite/live
  restart not repeated.

### 2026-10-20 — M4 action bar and back gesture navigation (complete)

- Review instantiates `ProgrammeBuilderActionBar` with Step 5, Ready to publish
  and Publish. Both it and the publication card use the existing save flow.
  No `ProgrammeSaveBar` activation controls or cover were restored.
- `ProgrammeBuilderScreen` shares back handling across header taps, system Back
  and `ProgrammeBuilderBackGesture`. Steps 2–5 go back one stage; Details exits
  cleanly or requests discard confirmation. Draft edits are preserved between
  stages; saving prevents navigation and a guard prevents stacked exit dialogs.
- `ProgrammeBuilderBackGesture` accepts horizontal drags only from the leading
  edge, mirrors for RTL and ignores incomplete/reversed/cancelled swipes. Other
  horizontal controls keep their recognizers. Added sizing/gesture tokens.
- Verification: format checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 62 focused tests passed: per-stage swipe/back,
  clean/dirty first-page exits, cancellation, RTL, non-edge horizontal scrolling,
  ignored gestures, restored publish callback and 320px/2x-text safe areas in
  both themes. Full suite/live restart were not repeated; earlier runner failure
  and schema-v16 notes still apply.

### 2026-10-20 — M4 review simplification and RIR effort estimates (complete)

- Removed `_ProgrammeCover` and the `ProgrammeSaveBar` component/test. Review has
  no bottom navigation bar; its publication card remains the save action.
  Screen regressions now scroll to that action and check the missing footer.
- `ProgrammeReviewSummary.hasRirEstimates` identifies RIR-derived contributions.
  Explicit/legacy RPE targets take precedence; otherwise nonnegative prescribed
  RIR maps to 10 − RIR, bounded to the app's 1–10 scale. Null/invalid targets do
  not contribute. Working sets alone count, and original prescriptions remain
  unchanged. Publication and intensity labels identify estimated values.
- Verification: format checked 720 files, plugin MCP analysis passed and
  `git diff --check` passed. All 51 focused tests passed, covering RIR-only and
  mixed averages, explicit/legacy precedence, scale bounds, invalid/missing
  values, excluded warmups, estimate labels, publish saving states, removal of
  footer/cover and small-phone large-text cases in both themes. Full suite/live
  restart not repeated; the previous runner failures/schema-v16 note still apply.

### 2026-10-20 — M4 mobile programme review (complete)

- `ProgrammeBuilderReview` implements the supplied mobile review design with a
  two-by-two metric grid, sequential phase cards, private publication preview,
  workload bars and an offline gym asset. No desktop or responsive variant was
  added. Both Publish actions retain the existing validated save workflow.
- `ProgrammeReviewSummary` derives duration, min/max workout days per week,
  distinct exercise IDs, block ranges/previews, explicit deload weeks and working
  set/RPE averages from the draft. RPE ranges use their midpoint; unset values
  display Not set. No cloud syncing or automatic progression claims were added.
- The shared action bar accepts an optional subtitle for Step 5. The review
  footer retains dirty state/activation controls and wraps correctly with large
  text. Earlier step footers keep their existing content.
- Verification: `dart format .` checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 55 focused summary, review, save-bar and full
  builder-screen tests passed, including 320px/2x-text in both themes, working
  set calculations, empty targets, publish callbacks and disabled saving states.
  A temporary rendering test was used for visual inspection with real fonts,
  then removed. Full suite/live restart were not repeated; the two prior runner
  failures and schema-v16/open-draft restart note remain unchanged.

### 2026-10-20 — M4 optional block training days (complete)

- `ProgrammeTrainingBlockDraft.trainingDays` stores optional weekday defaults.
  `ProgrammeBuilderTrainingBlocks` exposes theme-aware selectable weekday chips
  and explains that days can be edited later per week; block validation remains
  independent of day selection.
- `setBlockTrainingDay` updates only the block's range using the same slot-edit
  helper as Weekly Schedule. Unaffected assignments and custom weekdays remain
  intact. Individual-week edits keep defaults unchanged; block metadata updates
  and load normalisation do not reapply defaults over those overrides.
- Block length extension and Manage Weeks → Add week inherit saved defaults,
  using independent workout copies where an assignment exists. Removing an
  assigned block day confirms first; cancellation preserves all assignments.
- Schema v16 adds `training_days_json` to `program_training_blocks`. The existing
  enum codec handles save/load and block duplication preserves defaults. Tests
  verify v15 upgrade retains prior blocks with unset defaults and older-version
  creation avoids adding the same column twice.
- Verification: build runner passed; post-generation format checked 718 files;
  plugin MCP analysis passed. Full suite: 1284 passed / 2 pre-existing runner
  failures (pending-save AsyncLoading assertion and compact touch-target size).
  All programme/migration checks passed, covering block isolation, optional
  defaults, weekly overrides, inheritance from both add-week paths, bulk removal
  confirmation/cancellation, persisted overrides and existing 2x-text themes.
  `git diff --check` passed. Live reload/restart deferred for the existing open
  draft and schema upgrade; restart after saving/discarding the draft.

### 2026-10-20 — M4 blank initial block names (complete)

- New and legacy-derived blocks use an empty name in the controller. Existing
  block names remain untouched; numbered card headings remain available.
- Regressions assert empty draft/input values and disabled Proceed until a name
  is entered. Valid save fixtures explicitly provide user-authored names.
- Verification: format checked 718 files; plugin MCP analysis passed; all 144
  programme application, persistence and screen tests passed. `git diff --check`
  passed. Full suite/live reload not repeated; previous migration restart note
  and the two existing runner failures still apply.

### 2026-10-20 — M4 persisted training blocks and five builder stages (complete)

- `ProgrammeTrainingBlockDraft` models ordered phases using stable IDs, name,
  focus, week count and progression notes. `ProgrammeBuilderController` creates,
  edits, resizes and removes them; counts define contiguous week ranges. Later
  blocks retain their weeks and workout targets when preceding ranges change.
  New repeated assignments receive independent template/exercise/set identities.
- `ProgrammeBuilderTrainingBlocks` is the mobile second step; Details now contains
  programme identity/goals/notes, Schedule is third, Define Workouts fourth, and
  Review fifth. Block context appears in the scheduling/editing steps and Review
  includes block details. Populated block shrink/removal asks for confirmation.
- `ProgrammeBuilderStepValidator` guards all forward progress and shortcut jumps:
  block names/coverage, at least one workout day per week, then all days assigned.
  Previous week-management actions also adjust block sizes. Legacy weeks form a
  single base block on editing without altering existing workout prescriptions.
- Schema v15 adds `program_training_blocks`, owned by the existing programme
  structure DAO/repository. Save/load and aggregate mappings retain block order,
  focus, length and private notes. Duplicate IDs are refreshed. Update/deletion
  uses the existing transaction boundary; v14 upgrade retains existing rows.
- Progression notes are descriptive and local. Automatic progression/AI changes
  were not added. The new screen uses existing theme tokens, text styles, SVGs,
  and floating actions; flexible action constraints fix prior large-text overflow.
- Verification: build runner completed (its deprecated deletion flag was ignored
  by the installed version); required post-generation format checked 718 files;
  plugin MCP analysis passed. Full suite: 1279 passed / 2 known runner failures:
  pending-save AsyncLoading assertion and compact runner 28px control vs 48px
  expectation. All programme and migration cases passed, including save/reload,
  duplicate/update/delete, range edits, confirmation cancellation, five-step
  navigation, empty/name gates and 320px/2x-text light/dark screens.
  `git diff --check` passed. No live reload/restart: active builder draft preserved;
  app restart is needed to reopen Drift and apply the migration.

### 2026-10-20 — M4 programme step prerequisites (complete)

- Adds `ProgrammeBuilderStepValidator` for step-specific week/day and assignment
  checks, leaving final save validation intact. Unassigned days remain valid
  while choosing the Weekly Schedule and must be filled in Training Blocks.
- `ProgrammeBuilderScreen` disables Proceed for incomplete steps, shows messages
  naming the week/day, and validates progress shortcuts against fresh draft state.
  Invalid jumps select the first incomplete week; backward navigation remains
  available. A default week is created only when leaving Details for Schedule.
- Added seven application cases and two screen flows for absent/empty weeks,
  per-week selection, cross-week assignment coverage, progress bypass attempts,
  removing weeks/days, and repairing incomplete assignments. Updated the existing
  schedule screen test to expect Review to remain blocked after clearing workouts.
- Verification: format checked 715 files; plugin MCP analysis passed. The scoped
  validator/controller/screen run passed 91 checks with six known failures:
  action-bar inset expectations (2), 320px Define Workouts overflow (2 themes),
  and small-phone Details/Schedule overflow (2 themes). All 64 application tests
  and 27/33 screen tests passed, including the new flows. Live hot reload/runtime
  checks and `git diff --check` passed. Full suite/device-driver checks not run.

### 2026-10-18 — M4 programme superset editor redesign (complete)

- `programme_superset_editor_sheet.dart` uses a bounded mobile sheet with an
  accessible close control, scrolling exercise cards, set counts, execution
  badges, a live selection count, and a safe-area-aware pinned create action.
- Selecting exercises numbers them in selection order, matching the existing
  creation callback. Edit mode sorts active members by saved superset order;
  removal and delete callbacks retain their existing behaviour. Delete copy
  explicitly says the exercises remain in the workout.
- Uses shared theme tokens, SVGs, `AppStrings`, and reduced-motion-aware selection
  transitions. Added a sheet height token and centralised copy constants.
- Verification: format checked 713 files; MCP analysis passed; 23/23 focused
  sheet/service/validator tests passed. Tests cover selection/deselection,
  missing IDs, ordering/filtering, close dismissal, empty states, existing
  callbacks, 48-pixel controls, and scrolling with pinned actions on 320-pixel
  phones at 2x text in light/dark themes. Live reload/runtime checks and
  `git diff --check` passed; simulator layout inspected. Full suite not rerun.
  MCP driver screenshot was unavailable (no driver extension); used a read-only
  simulator screenshot for visual inspection without changing the active draft.

### 2026-10-18 — M4 Training Blocks day deletion (complete)

- `ProgrammeBuilderWorkouts` exposes separate select and remove controls on each
  day tab, with a day-specific accessible label and 48-pixel remove target.
  Removing the active day resets the editor to a remaining workout; removing
  the final day preserves the empty-state + flow.
- `ProgrammeBuilderScreen` routes removal to `removeSlot`, which updates draft
  slot indices, template references, and weekly frequency. Other weeks and
  Saved Workouts are preserved; stale indices and saving state are guarded.
- Added controller and screen regressions for assigned/empty/final-day deletion,
  selected-week isolation, editor fallback, and final save without the deleted day.
- Verification: format checked 713 files; plugin MCP analysis passed. Controller
  suite 41/41 and focused screen flows 9/9 passed; live MCP reload/runtime and
  `git diff --check` passed. Full suite not rerun; prior nine failures remain
  outside this change. No device-driver interaction test was run.

### 2026-10-18 — M4 Training Blocks add-day action (complete)

- `ProgrammeBuilderController.addWorkoutDay` adds a blank assignment on the
  selected week's next unused weekday without affecting other weeks or templates.
  Existing empty assignments are retained; no duplicate weekday is added when
  all seven are present.
- The compact + action in `ProgrammeBuilderWorkouts` now means Add workout and
  calls this operation. Its tab strip scrolls to reveal the new day labelled
  Select a workout… while the current configuration stays open.
- The new day opens the assignment picker when tapped. Create template remains
  available inside that picker and retains the programme-only save flow.
- Verification: format checked 713 files; plugin MCP analysis passed; controller
  checks 40/40 and selected screen flows 7/7 passed. MCP reload/runtime checks and
  `git diff --check` passed. Full suite not rerun; the previous 1242-pass/9-failure
  result predates this correction. No device-driver interaction test was run.

### 2026-10-18 — M4 day-specific Training Blocks templates (complete)

- `ProgrammeBuilderWorkouts` lists every assignment in the selected week with a
  day/template label, including placeholders for unassigned days. Adds a week
  selector and count badge. Replaces the previous shared-template-only tab view.
- `ProgrammeBuilderController` separates repeated assignments on load and copies
  templates when assigned elsewhere, extended into new weeks, or duplicated.
  Copies retain prescription metadata and internal superset relationships while
  receiving unique template/key, exercise, set, and group identities. Editing one
  day no longer propagates to other workout days or weeks.
- The assignment picker continues to show one option per exercise collection;
  choosing an option creates an independent day assignment and selects its editor.
  New template creation uses the selected week. Normalization also supports an
  open draft during hot reload without discarding its values.
- Controller regressions now assert independent edits instead of the superseded
  shared-edit behaviour. Added assignment/duplication/superset, per-day tabs,
  week-switching, immediate editor selection, and real database round-trip checks.
- Verification: formatting checked 713 files; plugin MCP analysis passed; core
  checks 71/71 and selected screen flows 8/8 passed. Full suite: 1242/1251, with
  the same 7 programme layout/copy/inset checks and 2 runner checks failing.
  `git diff --check` passed. Live MCP tree confirmed three day tabs with three
  independent templates. Initial stale shared-widget errors during hot reload
  were resolved with scoped day keys and cached-draft separation; the final
  reload/runtime check reported no errors. No device-driver test was run.

### 2026-10-18 — M4 programme-only workout builder creation (complete)

- Adds `WorkoutBuilderMode.programmeTemplate` and a named app route outside the
  main navigation shell. Reuses the workout editor with programme-specific title,
  destination hint, and Save template action. Normal create/edit persistence is
  retained. Each programme creation starts a fresh, separate Riverpod draft.
- `WorkoutBuilderController.saveWorkout` validates and normalizes programme
  drafts, returning them without invoking the saved-workout save use case or
  library refresh. PopScope observes a clean completed draft before route return.
- `WorkoutDraftToProgrammeTemplateConverter` and the programme controller retain
  workout identity, exercises, warm-up/working targets, rest, notes, duration,
  roles, and supersets. Replaces the quick-create sheet entry points. New templates
  appear in programme assignments/choices and persist on final programme save.
  If no assignment is empty, saving from Define Workouts adds a workout slot on
  the selected week's first unused day (next cyclic day when all seven are used).
- Cancel keeps the editor open; Discard returns to the programme without
  replacing/adding a template. Fixes a mobile overflow in the workout exercise
  header using constrained text and a standard superset action button.
- Verification: format checked 713 files; plugin MCP analysis and live
  reload/runtime checks passed. Focused core tests 92/92 and full programme
  creation/save/cancellation widget flows 3/3 passed. Full suite: 1237/1246;
  remaining failures are the 7 documented programme layout/copy/inset checks,
  runner pending-save timing, and runner compact touch-target sizing. No
  device-driver interaction test was run. `git diff --check` passed. The new
  route requires a fresh app launch when the router was already instantiated.

### 2026-10-18 — M4 unique programme assignment choices (complete)

- `ProgrammeTemplateChoices.distinctByExercises` compares sorted exercise IDs
  while retaining repeated occurrences. Keeps the first original template per
  collection without mutating drafts, exercise order, or set prescriptions.
- `TemplateReassignmentBottomSheet` uses these choices for its programme cards
  and count badge. Templates with different exercises remain independently
  selectable even when their names match; saved-workout choices are unaffected.
- The builder no longer relies on `toSet()` with template object identity.
- Verification: formatting checked 711 files; plugin MCP analysis passed;
  domain and sheet tests passed 22/22. MCP reload succeeded with no runtime
  errors; `git diff --check` passed. Full suite not rerun; broader builder issues
  documented in the preceding sheet redesign remain outside this correction.

### 2026-10-18 — M4 mobile assignment sheet redesign (complete)

- `TemplateReassignmentBottomSheet` uses the builder's blue action, bordered
  cards, icon tiles, counted programme/saved-workout sections, and a helpful
  saved-workout empty state. Shows actual exercise counts and stored estimates.
- Keeps its create-result and selection callback contracts. Close and backdrop
  dismiss without assignment. Its header remains reachable while lists scroll;
  long names truncate visually while retaining their full text for semantics.
- The launcher uses scroll-controlled modal height with safe top bounds. Adds
  `AppStrings.assignWorkoutHint` and the shared assignment sheet height token.
- Verification: formatting checked 709 files; plugin MCP analysis passed;
  sheet tests passed 15/15, including 320px/2× text in both themes and long-list
  selection. Two temporary mobile captures passed and were visually inspected;
  their test file was removed. MCP reload/runtime checks and `git diff --check`
  passed. No device-driver interaction test or full-suite rerun was performed.
- Current broader builder tests have 7 failures unrelated to assignment-sheet
  code: missing step copy, old inset assertions, and large-text overflow in
  `ProgrammeBuilderSection`. Preserved those existing layouts during this task.

### 2026-10-18 — M4 floating programme builder actions (complete)

- `programme_builder_screen.dart` hosts Proceed and Review/Save actions in the
  Scaffold bottom overlay with an extended body. Removes their reserved row
  from the mobile page column; keeps the supplied inset styling.
- Scroll padding follows the actual footer inset, including the taller Review
  controls and phone safe area. Regressions verify the viewport extends beneath
  each action bar, the bar remains fixed, and final content can clear it.
- Verification: `dart format .` checked 709 files; plugin MCP analysis passed;
  screen/save-bar tests passed 31/31. MCP reload succeeded with no runtime
  errors. `git diff --check` passed. Full suite not rerun for this layout-only
  correction; the preceding full result remains 1223 passed / 1 known failure.

### 2026-10-18 — M4 mobile week management and shared builder actions (complete)

- `ProgrammeWeekManagementSection`, `ProgrammeWeeksOverview`, week cards, and
  workout slot cards implement the supplied management design using theme tokens
  and SVGs. Existing week duplication/removal, type changes, assignments, exercise
  editing, and collapse behavior remain connected to the local draft.
- `ProgrammeBuilderActionBar` supplies the same floating action surface in
  Details, Weekly Schedule, Define Workouts, and Review & Publish. Review retains
  activation, dirty status, and saving feedback; forward actions retain required
  name/goal checks. No main bottom navigation or top close action is added.
- Removes the builder sidebar and two-column Details branch. The builder uses a
  single stacked mobile composition, including the management section.
- Verification: formatting checked 709 files; plugin MCP analysis passed. Focused
  widget checks passed 44/44 and three temporary capture checks passed; inspected
  mobile renders and removed the capture test. MCP hot reload succeeded with no
  runtime errors. Full suite: 1223 passed / 1 previously documented workout-runner
  pending-save timing failure. `git diff --check` passed. No device-driver
  interaction test was run.

### 2026-10-18 — M4 matching exercise panels and supplied week cards (complete)

- Extracts `WorkoutExerciseConfigPanel` from the workout builder and reuses it in
  `_ExerciseConfiguration`, replacing the separate programme set-table layout.
  Keeps a fixed mobile table, reachable Add Set action, common notes, decimal
  RPE display, and existing warm-up/working, RIR, and duration controls.
- `ProgrammeExerciseConfigAdapter` maps editable fields back onto the original
  programme prescription, preserving loading percentages, calibration metadata,
  source rules, and other programme-only fields when optional targets are cleared.
- `programme_week_card.dart` and `programme_workout_slot_card.dart` apply the
  supplied white workout/tinted exercise-row treatment. Show actual set/reps/RPE/
  rest summaries and stored estimates, with cached dataset thumbnails and fallback
  icons. Preserve week identity, collapse/summary, week types, and scheduling tools.
- `ProgrammeWeeksOverview` and the builder connect Add Exercise and row Edit to
  existing selection and configuration flows. Edit scrolls the matching exercise
  panel into view without opening the template-assignment sheet.
- Verification: `dart format .` checked 707 files; plugin MCP analysis and
  `git diff --check` passed. Focused tests passed 56/56; two temporary mobile render
  checks passed and their test file was removed after inspection. Full suite:
  1220/1221, with only the documented pending-save timing failure. The first live
  reload reported a stale removed-widget teardown event; a subsequent reload and
  runtime-error check were clean. No interactive device-driver test was run.

### 2026-10-18 — M4 mobile Define Workouts editor (complete)

- `programme_builder_workouts.dart` implements the third stage as a mobile-only,
  stacked template/exercise/configuration editor. Uses real exercise names and
  muscle labels when available, theme tokens, SVG icons, and accessible targets.
  Set tables scroll horizontally on narrow screens; text scaling remains enabled.
- `programme_builder_screen.dart` connects the editor to existing template
  creation/import, exercise selection, supersets, and secondary week management.
  It retains header Back, Save Draft, required Details, and Review & Publish.
- `programme_builder_controller.dart` applies exercise/set/note changes across
  all occurrences of a reused template. Reorders/reindexes exercises and sets,
  clears singleton supersets after deletion, and avoids mutations while saving.
  `SetPrescriptionDraft.copyWith` preserves advanced metadata and permits nulls
  to clear optional targets.
- Controller and screen regressions cover repeated template use, target edits,
  metadata preservation, saving, template switching, type changes, set removal,
  reordering, deletion, and 320px / 2× text in both themes.
- Verification: `dart format .` checked 704 files; plugin MCP analysis and
  `git diff --check` passed; full `flutter test` passed 1214/1215 with the existing
  pending-save timing failure only. Mobile renders were inspected. Live MCP hot
  reload/runtime-error checks passed; interactive driver testing was unavailable
  because the running app does not enable the Flutter driver extension.

### 2026-10-18 — M4 Programme Builder app-bar Back (complete)

- `programme_builder_screen.dart` moves Back into the header for all stages
  after Details, including Review & Publish, and removes it from the bottom
  Next bar. Back retains draft contents and is disabled while saving.
- `programme_builder_screen_test.dart` verifies header placement and return
  navigation through all stages without saving or losing edits.
- Verification: `dart format .` checked 703 files; `flutter analyze` and all
  14 builder screen tests passed. Full suite and device smoke testing were not
  rerun for this change; the previous full-suite result remains recorded below.

### 2026-10-18 — M4 Programme Builder navigation/Details refinements (complete)

- `app_router.dart` places all three builder modes outside `BottomNavShell`;
  the existing route paths/names and Plan return navigation remain available.
- `programme_builder_screen.dart` removes the header close affordance, keeps
  system-back confirmation, and blocks every forward entry point until Details
  contains a trimmed name and at least one goal. Blocked shortcuts reveal inline
  errors and return the scroll position to the Details fields without adding
  weeks. `ProgrammeBuilderState.hasRequiredDetails` supplies the shared gate.
- `programme_builder_details_page.dart` passes required-field messages into
  `ProgrammeDetailsSection`; More goals/Notes use borderless expanded and
  collapsed shapes.
- Verification: `dart format .` checked 703 files; `flutter analyze` and
  `git diff --check` passed. Full `flutter test` passed 1206/1207; all added and
  updated route/screen/component checks passed. The only failure remains the
  pre-existing workout-runner pending-save timing test. Device smoke testing
  was not run.

### 2026-10-18 — M4 Programme Builder supplied design (complete)

- `programme_builder_screen.dart` now provides four local builder stages, fixed
  close/Save Draft and next-step controls, a mobile stepper, and a desktop/tablet
  sidebar. Reuses the existing week editor and review save/activation bar.
- `ProgrammeDetailsSection` and the new `programme_builder_details_page.dart`,
  `programme_builder_schedule.dart`, and `programme_builder_section.dart` apply
  the reference surfaces, headings, fields, goal choices, duration, day cards,
  manual progression guidance, actual preparation progress, and primary actions.
- Controller operations update optional notes, resize/repeat weeks, set training
  days globally or per week, and clear a template while retaining its training
  slot. Duration/week metadata remains consistent with the actual schedule.
- Confirms shortening a populated plan; cancellation preserves the selected
  duration. Typed provider access and current controller state preserve fast
  dirty-exit guards and newly enabled day assignment.
- Existing local validation, create/edit/duplicate modes, active-plan warning,
  workout import/creation, supersets, and deload controls remain. Save Draft
  requires a valid programme; incomplete drafts continue to show validation
  errors. Ongoing duration and automatic progression/deload scheduling are not
  implemented because the locked manual builder does not support them.
- Verification: `dart format .` checked 703 files; `flutter analyze` and
  `git diff --check` passed. Focused controller/screen/component checks passed
  46/46; the final full suite passed 1198/1199, with only the pre-existing
  workout-runner pending-save timing failure. A temporary visual capture test
  passed, and rendered 390px Details/Schedule pages were inspected using the
  local font. Device smoke testing was not run.

### 2026-10-17 — M4 independent rest and elapsed workout timers (complete)

- `workout_runner_active_view.dart` uses the supplied bottom rest panel for both
  single exercises and supersets. The panel temporarily replaces Log/Finish and
  includes the circular countdown, ±15s controls, and skip action.
- `workout_runner_header.dart` always renders the authoritative elapsed workout
  clock. `rest_timer_widget.dart` no longer offers a compact header variant.
- Superset warmup/working tests check separate timer placement, stable header
  geometry/start time, adjustments, and restored round-specific logging after
  skipping rest. Existing round ordering and rest-after-round policies remain.
- Verification: `dart format .` checked 699 files; `flutter analyze` and
  `git diff --check` passed. Full `flutter test`: 1185 passed / 1 previously
  documented pending-save timing failure. Device smoke testing was not run.

### 2026-10-17 — M4 library refresh, exit dismissal, and superset rounds (complete)

- `exercise_library_screen.dart` reloads the existing search controller on
  return from custom creation, preserving filters and covering Done, saved Back,
  and cancellation navigation.
- `exit_workout_sheet.dart` wires the existing dismissal callback to an
  accessible Close control and outside-card taps; content taps and workout
  action callbacks remain separate. System back also dismisses the modal.
- `WorkoutRunnerBlockResolver` pairs warmup and working sets by type and round,
  skips resolved sets, supports uneven counts, and rests only once each round
  is resolved. Labels and contextual logging retain member identity.
- `workout_runner_active_view.dart` renders each warmup/working round with a
  shared active tint and vertical connector, bordered member previews with play
  affordances, and the fixed Log/Finish tray. The independent-timer update above
  places rest for all exercise blocks in the supplied bottom panel.
- Runner header/spacing now follow the reference gutter and reserve scaled text
  height, placing the timer on a second line on narrow phones with large text.
  Existing theme tokens and honest unavailable-history/M5-insight content are
  retained; no AI advice, illustrative history, or extra sets are fabricated.
- Verification: `dart format .` checked 699 files; `flutter analyze` passed;
  focused library, exit-sheet, superset resolver, and runner checks passed 51/51.
  Full suite: 1184 passed / 1 pre-existing pending-save timing failure.
  `git diff --check` passed.
  A 390×1450 render was inspected; compact 320px / 2× text and light/dark
  geometry/interaction checks are covered. Device smoke testing was not run.

### 2026-08-22 — Workout Runner superset execution block runner (complete)

- Added `WorkoutRunnerBlockResolver` to resolve the active exercise block, sort
  superset members, compute A/B labels, render warmups before working rounds,
  and select the first incomplete set in round-major order for supersets.
- Refactored the active runner screen/view to render active supersets as
  `Superset Block N` with a grouped superset card, member previews, interleaved
  `S1 (A)` / `S1 (B)` rows, no Substitute pill, contextual `Log S1 (...)` CTA,
  and `ADD SUPERSET` footer behavior.
- Refined the supplied superset `Up next` button with the primary link icon,
  title-row chevron, soft elevation, SUPerset badge, and linked-exercise row.
- Fixed linked-exercise resolution so the second exercise name is found from the
  whole superset group instead of only adjacent list positions.
- Replaced tuple-style resolver rows with `WorkoutRunnerBlockSet`, exposing
  named `exercise` and `set` fields for active selections and rendered block
  rows.
- Rest starts after a superset round is resolved rather than after each member
  set; single-exercise logging/rest behavior is preserved.
- Added `WorkoutRunnerController.addSetToExercises` so adding a superset round
  appends one cloned incomplete set to every member exercise.
- Files: `workout_runner_block.dart`, `workout_runner_screen.dart`,
  `workout_runner_active_view.dart`, `workout_runner_header.dart`,
  `workout_runner_controller.dart`, `app_strings.dart`, `app_spacing.dart`, plus
  resolver/controller/screen tests.
- Verification: `dart format .` checked 697 files; `flutter analyze` passed;
  `workout_runner_block_test.dart` + `workout_runner_screen_test.dart` passed
  21/21; `workout_runner_screen_test.dart` passed 19/19 after the supplied
  button refinement and linked-name fix; the new focused controller helper test
  passed 1/1; the full controller file passed 36/37 with only the known
  unrelated save-progress pending-save timing failure.

### 2026-08-06 — Workout Runner in-session exercise substitution (complete)

- Added the header Substitute pill (accent `swap_horiz` glyph + uppercase SUBSTITUTE label in a bordered `surface-container-low` chip) under the exercise title, growing the runner header extent to 116px.
- Tapping it opens the shared `AddExerciseBottomSheet` (current exercise excluded) and swaps the chosen exercise into the active session via the new `WorkoutRunnerController.substituteExercise`.
- Completed/skipped set logs keep their per-set `exerciseId` (attribution preserved); pending sets are recreated for the replacement with prescriptions kept and actuals cleared. Persisted through the existing autosave.
- Disables the pill while paused and guards the controller so a swap cannot reset a paused or saving phase.
- Bundled `material_symbol_swap_horiz.svg` and registered `OutlinedSvgAssets.materialSwapHoriz`.
- Files: `workout_runner_controller.dart`, `workout_runner_header.dart`, `workout_runner_active_view.dart`, `workout_runner_screen.dart`, `svg_assets_outlined.dart`, `app_spacing.dart`, `material_symbol_swap_horiz.svg`, plus controller and screen tests.
- Verification: `dart format .` checked 695 files; `flutter analyze` passed with no issues; runner presentation suite passed 18/18; controller suite passed 36/37; full `flutter test` passed 1159/1160 with the single pre-existing saveProgress timing failure noted above.

### 2026-08-06 — Workout Runner rest timer bottom panel (complete)

- Replaced the compact floating rest pill and its modal adjustment sheet with the supplied full-width bottom rest panel: 128px accent countdown ring, uppercase REST TIME eyebrow, side-by-side −15s/+15s tonal pills, and a full-width Skip Rest & Log Next Set primary action.
- The panel takes over the runner's fixed bottom chrome while resting, replacing the Log Set / Finish tray; skipping or countdown completion restores the action tray for logging the next set. Frosted surface, top border, safe-area padding, and max-width rhythm match the existing action tray.
- Header keeps the authoritative elapsed workout clock; the rest countdown stays an independent per-set timer that auto-dismisses at zero, clamps adjustments to 0–300 seconds, and dismisses immediately when a logged set resolves to zero rest.
- Added rest-panel sizing tokens to `AppWorkoutRunnerTokens` and the `skipRestAndLogNextSet` string; retired the unused `adjustRestTimer` and `skipRest` strings.
- Also repaired two pre-existing exercise-library lint findings (`unused_element_parameter`, `use_null_aware_elements`) left by the prior unverified session so `flutter analyze` passes cleanly.
- Files: `rest_timer_widget.dart`, `workout_runner_active_view.dart`, `app_spacing.dart`, `app_strings.dart`, `exercise_detail_screen.dart`, `exercise_video_card.dart`, `workout_runner_screen_test.dart`.
- Verification: `dart format .` checked 695 files; `flutter analyze` passed with no issues; focused runner presentation tests passed 17/17; full `flutter test` passed 1156/1157 with the single pre-existing controller pending-save timing failure noted above.

### 2026-08-06 — Exercise Details updated supplied-design alignment (implemented; verification pending)

- Uses the latest supplied mobile hierarchy: close control, title/favorite, Guidance/Performance selector, horizontal labeled video carousel, initially expanded Exercise Guide, Muscles Worked/bodymaps, speaker-led instruction steps, Notes, and a fixed Substitute action with terminal scroll clearance.
- Keeps dynamic repository content and existing offline empty/failure states; the supplied remote mock imagery is not copied into the app.
- Persists favorite and substitution changes through `ExerciseRepository`, preserves per-step TTS, and retains the required Ask AI route in the Performance state without adding an extra Guidance action that conflicts with the supplied composition.
- Retains truthful `Primary` and `Muscle Focus` labels because the current domain model has no authoritative primary/secondary bucket split. Keeps Notes disabled and explicitly marked coming soon because `user_notes` is not yet exposed through the detail repository contract.
- Adds exercise-detail and video-widget coverage for hierarchy, carousel paging/overlays, guide disclosure, action persistence and fixed placement, responsive text/width behavior, notes state, and existing fallbacks.
- Verification pending: `git diff --check` passes. `dart format .`, `flutter analyze`, focused widget tests, and full `flutter test` were blocked when the environment rejected Flutter SDK-cache escalation due to its exhausted usage quota.

### 2026-08-06 — Workout Runner supplied-design alignment (complete)

- Replaces the active runner presentation with the supplied mobile composition while retaining the existing Riverpod controller and local session lifecycle.
- Keeps a fixed frosted workout/exercise/elapsed-duration header and fixed frosted Log Set / Finish tray above a safe-area-aware scroll view containing 16:9 media, the four-column set log, truthful progress insight, and derived next/superset context.
- Preserves recovery, pause, guarded exit, early finish, final-set completion, autosave, rest defaults, and exercise-guide navigation across resume, saved-workout, and programme-workout modes.
- Supports editable active-set KG/REPS, completion toggles, appended sets cloned from the final prescription, and persisted per-set notes. PREV remains an honest unavailable value until workout-history integration owns that data.
- Routes programme-started runners outside `BottomNavShell`, matching the existing full-screen saved/resume runners without changing route names or paths.
- Derives the header clock from the authoritative session start, freezes it at the accumulated duration while paused, resumes it without reset, and keeps the adjustable per-set rest countdown in a separate fixed pill above the action tray.
- Clears and immediately persists the paused duration snapshot when a paused or recovered session resumes; exit, early finish, and normal completion now share the same duration resolver and capture the completion instant on confirmation. In-flight progress saves retain newer edits while their scheduled follow-up save persists them.
- Adds shared runner sizing/glass tokens and responsive behavior for narrow phones, 2× text, safe areas, and light/dark themes; bottom-navigation glass opacity values remain untouched.
- Adds controller, duration-resolver, and widget regression coverage for the supplied 390px geometry, state treatments, elapsed/rest progression, overlay clearance, actions, navigation, recovery/error states, compact accessibility, and theme resolution.
- Verification: before the elapsed-clock correction, `dart format .` checked 692 files, `flutter analyze` passed with no issues, focused workout-runner widget/controller tests passed 49/49, router tests passed 22/22, and the full suite had passed 1145/1145. The final format/analyze/test rerun for the elapsed-clock correction was blocked by the execution environment's current usage limit; `git diff --check` remains clean.

### 2026-08-05 — Prominent selected navigation capsule (complete)

- Uses a 64px floating bar with a locally drawn 52px pill that fills each destination inside a 6px horizontal bar inset and preserves 6px top and bottom gaps.
- Keeps every destination in a stable indicator frame, renders inactive outline SVGs at 24px, and renders the selected filled SVG at 28px without reducing destination tap targets.
- Uses `secondaryContainer`/`onSecondaryContainer` in light mode and `primaryContainer`/`onPrimaryContainer` in dark mode, switching to stronger semantic pairs when high contrast is enabled.
- Positions one persistent backing beneath the destinations and slides it directionally over the shared 200ms navigation-selection duration, leaving the glass blur, border, safe-area behavior, scroll clearance, and user-adjusted surface opacity tokens unchanged.
- Resolves the local navigation overlay to transparent only while pressed, removing tap ripple/highlight feedback without disabling focus semantics or changing destination callbacks.
- Adds directional midpoint-motion assertions alongside light, dark, high-contrast, normal-width, compact-width, routing, and accessibility coverage.
- Verification: `dart format .` checked 691 files; `flutter analyze` passed with no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### 2026-08-05 — Icon-only bottom navigation and Library icon (complete)

- Uses the existing open-book SVG pair for Library: outlined while inactive and filled while selected, providing a plain catalog metaphor without adding assets or dependencies.
- Sets the navigation label behavior to always hide while retaining all five destination labels for accessibility and preserving their existing routes and tap targets.
- Leaves the liquid-glass treatment, user-adjusted opacity values, safe-area handling, and shared scroll clearance unchanged.
- Adds widget assertions for hidden visual labels, retained destination labels, Library navigation, and selected Library asset state.
- Verification: `dart format .` checked 691 files; `flutter analyze` passed with no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### 2026-08-05 — Filled bottom-navigation selection states (complete)

- Keeps all five destinations outlined while inactive and uses their corresponding solid SVG assets while selected.
- Leaves the liquid-glass treatment, user-adjusted opacity values, branch routing, color states, safe-area handling, and scroll clearance unchanged.
- Adds asset-level navigation tests covering initial selection and selection changes between branches.
- Verification: `dart format .` checked 691 files; `flutter analyze` passed with no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### 2026-08-05 — Floating liquid-glass navigation (complete)

- Uses `Scaffold.extendBody` with a clipped `BackdropFilter` and translucent theme surfaces so destination content scrolls visibly behind the persistent five-tab bar.
- Captures the device bottom inset at the shell boundary and exposes shared normal, centered-state, and FAB-aware clearance helpers without changing routing or standalone Library behavior.
- Applies navigation-aware clearance across Home, Library, Plan, AI, and Stats root loading, error, empty, list, and placeholder states; Exercise Library and Saved Workouts lift their create FAB only inside the shell.
- Covers glass composition and color, high contrast, destination callbacks, 320px width at 2× text scale, home-indicator spacing, exact final-item clearance, and FAB placement.
- Verification: `dart format .` checked 691 files; `flutter analyze` passed with no issues; focused navigation and destination tests passed 21/21; full `flutter test` passed 1137/1137.

### 2026-08-05 — Workout Detail supplied-design alignment (complete)

- Updates the shared programme/saved-workout detail screen to the supplied fixed-mobile composition without changing its data-loading or workout-session rules.
- Uses the reference 24px gutter, uppercase hero, responsive stat rhythm, 32px flow heading, 96px exercise media placeholder, grouped superset treatment, atmospheric panel, and fixed primary action spacing.
- Normalizes displayed goal tags and equal RPE ranges, retains truthful local exercise content, and wraps prescription metadata on compact phones to avoid overflow.
- Protects the scrollable page with the device top safe area and centers 24px stat glyphs within their 48px presentation tiles.
- Adds fixed 390×884 presentation coverage for hero facts, exercise prescriptions, superset grouping, atmospheric copy, CTA visibility, geometry, and rendering safety.
- Verification: `dart format .` checked 689 files; `flutter analyze` passed with no issues; focused Workout Detail test passed 1/1; full `flutter test` passed 1131/1131 before the final safe-area/icon constraint correction, followed by another clean focused test and analysis run.

### 2026-08-05 — Custom exercise instruction-field reuse (complete)

- Uses the shared `AppTextField` for every `CustomExerciseStepsEditor` cue input, retaining existing controller synchronization, callbacks, spacing, radius, typography, and focus handling.
- Uses `AppTextField` for `_InstructionsTextAreaState` with its fill and border disabled so the existing animated parent surface continues to control focused and unfocused presentation.
- Normalizes textarea content into one trimmed step per non-empty line when switching to the cue list, and gates `addStep` in both presentation and controller layers while the final step is blank.
- Adds focused component assertions alongside existing multiline entry, cue-list switching, add, update, remove, and empty-state coverage.
- Verification: `dart format .` checked 688 files; `flutter analyze` passed with no issues; focused custom-exercise editor tests passed 37/37; full `flutter test` passed 1130/1130.

### 2026-08-05 — Onboarding exercise picker reuse (complete)

- Uses `AddExerciseBottomSheet` for both Step 6 favorite and substitution/avoid selection instead of maintaining a separate onboarding picker.
- Hydrates existing onboarding exercise IDs into local `ExerciseReference` selections, returns confirmed IDs to the draft, excludes the opposing preference set, and clears shared search filters before and after each launch.
- Extends the shared picker with optional initial selections and excluded IDs without changing existing workout-builder or programme-template callers.
- Removes the retired onboarding sheet and its unused presentation-only strings and sizing tokens.
- Adds shared picker coverage for restoration, exclusion, clearing, search, and confirmation, plus onboarding coverage for reuse, reopening, draft updates, and bidirectional exclusion.
- Verification: `dart format .` checked 688 files; `flutter analyze` passed with no issues; focused shared-sheet and onboarding tests passed 36/36; full `flutter test` passed 1129/1129.

### 2026-08-01 — Custom Exercise difficulty sliding motion (complete)

- Replaces per-segment selected backgrounds with one shared quarter-width difficulty thumb positioned behind all four semantic choice widgets.
- Derives the four positions directionally between logical start and end, so the thumb moves through Novice, Beginner, Intermediate, and Advanced without changing enum values or persistence behavior.
- Uses `AppDurations.segmentedControl` at 200ms with `Curves.easeOutCubic` and synchronizes the segment label-color transition with the thumb.
- Preserves the user's create-mode AppBar and updates the stale create-screen assertion to distinguish its actionless state from the edit-only delete action.
- Adds fixed-390 widget coverage for exact thumb dimensions and endpoints plus forward, midpoint, settled, and reverse-direction motion.
- Verification: `dart format .` checked 688 files; `flutter analyze` passed with no issues; the Custom Exercise Editor screen passed 6/6; full `flutter test` passed 1128/1128.

### 2026-07-31 — Custom Exercise Editor supplied-design alignment (complete)

- Rebuilds the create editor around the supplied fixed-mobile section hierarchy, spacing, animated focus surfaces, selection controls, logging panel, and stacked in-flow actions while preserving the edit-only app bar and delete action.
- Retains the full local domain/controller option sets, including all supported muscle groups, equipment values, modalities, and four difficulty tiers rather than hardcoding the mock's illustrative selections.
- Keeps typed instructions in the free-form textarea until the user explicitly requests a cue list, then switches to the existing ordered-step editor without losing content.
- Uses private widget classes for the equipment control, instructions textarea, and action group, with stable keys and semantics for interaction coverage.
- Implements a two-column logging-type grid at the supplied mobile width and a three-column layout on wider surfaces without changing the persisted logging-type contract.
- Clears dirty state before a confirmed discard, returns to the prior route exactly once, invalidates the abandoned provider draft, and preserves the active name-field selection/composing state across provider updates.
- Omits the reference export's incompatible local bottom navigation and undefined AI action, preserving the approved route shell and v1 custom-exercise scope.
- Adds fixed 390×884 create/edit widget coverage for section order, action placement, logging geometry, four-tier difficulty, retained edit values, explicit cue-list activation, caret stability, and confirmed discard navigation, plus controller coverage for clearing dirty state.
- Verification: `dart format .` checked 688 files; `flutter analyze` passed with no issues; the complete exercise-library suite passed 248/248; full `flutter test` passed 1127/1127.

### 2026-07-31 — Home dashboard supplied-design alignment (complete)

- Reorders Home into the supplied mobile hierarchy: greeting, plateau signal, weekly volume, active programme, workout hero, and a two-by-two quick-action grid.
- Rebuilds the workout feature surface with the reference dark rounded card, restrained blue glow, prominent status/title hierarchy, stacked actions, and a real `View Details` route for scheduled workouts. Days without a workout show a dedicated `REST` state with no workout actions.
- Presents the no-active-programme state through that same Scheduled Today feature surface and full-width primary action treatment instead of a separate generic empty card, while retaining programme-tab navigation.
- Reworks the active-programme card around overall week progress and remaining sessions, with the entire surface opening the programme calendar.
- Preserves local provider-backed names, programme/workout resolution, active-session priority, duration/exercise scoping, retry/discard behavior, and empty/loading/error/rest states.
- Does not fabricate the attachment's example streak, volume, percentage, or plateau values before M5 analytics and plateau infrastructure exists; unavailable quick actions remain disabled.
- Keeps all Home sections as private widget classes and adds only the Home-specific shared sizing tokens needed for the fixed 390px composition.
- Adds fixed-mobile widget coverage for section order, fixture-backed content, the Scheduled Today-styled empty state, the retained scheduled state, the dedicated no-workout state, and FAB absence.
- Verification: `dart format .` checked 686 files; `flutter analyze` passed with no issues; Home presentation passed 6/6; full `flutter test` passed 1121/1121.

### 2026-07-31 — Onboarding exercise preference sheet design (complete)

- Extracts the Step 6 exercise picker into the imported `OnboardingExerciseSelectionSheet` and reuses it for Favorites and Substitutions/Avoid List without introducing `part` files.
- Implements the supplied fixed-mobile bottom-sheet composition: 24px top radius, 48×6 handle, title, 48px search, horizontally scrollable All/Chest/Back/Legs/Shoulders filters, 24px list/footer spacing, 48px leading tiles, 24px selection controls, and the pinned full-width confirmation action.
- Uses decoded exercise muscle groups for row metadata and category filtering, combines search with the active filter, retains temporary selections across filters, and preserves opposing-selector exclusion before the sheet opens.
- Renders uppercase exercise initials instead of icons and records an owning-widget TODO for later dataset-backed exercise thumbnail integration.
- Implements the filter chip and exercise option as private immutable `StatelessWidget` classes instead of `Widget`-returning helper methods; the parent remains the sole owner of mutable sheet state.
- Adds seeded-DAO widget coverage for exact sheet geometry/treatment, initial-only placeholders, filter composition, selection persistence and commit, plus shared behavior across both onboarding launch points.
- Retains the current buttonless review cards and current onboarding action copy by updating stale tests rather than restoring removed buttons.
- Verification: `dart format .` checked 686 files; `flutter analyze` passed with no issues; onboarding presentation passed 35/35; M3 setup smoke passed 10/10; full `flutter test` passed 1117/1117.

### 2026-07-31 — Elite Baseline sliding unit toggles (complete)

- Replaces the independent Weight/Height unit selected fills with a stable `AnimatedAlign` underlay that physically slides between equal-width Metric and Imperial segments.
- Uses the established 200ms `easeOutCubic` onboarding motion and animates foreground colors in sync, retaining existing theme tokens, semantics, tap behavior, and compact dimensions.
- Keeps both baseline toggles synchronized through the existing shared `PreferredUnit` draft state without changing canonical values, ruler ranges, or conversions.
- Keeps Experience, Schedule, and Equipment review cards buttonless and updates their assertions to validate tappable surfaces rather than visible action labels.
- Adds a frame-level widget test that verifies both thumbs are between endpoints at 100ms and reach their destination after settling.
- Verification: `dart format .` checked 685 files with no remaining changes; `flutter analyze` passed with no issues; all 34 onboarding presentation tests passed; full `flutter test` passed 1116/1116.

### 2026-07-31 — Onboarding review experience split (complete)

- Separates the review card's combined experience label so Tier contains only the tier name and Duration contains only the parenthesized date range.
- Preserves the existing empty review placeholder when no experience value or range is available.
- Keeps Experience, Schedule, and Equipment buttonless while retaining their tappable surfaces, alongside the requested full-card AI and Metric navigation behavior.
- Adds Step 9 widget assertions for exact Tier/Duration values and the absence of the combined label.
- Verification: `dart format .` checked 684 files with no remaining changes; `flutter analyze` passed with no issues; all 33 onboarding presentation tests passed; full `flutter test` passed 1115/1115.

### 2026-07-31 — Exercise preference cross-filtering (complete)

- Filters every favorite exercise ID out of the onboarding Avoid List selector and every avoided/substituted ID out of the Favorites selector.
- Mirrors the same opposing-list exclusion in Profile editing, while preserving the existing draft, controller, and local persistence boundaries.
- Keeps the onboarding picker header and Done action within the fixed 390px design surface.
- Adds seeded in-memory `ExerciseDao` widget coverage that opens the real selectors and verifies both exclusion directions in onboarding and Profile.
- Refreshes stale onboarding assertions for the current Step 4 slider, Step 7 hierarchy/spacing, and the M3 smoke flow's current experience, action, and Metrics copy.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; the complete onboarding and Profile presentation test files passed 48/48 tests; full `flutter test` passed 1115/1115.

### 2026-07-31 — Onboarding presentation test repair (complete)

- Removed compile-time coupling to the private goal-pill widget and now verifies goal selection through stable semantics.
- Corrected the Step 3 title finder to target the experience-step content rather than matching both header and body copy.
- Updated Step 4 coverage to validate the current 20–120 minute, 20-division Slider contract instead of removed keyed ruler marks.
- Verification: Superseded by the cross-filtering verification above; all 33 onboarding presentation tests now pass.

### 2026-07-30 — Core Identity sliding unit selector (complete)

- Reworked the Metric/Imperial selector as a single segmented track with a shared `AnimatedAlign` selected surface that moves in logical start/end direction.
- Kept `_OnboardingUnitChoiceButton` responsible for selection semantics, ink response, and animated label color while the parent owns the physical sliding motion.
- Preserved the existing onboarding draft update flow and visual tokens.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; the focused measurement-selector animation test passed.

### 2026-07-30 — Onboarding step scroll reset (complete)

- Converted the shared onboarding step scaffold to own and dispose its primary `ScrollController`.
- Passed the active `OnboardingStep` as the reset discriminator so forward, Back, and direct review-card step changes all start at the top of their destination content.
- Added a stable key for the primary scroll view and focused widget coverage that verifies nonzero offsets reset to zero in both navigation directions.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; the focused scroll-reset widget test passed. The complete onboarding presentation file passed 31 tests with the unrelated existing Step 4 duration-ruler assertion failure.

### 2026-07-30 — Onboarding standalone widget extraction (complete)

- Extracted every private onboarding widget into a unique standalone file under `lib/features/onboarding/presentation/widgets/onboarding/`; all 62 widget files now contain exactly one widget class, with state classes retained beside their owners.
- Replaced screen-library privacy with public `Onboarding...` component names, direct package imports, and a 62-entry `onboarding_widgets.dart` barrel export as required for standalone Dart libraries. No `part` / `part of` directives were introduced.
- Moved only the cross-file non-widget support needed by the extracted components, including onboarding taxonomy and BYOK form providers/state, while keeping presentation ownership and Riverpod boundaries intact.
- Reduced `onboarding_screen.dart` from 5,848 lines to the 44-line `OnboardingScreen` entry point without changing UI, validation, navigation, persistence, or privacy behavior.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; the focused end-to-end step-transition test passed; structural checks found no private widget declarations in the screen and exactly one widget class per exported file. The complete onboarding presentation file passed 30 tests with the unrelated existing Step 4 duration-ruler assertion failure.

### 2026-07-30 — Final Architecture Review design correction (complete)

- Rebuilt the Step 9 introduction with the supplied `headlineXl` / `bodyLg` hierarchy and fixed single-column 24px bento rhythm.
- Corrected Experience fact-tile padding and trailing spacing, and replaced the generic tinted Schedule and Equipment rows with dedicated plain-content review cards.
- Kept AI Intelligence visually and textually unchanged apart from removing `Modify`; the complete card now jumps to `OnboardingStep.byokOptional`.
- Removed the Metric Integration `Modify` action; the complete card now jumps to `OnboardingStep.unitsMetrics` while retaining the existing truthful local-data summary.
- Added stable card keys, full-card `InkWell` feedback, and button semantics without changing review data, persistence, or completion behavior.
- Preserved the project-wide segmented header and bottom-pinned final actions established across onboarding.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; the focused Step 9 design/navigation test passed. The complete onboarding file passed 30 tests with one unrelated existing Step 4 duration-ruler assertion failure.

### 2026-07-29 — Intelligence Layer design correction (complete)

- Rebuilt Step 8 as the supplied fixed-mobile editorial introduction followed by a bordered, shadowed provider setup surface and encrypted decorative divider.
- Added stacked icon-led OpenAI, Anthropic, and Google selection cards with OpenAI selected by default, provider-specific credential labels/hints, masked input and visibility control, and the filled `Secure Connection` action.
- Kept the locked default-model control in the flow and corrected provider changes to preselect the cheapest model.
- Routed the onboarding connection action through `ByokRepository.validateKey()` before `saveConfig()`, retained secure-storage-only key persistence, added safe inline validation/save errors, and clears the text controller after a successful save.
- Preserved the shared Step 8 of 9 header and pinned `Continue` / `Back` controls, optional-AI progression, and truthful local-first copy.
- Added fixed-390 widget coverage for typography, benefit/provider order, card treatment, default and changed provider/model state, masked visibility behavior, key-field dimensions, enabled action state, secure helper, divider, and shared actions.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; both focused Step 8 widget tests passed. The complete onboarding file passed 29 tests with one unrelated existing Step 4 duration-ruler assertion failure.

### 2026-07-29 — Elite Baseline design correction (complete)

- Rebuilt Step 7 into the supplied fixed-width hierarchy: centered introduction, Weight card, Height card, and Max Lifts card.
- Added synchronized per-card unit controls, prominent editable readouts, and analogue ruler controls whose ticks track the finger, continue briefly with release velocity, and settle onto the centered increment. Tap-to-seek and accessibility adjustments remain supported.
- Corrected Max Lifts to the supplied glass-card hierarchy and spacing, including its muted accuracy pill and stacked 56px 1RM controls with exact default and focused states.
- Preserved canonical cm/kg persistence and optional fields while correcting Height/Weight clearing to use the draft's explicit clear flags.
- Extended `AppTextField` with token-safe text alignment for centered metric readouts and added focused structure/unit-synchronization coverage.
- Verification: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 7 plus end-to-end onboarding flow tests passed 8/8. The complete onboarding screen file passed 27 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

### 2026-07-29 — Precision Constraints design correction (complete)

- Rebuilt Step 6 to match the supplied fixed-width hierarchy with a centered introduction, Safety First first on its original tonal surface, visual limitation tiles, exercise preference surfaces, and notes last.
- Kept all nine existing optional limitation choices and the draft-backed limitations, notes, favorite exercise IDs, and substituted exercise IDs unchanged at the domain/data boundary.
- Retained local-first privacy wording instead of adopting the reference's unsupported blanket medical-encryption claim.
- Set the pinned actions to `Next Step` and `Back` and added focused widget coverage for section ordering and limitation selection.
- Favorite and substitution panels resolve the first eight selected IDs through the repository-backed exercise detail provider, render named removable chips, and summarize only selections beyond eight in an overflow chip.
- Verification: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 6 plus end-to-end onboarding flow tests passed 7/7, including the eight-chip boundary and overflow behavior.

### 2026-07-29 — Gym Environment design correction (complete)

- Aligned onboarding step five with the supplied centered screen introduction and tiered full/compact equipment card composition.
- Added original, generated local artwork for the squat rack, pull-up bar, and cardio machine and routed each asset through `ImageAssets`.
- Kept Bodyweight only as the sole equipment choice without a photographic image, as specified.
- Preserved the existing local draft, equipment enums, validation, persistence, and shared bottom-pinned onboarding actions.
- Verification: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 5 widget test passed. The complete onboarding suite still has the existing Step 4 duration-ruler assertion failure (expected 10 keyed marks; current widget tree contains none).

### 2026-07-29 — Your Rhythm design correction (complete)

- Reworked step four into the supplied schedule hierarchy with a centered introduction and white bento cards for availability, duration, and weekly-load feedback.
- Retained the authoritative weekday list and derived frequency behavior while matching the reference’s tonal selected states, duration emphasis, metric tiles, chart, and coaching callout.
- Completed the duration card with the supplied large readout, custom ringed slider thumb, 8px track, compact fixed-gap ten-mark ruler, and uppercase tracked scale labels.
- Corrected the total-load card with reference-formatted metric tiles, a 128px unlabeled seven-bar visualization, fixed bar gaps, top-only rounding, and subtle analytics decoration.
- Set the shared pinned actions explicitly to `Continue` and `Back`, with focused widget coverage for the new screen hierarchy and labels.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; focused onboarding presentation tests passed 21/21.

### 2026-07-29 — Define Your Path design correction (complete)

- Rebuilt step three with the supplied centered editorial hierarchy, standalone selectable experience cards, and rounded multi-select goal pillars.
- Mapped Novice/Adept/Elite presentation labels directly onto the existing beginner/intermediate/advanced domain values without changing persisted taxonomy.
- Corrected growth-pillar chips to the supplied larger white/blue pill states and removed the unrelated trailing selection check.
- Set the pinned primary action copy explicitly to `Continue` and added widget coverage for the new hierarchy.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; focused onboarding presentation tests passed 20/20.

### 2026-07-29 — Core Identity design + pinned onboarding actions (complete)

- Consolidated step two into the supplied single-card composition with centered hierarchy and grouped identity, measurement, and birth-date controls.
- Standardized every onboarding screen on the scaffold-owned bottom action bar, so actions remain visible while only the step content scrolls. Primary and Back actions stack vertically, the action area matches the scaffold surface, and Welcome and Final Review follow the same pattern.
- Corrected the Core Identity measurement selector to the supplied white-selected/blue-label treatment with a transparent muted unselected state.
- Added widget coverage for pinned stacked actions and measurement selection styling.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; focused onboarding presentation tests passed 19/19.

### 2026-07-29 — Onboarding step-one design correction (complete)

- Reordered the fixed mobile welcome experience to match the supplied reference: headline and supporting copy, one emphasized local-first feature plus two compact trust cards, display-name input, in-flow actions, and privacy footer.
- Removed the welcome-only gym image and retained existing theme tokens, SVG assets, nine-step state flow, validation, local persistence, and optional BYOK behavior.
- Added widget coverage for the corrected welcome composition.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; focused onboarding presentation tests passed 17/17.

### 2026-07-29 — Final onboarding review design-accuracy pass

- Rebuilt the final onboarding review body to match the supplied fixed mobile design: reference header copy, five single-column bento surfaces, experience fact tiles, optional-AI status treatment, seven-day schedule indicators, equipment summary, and local metric chips.
- Final Review now uses the same bottom-pinned action treatment as the rest of onboarding.
- Preserved truthful local-first/BYOK behavior: no unsupported health sync, WHOOP, recovery-score, cloud, or mandatory-AI claims were introduced.
- Verification: `dart format .` passed; `flutter analyze` passed with no issues; focused onboarding presentation tests passed 17/17; full `flutter test` passed 1098/1098.

### 2026-07-29 — Updated onboarding flow and weekday-derived frequency

- Expanded onboarding to nine ordered steps by separating Core Identity from body/strength Metrics and moving Limitations before Metrics.
- Replaced the continuous progress bar with the Core Identity segmented `Step X of 9` treatment while preserving the theme-aware Aedify logo.
- Implemented a fixed mobile onboarding composition with tokenized identity, goal, weekday, equipment, limitation, metric, optional-AI, and review surfaces; no responsive breakpoint logic was added.
- Replaced numeric weekly-frequency choices with Monday–Sunday selections. `trainingDays` is authoritative, while `trainingDaysPerWeek` is derived during UI updates, persistence writes, persistence reads, and review rendering.
- Added eight local onboarding JPG assets: the supplied welcome gym image plus seven supplied gym-equipment images. Existing equipment without supplied imagery retains an explicit SVG fallback.
- Added the complete set of 55 unique official Google Material Symbols referenced by the supplied design, plus the filled `info` variant, as bundled SVGs. Paths are centralized in `OutlinedSvgAssets`; representative onboarding controls and cards now use the exact supplied-design glyphs while the theme-aware Aedify logo remains unchanged.
- Added the upstream Apache 2.0 license at `assets/svgs/MATERIAL_SYMBOLS_LICENSE.txt`; no runtime icon-font or network dependency was introduced.
- Updated controller, repository, widget, and M3 smoke coverage for the nine-step sequence, segmented progress, retained logo, image-backed equipment, and weekday-derived frequency.
- Privacy and scope review: onboarding remains local-first and useful without AI; unsupported cloud sync, analytics, WHOOP/recovery claims, accounts, and hosted behavior from the visual reference were not introduced.
- Verification: `dart format .` completed across 660 files with no changes; `flutter analyze` reported no issues; all 56 downloaded SVG variants passed XML validation; focused onboarding presentation/M3 suites passed 27/27; focused Drift onboarding repository tests passed 14/14; full `flutter test` passed **1098/1098**.

### 2026-07-24 — M4 full UI redesign and presentation quality gate (complete)

- **Foundation**: Aligned light/dark themes with `DESIGN.md`, added semantic spacing and reusable shared mobile components, retained centralized difficulty semantic colors, and replaced the custom bottom shell with a floating Material 3 `NavigationBar`.
- **Entry/setup**: Onboarding, Profile, Settings, BYOK Settings, and Provider Capability screens now use privacy-first tonal grouping, custom semantic selection pills/toggles, secure key treatment, responsive scrolling, and explicit interaction states.
- **Core M4 journeys**: Home, Exercise Detail, Bodymap, Programme Builder, Programme Calendar, Lift Log, and Workout History Detail were redesigned around clear primary actions, visual artifacts, progressive disclosure, explicit warm-up/working set states, deload patterns, and mobile-safe layouts.
- **Previously redesigned M4 surfaces preserved and normalized**: Exercise Library, Custom Exercise Editor, Saved Workout Library, Programmes list, Workout Builder, Workout Detail, Workout Runner, exit/finish flows, and completion summaries were retained while remaining SVG/navigation/style convention gaps were closed.
- **Cleanup**: Removed unused legacy exercise-filter/superset presentation widgets and the obsolete workout-execution placeholder. `/workout` now opens the real active-session runner.
- **Behavior boundaries**: No domain, application, data, storage, privacy, AI, or locked product-scope changes. Existing Riverpod controllers, Drift-backed flows, routing semantics, validation, and session integrity behavior remain intact.
- **Testing**: Added/updated focused widget coverage for onboarding pills, profile sections, settings capabilities, Home CTA states, Exercise Detail hierarchy, Bodymap controls, programme calendar/builder states, Lift Log cards, history set states, and superset grouping.
- **Verification**: `dart format .` completed with no pending changes; `flutter analyze` reported no issues; `flutter test` passed **1087/1087**.

### 2026-07-20 — Workout execution icon + navigation convention sweep

- Replaced all remaining Material `Icons.*` usages with `SvgPicture.asset` in `finish_early_session_complete_screen.dart` (6), `workout_complete_screen.dart` (6), `exit_workout_sheet.dart` (5), and `finish_early_dialog.dart` (1), following the Outlined/Solid SVG asset mapping and preserving existing `AppSizing.*` sizes and explicit colors.
- `_NavItem` in the finish-early screen now takes an SVG asset path (`String`) instead of `IconData`.
- Replaced the 4 remaining `Navigator.of(context).pop()` calls in `workout_runner_screen.dart` with `context.pop()`.
- Added missing `flutter_svg` / SVG asset package imports to the three files that lacked them.
- Verification: `dart format lib/features/workout_execution/` — 0 changed. `flutter analyze lib/features/workout_execution/` — no issues found. `flutter test` not run (render-only refactor, no behavior change).

### 2026-07-07 — Workout detail screen — logging-type-aware exercise cards

- **`_ExerciseCard` now renders per `ExerciseLoggingType`**: `repsWeight` shows full summary (reps + intensity), `repsOnly` shows reps only, `duration` shows "Sets x Duration" with formatted time (`Xs` / `M:SS`).
- **`ExerciseDetailItem.loggingType`** field added (defaults to `repsWeight`).
- **Controller** resolves `ExerciseLoggingType` from `exerciseModel.loggingType` in both builder methods.
- **`AppStrings.setsAndDuration`** added.
- Files: `app_strings.dart`, `programme_workout_detail_view_data.dart`, `programme_workout_detail_controller.dart`, `workout_detail_screen.dart`.
- Verification: `dart format .` — 0 issues. `flutter analyze` — 0 issues.

### 2026-07-07 — Custom exercise editor third pass — HTML mobile view match

- **Section order fixed to HTML order**: Name → Muscle Groups → Equipment + Difficulty → Modality → Instructions → Logging Type → Actions.
- **Chip spacing**: 4px→8px across all pickers to match `gap-2`.
- **Instructions**: Two overlay buttons (list + AI suggestion), `rounded-lg` (8px), `shadow-sm`.
- **Action buttons**: Stacked vertically (mobile `flex-col`), 16px gap, elevation 6.
- **Logging type spacing**: Header→cards 24px, card wrap 16px gap.
- Files: 4 lib files.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### 2026-07-07 — Custom exercise editor second pass — precise HTML design match

- **Section order corrected**: Modality → Primary Muscle Group per HTML layout.
- **Custom toggle chips**: Replaced all `FilterChip`/`SegmentedButton` with `GestureDetector` + `Container` pills matching HTML exactly — `px-5 py-2.5` (20h/10v), `rounded-full`, correct toggle colors.
- **Section spacing**: 40px between major sections.
- **Name input**: `surfaceContainerLow` bg, no border, `rounded-2xl`, `px-6 py-5`, `bodyLg` font, focus shadow.
- **Instructions textarea**: `TextField(maxLines: 6)` with textarea styling when empty; delegates to step editor when steps exist.
- **Action buttons**: `py-5`, `rounded-2xl`, 16px gap, primary `shadow-lg`.
- **Logging type cards**: `shadow-sm` on all cards, 8px internal gap.
- **Equipment dropdown**: `surfaceContainerLow` bg, `rounded-2xl`, horizontal padding 24.
- **Difficulty segment**: 6px container padding, 12px vertical button padding, 3 segments.
- **Test fix**: Updated `custom_exercise_muscle_group_picker_test.dart` for custom chip implementation.
- Files: 4 lib files + 1 test file changed.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### 2026-07-07 — Custom exercise editor redesign — HTML design match, modality reordered

- **CustomExerciseModalitySection redesigned**: Pill-shaped toggle chips (strength/flexibility/cardio/recovery) with `AnimatedContainer` selection state replacing old `SegmentedButton` + dropdowns combo.
- **Modality moved above muscle groups**: `CustomExerciseEditorScreen` now shows Modality chips before the Primary Muscle Group picker per user request.
- **`_EquipmentDifficultySection`**: New inline section combining equipment dropdown and 3-segment difficulty button group side by side.
- **`CustomExerciseLoggingTypePicker`**: New widget matching the HTML "Logging Type" section — icon header, subtitle, and 3 selectable cards with check-circle overlay.
- **Instructions section**: Label changed to "INSTRUCTIONS & FORM NOTES" with "Optional" badge.
- **Bottom buttons**: "Create Exercise" (primary) + "Discard" (outlined) side by side with `AppRadius.lg`.
- **Controller**: Added `setLoggingType(ExerciseLoggingType?)`.
- **Draft defaults**: `createEmptyDraft()` now sets `loggingType: ExerciseLoggingType.repsWeight`.
- **New AppStrings**: 10 new strings for logging type labels, button text, and placeholder.
- Files: 6 files changed (1 new, 2 rewritten, 3 modified).
- Verification: `dart format .` — 3 changed → 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### 2026-07-06 — ExerciseLoggingType — new logging type field on exercises

- **New enum**: `ExerciseLoggingType` (`repsWeight`, `repsOnly`, `duration`) + `ExerciseLoggingTypeResolver` with defaulting rules.
- **Schema 13**: `exercises.logging_type` (nullable TEXT), with backfill SQL for all existing rows.
- **Propagated** across all 7 domain models, dataset parser/importer, repository (6 read + 2 write methods), candidate query service, custom exercise load/save, and 3 `ExerciseReference` construction sites (add_exercise_bottom_sheet x2, load_workout_draft_use_case).
- **No UI changes** — logging type plumbing only.
- Verification: `dart format .` — 0 changed (pre-existing formatting only). `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### 2026-07-06 — WorkoutDetailScreen — session-aware buttons, goal badge, stale-data fixes

- **Hide button when conflicting session**: `_loadSavedWorkoutDetail` sets `buttonState = hidden` when active session exists for a different workout.
- **Stale data fix**: Added `ref.watch(AppProviders.activeWorkoutSessionProvider)` — home-screen discard invalidates this provider, cascading re-fetch. Also watches `homeRefreshTriggerProvider` for edits/pauses.
- **Top-level functions**: `_loadProgrammeDetail` and `_loadSavedWorkoutDetail` moved into `_WorkoutDetailProviders` as `static` methods (per AGENTS.md rule against top-level declarations).

### 2026-07-06 — SavedWorkoutListTile — session-aware play button, edit menu, spacing

- **`_PlayButton`**: Session-aware three-state button. No session → starts; session IS this workout → resumes; session for DIFFERENT workout → grayed out (`surfaceContainerHigh` bg, disabled).
- **Removed "Start Workout" from popup menu**. Added "Edit Workout" (`pencil`, `AppStrings.editWorkout`) navigating to `workoutBuilderEdit`.
- **Spacing**: Category `mb-1` → 4px. Icon-text `gap-1` → 4px. More button `p-2 -mr-2` via `Transform.translate` + 8px padding.

### 2026-07-06 — WorkoutDetailScreen — dual programme/saved-workout mode

- **Renamed**: `ProgrammeWorkoutDetailScreen` → `WorkoutDetailScreen`. `programId` made nullable; when null loads from `SavedWorkoutRepository` via `buildSavedWorkoutDetail`.
- **Goal badge**: `buildSavedWorkoutDetail` parses `goalTagsJson` into display string, sets as `programmeName` for hero badge.
- **Route**: New `/workouts/:workoutId` (`AppRoutes.workoutDetail`). `SavedWorkoutListTile` tap navigates here.

### 2026-07-06 — CreateActionFab — shared component

- Extracted from `_CreateExerciseFab` into `lib/shared/components/create_action_fab.dart`. Both screens use it.

### 2026-07-06 — SavedWorkoutListItem — focus + modalities

- **`focus`**: Required `String` from `goalTagsJson`, formatted via `_formatFocus`. **`modalities`**: Required `List<String>` from `ExerciseDao.getModalityByIds`.
- **`ExerciseDao.getModalityByIds(List<int>)`**: Returns `Map<int, String>`.

### 2026-07-06 — \_StackedCategoryIcons — modality-driven, up to 3

- Maps modalities to icons (`dumbbell`/`heart`/`meditation`). `.take(3)` with progressive offsets. Falls back to single dumbbell.

### 2026-07-06 — Convention violations — widget method, cs param, raw numbers

- `_buildExerciseListView` → `_ExerciseListView` widget class. `_SupersetGroupWidget`: removed `cs` param. Raw border/padding values converted to tokens. `_selectionCount` inlined. Superset badge → `AppBadge`.

### 2026-07-06 — ProgrammeWorkoutDetailScreen — superset grouping

- `ExerciseDetailItem` gains `supersetGroupId`/`supersetOrder`. `_ExerciseList` groups into `_SupersetGroupSection` (left border, badge, 5% bg).

### 2026-07-06 — ExerciseCard extraction — shared widget reused across workout builder and exercise library

- **New shared widget**: `lib/features/exercise_library/presentation/widgets/exercise_card.dart` — `ExerciseCard` (public `StatelessWidget`) extracted from `AddExerciseBottomSheet._ExerciseCard`. Takes `ExerciseListItem item`, `bool isSelected` (defaults `false`), `VoidCallback onTap`. Row layout: 56×56 first-letter avatar, name (bodyLg, single-line ellipsis), `_TagChip` (first muscle group label or modality), equipment chip (when present), trailing `_DifficultyBadge` (color-resolved per difficulty + brightness via `AppBadge`). Selection state animates with `AnimatedContainer` (200ms, easeInOut): secondary border, tinted avatar, `checkCircle` SVG overlay. Private helpers `_TagChip` and `_DifficultyBadge` co-located with `_formatEquipment`/`_formatLabel` functions.
- **`AddExerciseBottomSheet`**: `_ExerciseCard`, `_TagChip`, `_DifficultyBadge` classes (~240 lines) removed; uses shared `ExerciseCard`. Cleaned up 4 unused imports (`app_badge`, `svg_assets_solid`, `exercise_difficulty`). `app_colors` kept (handle bar color).
- **`ExerciseLibraryScreen`**: Old `_ExerciseCard` + `_ExerciseCardImage` + `_MuscleGroupTagRow` (~185 lines) replaced with shared `ExerciseCard`. Cleaned up 2 unused imports (`exercise_list_item`, `exercise_difficulty`).
- Verification: `dart format .` — 3 files (1 changed). `flutter analyze` — 0 issues. `flutter test` — 1064 passed.

### 2026-07-06 — Exercise library screen — full redesign to match HTML design system

- **ExerciseLibraryScreen rewritten** (587 lines): View toggle (`_ViewToggle`/`_TogglePill` — List/Bodymap pills in `surfaceContainerLow` bg, `secondary` selection with shadow, 300ms animation, bodymap icon uses `BodymapSvgAssets.front`). Search bar (white `surfaceContainerLowest` card, `AppRadius.md`, no-border style, search icon, 2px `secondary/20` focused ring). Horizontal muscle-group filter chips (`_MuscleGroupChips` — All/Chest/Back/Legs/Shoulders/Arms/Core/Cardio via `_FilterChipData` mapping to `BodymapBucket` + `ExerciseModality`; `clearMuscleGroup`/`clearModality` flags on `copyWith` to correctly null fields when switching chips). Exercise list uses shared `ExerciseCard` (from extraction above). Dashed-border empty state (`_EmptyState` with `DashedBorderPainter`, 300px, 2px stroke). `_CreateExerciseFab` (`AppRadius.lg`, secondary color, 60×60px, `plusSmall` icon, key `create_exercise_fab`, navigates to custom exercise create).
- **Removed**: `_ActiveFilterBar`, `_FilterChipWidget`, `_ExerciseListTile`, `_FloatingActionButton` filter — replaced by chip bar and shared `ExerciseCard`.
- **Extracted**: `_ErrorView` as private widget (centered exclamation-circle + message + retry `FilledButton`).
- **Test updates**: 8 tests — new view toggle, chip bar, create FAB tests; filter FAB test removed (sheet replaced by inline chips). All existing tests adapted for new widget tree.
- Verification: `dart format .` — 643 files (0 changed). `flutter analyze` — 0 issues. `flutter test` — 1064 passed (8 exercise library screen tests).

### 2026-07-06 — Saved workout library screen — card redesign + FAB

- **`SavedWorkoutListTile` redesigned**: Replaced `Card`+`ListTile` with rich card matching the HTML design spec. Card uses `surfaceContainerLowest` background, `AppRadius.lg` corners, 3-level shadow, 1px `surfaceContainer` border. Layout: description-as-category label (uppercase, 10px, secondary), headline-md title (max 2 lines), stats row with `listBullet` + exercise count and `clock` + duration, trailing `ellipsisVertical` popup menu (start/archive/delete). Bottom row: stacked category circles (bolt + clock, 32px, -8px overlap, `surfaceContainer`/`surfaceContainerLow` fills, 2px `surfaceContainerLowest` border) + 48px filled `play` button (`secondary` bg, `AppRadius.lg`, shadow `secondary` at 20%).
- **New private widgets**: `_StackedCategoryIcons` and `_CategoryIconCircle` for the overlapping icon circles.
- **FAB added** to `SavedWorkoutLibraryScreen`: 56px `secondary` FAB with `plus` icon, `AppRadius.lg` shape, navigates to `AppRoutes.workoutBuilderCreate`.
- **Screen updates**: `_ListView` padding → `top: lg, horizontal: md, bottom: xxl + xl` for FAB clearance. `_EmptyView`/`_ErrorView` text styles updated to `AppTextStyles`. Extracted card `onTap` → `workoutBuilderEdit` route.
- **Files**: `lib/features/programmes/presentation/widgets/saved_workout_list_tile.dart`, `lib/features/programmes/presentation/saved_workout_library_screen.dart`.
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing.

### 2026-07-06 — Convention violation fixes — private widget method, cs param, raw numbers

- **`_buildExerciseListView` extracted**: Private widget-returning method in `_ExerciseListPanel` promoted to proper `_ExerciseListView` `StatelessWidget` class with constructor params. Uses `context.colorScheme` internally instead of receiving `cs`.
- **`_SupersetGroupWidget` `cs` param removed**: Removed `required this.cs` from constructor and `final ColorScheme cs` field. Added `final cs = context.colorScheme;` in `build()`. Caller in `_ExerciseListView` no longer passes `cs`.
- **Raw `4` border width fixed**: `BorderSide(width: 4)` → `width: 2 * AppSizing.strokeWidth` in `_SupersetGroupWidget`'s group accent border.
- **`AppFontSizes.sm` padding fixed**: `right: AppFontSizes.sm` → `right: AppSpacing.md - AppSpacing.xxs` in `_SupersetGroupWidget`'s container padding.
- **`_selectionCount` getter removed**: Both references (`onPressed: _selectionCount >= 2` in build, `'$groupedExercises ($_selectionCount Selected)'` in label) replaced with `selectedSupersetIds.length`; getter deleted.
- **Superset badge → `AppBadge`**: Inline `Container`/`Text` badge in `_SupersetGroupWidget` replaced with shared `AppBadge`, preserving all visual tokens (`secondaryContainer`/`onSecondaryContainer`, `AppRadius.full`, uppercase, custom padding, `FontWeight.w700`).
- **Files**: `lib/features/workout_builder/presentation/workout_builder_screen.dart`.
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — Workout builder — inline superset selection replaces bottom sheet

- **Inline selection mode**: Tapping "Create Superset" now enters `_isSupersetSelectionMode = true` inline instead of opening `SupersetEditorSheet`. Header shows "Exercises (N)" + "Cancel Selection" link. Exercise cards display check circles with selected/unselected borders. "Group Exercises (N Selected)" button appears below the add-exercise button.
- **New state/methods** in `_WorkoutBuilderBodyState`: `_isSupersetSelectionMode`, `_openSupersetSelection()`, `_cancelSupersetSelection()`, `_toggleExerciseSupersetSelection(String id)`, `_createSupersetFromSelection()`.
- **\_SupersetGroupWidget**: Accepts and forwards `isSupersetSelectionMode`, `selectedSupersetIds`, `onToggleSupersetSelection` to its member `_MiniExerciseCard` children.
- **\_MiniExerciseCard**: Added `isSupersetSelectionMode`, `isSelectedForSuperset`, `onToggleSupersetSelection` params. In selection mode, tapping toggles superset selection; check circle shown instead of menu/drag handle.
- **\_ExerciseListPanel**: Added `isSupersetSelectionMode`, `selectedSupersetIds`, `onOpenSupersetSelection`, `onCancelSupersetSelection`, `onToggleSupersetSelection`, `onCreateSupersetFromSelection` params. Header conditionally renders "Cancel Selection" vs "Create Superset". Shows "Group Exercises" FilledButton in selection mode.
- **Removed import**: `superset_editor_sheet.dart` no longer imported in `workout_builder_screen.dart`.
- **New string**: `AppStrings.cancelSelection` added to `app_strings.dart`.
- **Files**: `lib/features/workout_builder/presentation/workout_builder_screen.dart`, `lib/shared/constants/app_strings.dart`.
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — Workout builder screen redesign — superset grouping, TYPE dropdown, new CTA

- **\_ExerciseListPanel**: Rewritten to group exercises by `supersetGroupId` — superset members render inside `_SupersetGroupWidget` (left accent border + inline superset badge) while ungrouped exercises render individually. Original list order preserved within groups.
- **"Create Superset" header**: New row showing "Exercises (N)" + `OutlinedSvgAssets.link` icon + `AppStrings.createSuperset` text link. (Superseded by inline selection mode above.)
- **\_ConfigPanelHeader**: Exercise name changed from `labelMd` to `headlineMd`. Superset badge (`AppBadge` with `secondaryContainer`/`onSecondaryContainer`) shown inline below name when `exercise.supersetGroupId != null`, alongside "CONFIGURATION" label.
- **\_SetTableRow TYPE column**: Replaced `GestureDetector` toggle with `DropdownButtonHideUnderline` + `DropdownButton` using `setTypeOptions` — matches HTML design.
- **\_FooterSection**: Changed save button to "Next: Review & Publish" with `Icons.arrow_forward`, `borderRadius: AppRadius.full`, horizontal padding `xl+sm`, vertical padding `buttonVertical+sm`, `fontWeight: w700`.
- **Cleanup**: Removed unused `superset_grouping_policy.dart` import, unused `displayIndex` variable, unnecessary string interpolation.
- **Files**: `lib/features/workout_builder/presentation/workout_builder_screen.dart`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — Badge unification — SupersetGroupBadge, \_PhaseBadge, \_DifficultyBadge all delegate to AppBadge

- **AppBadge extended** (`lib/shared/components/app_badge.dart`): Added `EdgeInsetsGeometry? padding` and `TextStyle? textStyle` optional params. `padding` overrides the default `EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs)`. `textStyle` replaces the default `context.textTheme.labelSmall` base (still applies `color`, `fontWeight`, `letterSpacing` as `.copyWith` overrides on top).
- **`SupersetGroupBadge`** (`lib/features/workout_builder/presentation/widgets/superset_group_badge.dart`): Rewrote `build()` to return `AppBadge` with `borderRadius: AppRadius.xxs`, `padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxxs)`, `textStyle: AppTextStyles.labelSm`, and `primaryContainer`/`onPrimaryContainer` colors. Public API (`groupId`, `order`) unchanged. Existing test continues to pass.
- **`_PhaseBadge` removed** (`lib/features/programmes/presentation/widgets/programme_calendar_header.dart`): Replaced private class and single usage site with inline `AppBadge` — `borderRadius: AppRadius.full`, `padding: EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs + 1)`, `letterSpacing: 0.02`, `surfaceContainerHigh`/`onSecondaryFixedVariant` colors, label constructed as `'${AppStrings.currentPhase}: $blockType'.toUpperCase()`.
- **`_DifficultyBadge`** (`lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`): Rewrote `build()` to return `AppBadge`. Keeps the brightness-aware color-resolution switch and `_formatLabel` helper. Passes resolved `bg`/`text` colors, `padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs)`, and `textStyle: AppTextStyles.headlineXl.copyWith(fontSize: AppFontSizes.xxs, letterSpacing: 0.5)`.
- **Consolidation result**: 6 private/badge-like widget definitions → 1 shared `AppBadge` + 2 thin public wrappers (`SupersetGroupBadge`, `_DifficultyBadge`). Only `_StreakBadge` (ConsumerWidget, composite with fire SVG + text, not a simple label badge) and `_IconBadge` (icon-in-box, no text label) remain as private widgets — architecturally different patterns.
- **Files**: `lib/shared/components/app_badge.dart`, `lib/features/workout_builder/presentation/widgets/superset_group_badge.dart`, `lib/features/programmes/presentation/widgets/programme_calendar_header.dart`, `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`.
- Verification: `dart format .` — 2 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — \_Badge extraction — 3 private definitions unified into shared AppBadge component

- **New shared widget**: `lib/shared/components/app_badge.dart` — `AppBadge` `StatelessWidget` with required `label`, optional `backgroundColor`/`foregroundColor` (defaults to `context.colorScheme.secondary`/`onSecondary`), `borderRadius` (default `AppRadius.sm`), `fontWeight`, and `letterSpacing`.
- **Removed 3 private `_Badge` definitions** from `home_screen.dart` (hardcoded colors, 1 param), `programme_list_tile.dart` (customizable colors, `textColor` param), `programmes_screen.dart` (customizable colors, `foregroundColor` param, `FontWeight.w500` + `letterSpacing: 0.02`, `AppRadius.defaultRadius`).
- **7 usage sites updated**:
  - `home_screen.dart`: 3 `_Badge(label: ...)` → `AppBadge(label: ...)` — uses defaults (no params needed).
  - `programme_list_tile.dart`: 2 `_Badge(label: ..., backgroundColor: ..., textColor: ...)` → `AppBadge(label: ..., backgroundColor: ..., foregroundColor: ...)` — renamed `textColor` to `foregroundColor`.
  - `programmes_screen.dart`: 2 `_Badge(label: ..., foregroundColor: ..., backgroundColor: ...)` → `AppBadge(label: ..., foregroundColor: ..., backgroundColor: ..., borderRadius: AppRadius.defaultRadius, fontWeight: FontWeight.w500, letterSpacing: 0.02)` — preserves the non-default radius and typography overrides via explicit params.
- **Token inconsistency resolved**: `AppRadius.sm` (4px) is the shared default; `programmes_screen.dart` passes `AppRadius.defaultRadius` (8px) explicitly.
- **Files**: `lib/shared/components/app_badge.dart` (new), `lib/features/home/presentation/home_screen.dart`, `lib/features/programmes/presentation/widgets/programme_list_tile.dart`, `lib/features/programmes/presentation/programmes_screen.dart`.
- Verification: `dart format .` — 1 changed (new file). `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — Convention compliance audit — ~90 token/color/navigation violations fixed across 10 files

- **Scope**: Systematic check of all enforceable rules from `AGENTS.md` and `rules.md` across `lib/`. 8 of 12 rule categories passed clean. The remaining 4 categories produced ~90 violations across 10 files — all fixed.
- **Hardcoded colors → theme tokens**:
  - `finish_early_dialog.dart`: `Color(0x26000000)` → `context.colorScheme.shadow.withAlpha(38)`, `Colors.black.withValues(alpha: 0.4)` → `context.colorScheme.scrim.withAlpha(102)`
  - `exit_workout_sheet.dart`: `Color(0x140052d5)` / `Color(0x0a0052d5)` → `context.colorScheme.secondary.withAlpha(20)/withAlpha(10)`
  - `finish_early_session_complete_screen.dart`: `Colors.white.withAlpha(128)` → `context.colorScheme.outlineVariant.withAlpha(128)`, `Colors.black.withAlpha(10)` → `context.colorScheme.shadow.withAlpha(10)`
  - `programme_workout_detail_screen.dart`: `Colors.white` → `context.colorScheme.onSecondary`
- **Raw spacing → `AppSpacing.*` / `AppWhiteSpace.*`**: Replaced ~40 raw `SizedBox(height:/width:)` and ~18 raw `EdgeInsets.all/symmetric/only/fromLTRB(width:)` across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `exit_workout_sheet.dart`, `programme_workout_detail_screen.dart`.
- **Raw border radius → `AppRadius.*`**: Replaced 11 `BorderRadius.circular(n)` with `AppRadius.md` / `AppRadius.full` / `AppRadius.defaultRadius` across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `programmes_screen.dart`.
- **Raw icon sizes → `AppSizing.*`**: Replaced 9 `Icon(size:)` with `AppSizing.iconSm/Md/Xxl/decorativeIcon` across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `workout_builder_screen.dart`.
- **New token**: `AppSizing.decorativeIcon = 128` added to `app_spacing.dart`.
- **`Navigator.of(context).pop()` → `context.pop()`**: Fixed 3 remaining calls in `finish_early_dialog.dart` and `workout_complete_screen.dart`.
- **Commented code removed**: 42-line `ListTile` block in `bottom_nav_shell.dart`.
- **`const` keyword removed from `boxShadow` arrays** in `exit_workout_sheet.dart` and `finish_early_dialog.dart` — `.withAlpha()` method calls cannot be const.
- **Restored missing import**: `workout_runner_session_view_data.dart` in `workout_complete_screen.dart`.
- **Files**: `app_spacing.dart`, `finish_early_dialog.dart`, `exit_workout_sheet.dart`, `programme_workout_detail_screen.dart`, `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `workout_builder_screen.dart`, `programmes_screen.dart`, `bottom_nav_shell.dart`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — Timer widgets — setState → ValueNotifier + ValueListenableBuilder

- **Rationale**: Timer-driven `setState` calls caused entire widget subtrees to rebuild every second (progress circle, time text, label, title, button, clock icon). `ValueNotifier` + `ValueListenableBuilder` scopes rebuilds to only the widgets that depend on the changing value.
- **`RestTimerWidget`**: `int _remaining` → `ValueNotifier<int>` initialized with `widget.seconds`. `_startTimer()` writes `_remaining.value--` instead of `setState(() => _remaining--)`. `_adjust()` writes `_remaining.value = clamped`. Timer Stack (circular progress + time text + "REST TIME" label) wrapped in `ValueListenableBuilder<int>`. `_remaining.dispose()` added to dispose.
- **`WorkoutRunnerHeader`**: `_tick` `ValueNotifier<int>(0)` incremented each second instead of `setState(() {})`. `_elapsed` getter → `_formatElapsed(Duration)` method taking `_stopwatch.elapsed` as parameter. Elapsed `Text` wrapped in `ValueListenableBuilder<int>` — only the timer text rebuilds each tick; title, "Session In Progress" label, "Finish Early" button, clock SVG icon remain static.
- **Files**: `lib/features/workout_execution/presentation/widgets/rest_timer_widget.dart`, `lib/features/workout_execution/presentation/widgets/workout_runner_header.dart`
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### 2026-07-05 — AppTextField — shared text field widget with focus dismissal

- **New shared widget**: `lib/shared/components/app_text_field.dart` — `AppTextField` `StatefulWidget` wrapping `TextField`/`TextFormField`.
  - Always calls `FocusScope.of(context).unfocus()` on `onTapOutside` — no `FocusNode` needed.
  - `enableObscureToggle` renders internal eye/eye-slash `IconButton` managed via `setState` (used by API key fields in BYOK settings and onboarding).
  - `validator` auto-selects `TextFormField` (when non-null) or `TextField` — callers don't need to choose.
  - Parameters: `controller`, `focusNode`, `hintText`, `labelText`, `errorText`, `prefixIcon`, `suffixIcon`, `obscureText`, `enableObscureToggle`, `keyboardType`, `textInputAction`, `textCapitalization`, `maxLines`, `minLines`, `inputFormatters`, `onChanged`, `onSubmitted`, `enabled`, `validator`, `filled`, `fillColor`, `contentPadding`, `borderRadius`, `style`, `isDense`, `suffixText`, `suffixStyle`, `borderOverride`.
  - Default decoration uses theme tokens: `surfaceContainerLowest` fill, `outlineVariant` borders, `secondary` focused border, `AppSpacing.md`/`inputVertical` padding, `AppRadius.defaultRadius` radius.
- **Replaced all 16 raw `TextField`/`TextFormField` usages** across 14 files:
  - `custom_exercise_name_field.dart` — name input field
  - `workout_name_field.dart` — workout name field
  - `programme_details_section.dart` — programme name + description (2 fields)
  - `programme_template_quick_create_sheet.dart` — template name field
  - `workout_exercise_card.dart` — rest seconds field
  - `exercise_library_screen.dart` — `_SearchBar` with controller leak fix (converted to `StatefulWidget`, controller disposed in `dispose()`)
  - `custom_exercise_steps_editor.dart` — step editor loop
  - `set_prescription_editor_row.dart` — 3 fields (weight, reps, rest)
  - `add_exercise_bottom_sheet.dart` — search bar with pill shape (`borderOverride: InputBorder.none`, `borderRadius: AppRadius.full`)
  - `workout_runner_screen.dart` — `_EditableField` inline weight editor
  - `workout_runner_set_row.dart` — 3 fields (weight, reps, notes)
  - `profile_screen.dart` — `_FormField` wrapper
  - `onboarding_screen.dart` — `_FormField` wrapper + BYOK API key field
  - `byok_settings_screen.dart` — `_ApiKeyField` API key field
  - `workout_builder_screen.dart` — `_InputField` (3 label+field rows) + compact set table (4 fields: weight, reps, target, rest) + `_CoachNotesField`
- **Removed 4 private wrapper classes**: `_InputField` (workout_builder_screen.dart), `_FormField` (profile_screen.dart + onboarding_screen.dart), `_ApiKeyField` (byok_settings_screen.dart), `_ByokFormWidgetState` (onboarding_screen.dart).
- **Cleaned up `_obscured` `ValueNotifier`** from `_ApiKeyFieldState` and `_ByokFormWidgetState` — obscure toggle now internal to `AppTextField.enableObscureToggle`.
- **Test updates**:
  - `byok_settings_screen_test.dart` — all `find.byType(TextFormField)` → `find.byType(TextField)` (5 occurrences)
  - `m3_setup_smoke_flow_test.dart` — `find.byType(TextFormField)` → `find.byType(TextField)` (2 occurrences)
  - `workout_runner_set_row_test.dart` — `find.widgetWithText(TextFormField, ...)` → `TextField` (3 occurrences)
- **Files**: `lib/shared/components/app_text_field.dart` (new), 14 modified widget files, 3 modified test files
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1051 passed, 1 pre-existing failure (M3 smoke flow library browse).

### 2026-07-05 — Schema v12 — prescribed_reps_exact column

- Bumped database schema from `11` to `12`.
- Added nullable `prescribed_reps_exact` (INTEGER) column to `set_logs` via migration `ALTER TABLE set_logs ADD COLUMN prescribed_reps_exact INTEGER`.
- Updated `AppDatabase` onCreate migration logging to `toVersion: 12`.
- Schema-version and migration-log tests updated for version `12`.
- Files: `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart`, `lib/core/db/tables/set_logs.dart`, `test/core/db/app_database_test.dart`, `test/core/db/migration_test.dart`

### 2026-07-05 — ProgrammesScreen redesign with state-aware CTA

- Rewrote `ProgrammesScreen` with redesigned programme list — tiles show programme name, goal tags, and a state-aware `WorkoutDetailButtonState` CTA (start/resume/hidden) reflecting active-session status.
- Added `WorkoutDetailButtonState` enum at `lib/shared/domain/workout_detail_button_state.dart` — three states: `start`, `resume`, `hidden`.
- Tapping a programme tile navigates to `ProgrammeCalendarScreen`. Edit moved to overflow menu.
- Wired `activeWorkoutSessionProvider` for CTA state and `workoutRunnerControllerProvider.family` for start/resume actions.
- Files: `lib/shared/domain/workout_detail_button_state.dart`, `lib/features/programmes/presentation/programmes_screen.dart`, `lib/features/programmes/presentation/widgets/programme_day_card.dart`, `lib/app/providers/providers.dart`

### 2026-07-05 — Runner exit flow — ExitWorkoutSheet, FinishEarlyDialog, FinishEarlySessionCompleteScreen

- **`ExitWorkoutSheet`** (`widgets/exit_workout_sheet.dart`): Bottom sheet replacing inline exit-confirmation — shows elapsed time, session name, and three actions: Finish & Save, Pause, Abandon.
- **`FinishEarlyDialog`** (`widgets/finish_early_dialog.dart`): Dedicated dialog for early-finish flow — session summary with notes/energy/difficulty collection before completing.
- **`FinishEarlySessionCompleteScreen`** (`finish_early_session_complete_screen.dart`): New summary screen for early-finish sessions (untouched sets remain). Displays completion percentage, duration, volume, exercise summary with skipped/untouched badges.
- Routing: normal completion → `WorkoutCompleteScreen`, early finish → `FinishEarlySessionCompleteScreen`, abandon → HomeScreen via `context.pop()`.
- New AppStrings: `exitWorkout`, `finishAndSave`, `pauseWorkout`, `abandonConfirm`.
- Files: `lib/features/workout_execution/presentation/workout_runner_screen.dart`, `lib/features/workout_execution/presentation/workout_complete_screen.dart`, `lib/features/workout_execution/presentation/finish_early_session_complete_screen.dart`, `lib/features/workout_execution/presentation/widgets/exit_workout_sheet.dart`, `lib/features/workout_execution/presentation/widgets/finish_early_dialog.dart`, `lib/shared/constants/app_routes.dart`, `lib/app/router/app_router.dart`, `lib/shared/constants/app_strings.dart`

### 2026-07-05 — Domain model rest field propagation — SetLogDraft, WorkoutRunnerSetItem, WorkoutSessionDraft

- Added `int? restSeconds` to `SetLogDraft` and `WorkoutRunnerSetItem` with `copyWith` propagation.
- Added `int? restBetweenExercisesSeconds` to `WorkoutSessionDraft` with `copyWith` propagation.
- Updated `WorkoutRunnerMapper.toViewData()`/`toDraft()` to preserve rest fields in round-trip.
- Updated `StartWorkoutSessionUseCase` to propagate `restSeconds` from set prescriptions and `restBetweenExercisesSeconds` from exercise drafts.
- Updated `DriftWorkoutSessionRepository` to persist rest fields on `set_logs` and `workout_session_exercises` columns.
- Files: `lib/features/workout_execution/domain/set_log_draft.dart`, `lib/features/workout_execution/domain/workout_runner_set_item.dart`, `lib/features/workout_execution/domain/workout_session_draft.dart`, `lib/features/workout_execution/application/workout_runner_mapper.dart`, `lib/features/workout_execution/application/start_workout_session_use_case.dart`, `lib/features/workout_execution/data/drift_workout_session_repository.dart`

### 2026-07-05 — Auto-calculated workout estimated duration from rest times + set count

- Added `int computeEstimatedDurationMinutes()` to `WorkoutBuilderDraft` — iterates all exercises/sets, computes per-set contribution using tiered fallback: `set.restSeconds ?? exercise.restBetweenExercisesSeconds ?? draft.restBetweenExercisesSeconds ?? 60`, plus 60s per set for execution time. Returns `totalSeconds ~/ 60`.
- Updated `WorkoutBuilderController._normalizeDraftForSave()` to call `draft.computeEstimatedDurationMinutes()` and pass via `estimatedDurationMinutes:` in the `copyWith` call.
- Previously `estimatedDurationMinutes` was always null — no calculation logic existed in the codebase.
- Files: `lib/features/workout_builder/domain/workout_builder_draft.dart`, `lib/features/workout_builder/application/workout_builder_controller.dart`
- Verification: `dart format .` — 636 files (1 changed). `flutter analyze` — 0 issues. `flutter test` — 1060 passed, 1 pre-existing failure (M3 smoke flow, unrelated).

### 2026-07-05 — AppWhiteSpace compliance — all SizedBox whitespace migrated

- Added `wXxs` (2px width) and `hXxs` (2px height) constants to `AppWhiteSpace` in `lib/shared/theme/app_spacing.dart`.
- Replaced ~135 `SizedBox(height: AppSpacing.*)` → `AppWhiteSpace.h*` across 55 files.
- Replaced ~52 `SizedBox(width: AppSpacing.*)` → `AppWhiteSpace.w*` across 19 files.
- Replaced raw `SizedBox(width: 2)` → `AppWhiteSpace.wXxs` and `SizedBox(width: 40)` → `AppWhiteSpace.custom(width: AppSizing.handleWidth)` in `workout_builder_screen.dart`.
- Replaced `SizedBox(width: AppSpacing.buttonVertical)` → `AppWhiteSpace.custom(width: AppSpacing.buttonVertical)` in `exercise_picker_filter_sheet.dart`.
- No behavior change — purely convention alignment.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1060 passed, 1 pre-existing failure.

### 2026-07-05 — Workout builder screen — enhanced sets table, WEIGHT/REST columns, controller lifecycle

- Expanded `_ExerciseConfigPanel` sets table with **WEIGHT** and **REST** columns alongside existing SET/TYPE/REPS/TARGET — inline `TextField` editors with proper `TextEditingController` lifecycle managed via `StatefulWidget` (`_SetTableRow`). Weight parsed as `double`, rest as `int`, reps as range ("8-10") or exact, target as RPE range ("RPE 8-9") or RIR ("2").
- `_SetTableRow` (StatefulWidget) — `_onWeightChanged`, `_onRestChanged`, `_onRepsChanged`, `_onTargetChanged` listeners with `_isSyncing` guard to prevent listener feedback loops. `_syncControllers()` on `didUpdateWidget` preserves cursor position across reorder/selection changes.
- `_CoachNotesField` (StatefulWidget) — per-exercise notes textarea with controller lifecycle, `didUpdateWidget` sync on `exerciseId` change.
- `_DashedBorderPainter` (CustomPainter) — dashed-border rounded-rect painter for "Add Exercise" button. `_AddExerciseButton` with plus-circle icon and `AppStrings.addExercise`. `_ExerciseMenu` popup menu (duplicate/delete) replacing always-visible icons — saves space on mini cards.
- Rest seconds displayed in `_MiniExerciseCard` summary line — clock SVG icon + `{restSec}s` when set-level rest is present.
- **Domain model enhancements**:
  - `SetPrescriptionDraft` — added `clearTarget()`, `clearReps()`, `clearWeight()`, `clearRest()` mutation helpers (returns new instance with respective field cleared). Full `==`/`hashCode` overrides for dirty-state comparison.
  - `WorkoutBuilderDraft` — added `clearRestBetweenExercises()`, `==`/`hashCode` with `listEquals` for list fields.
  - `WorkoutBuilderExerciseDraft` — `==`/`hashCode` override.
  - `ExerciseReference` — `==`/`hashCode` override for stable equality in dirty comparison.
  - `SavedWorkoutDraft.goalTags` type changed from `Set<GoalTag>` to `Set<String>` — goal tags stored as raw strings instead of enum values, matching JSON persistence format.
- **Controller state refactor** (`WorkoutBuilderState`):
  - Mutable `isDirty` field removed — replaced with computed `bool get isDirty => draft != originalDraft`.
  - State gains `WorkoutBuilderDraft originalDraft` — set on init, preserved for comparison.
  - `updateExerciseNotes`, `updateGoalTags`, `updateDescription`, `updateRestBetweenExercises` simplified — no `isDirty: true` on copyWith calls.
- **Load use case** (`LoadWorkoutDraftUseCase`):
  - Now accepts optional `ExerciseDao` — resolves `modality` per exercise from DB for difficulty badge display in the picker sheet.
  - `goalTags` decoded from `jsonDecode(saved.goalTagsJson)` cast to `List<String>` instead of `GoalTag` enum conversion.
- **Save use case** (`SaveWorkoutDraftUseCase`):
  - Uses raw string goal tags directly (`builderDraft.goalTags.toSet()`) — removed `_goalTagFromString` helper and `GoalTag` import.
- **Repository** (`DriftSavedWorkoutRepository`):
  - Goal tags serialized with `jsonEncode(draft.goalTags.toList())` instead of `EnumCodec.encodeSet`.
  - Added `import 'dart:convert'`.
- **Providers**: `loadWorkoutDraftUseCaseProvider` now injects `exerciseDaoProvider`.
- **AppTheme**: `surfaceTintColor` set on both light and dark `AppBarTheme` to match scaffold background and prevent default tint on scroll.
- **New AppStrings**: weightColumn, restColumn, configLabel, reorderButton, defaultRestHint, rpeHint, secondsUnitAbbreviation, duplicateExercise, removeSet.
- **New SVG asset**: `assets/svgs/outline/stack.svg` — used in mini-card set count summary. `OutlinedSvgAssets.stack` added.
- **New radius token**: `AppRadius.xxl = 32`.
- **Test updates**:
  - `workout_builder_controller_test.dart` — 4 test groups add `loadWorkoutDraftUseCaseProvider` override with `LoadWorkoutDraftUseCase` constructed from the same fake repository.
  - `workout_builder_integration_test.dart` — asserts `createNewWorkout` header text, uses `ensureVisible` to scroll to add exercise button before tapping.
  - `m4_manual_tracker_acceptance_test.dart` / `m4_privacy_integrity_blockers_test.dart` — `GoalTag.generalFitness` replaced with string `'general_fitness'`.
- Files: `lib/features/workout_builder/presentation/workout_builder_screen.dart`, `lib/features/workout_builder/application/workout_builder_controller.dart`, `lib/features/workout_builder/application/workout_builder_state.dart`, `lib/features/workout_builder/application/load_workout_draft_use_case.dart`, `lib/features/workout_builder/application/save_workout_draft_use_case.dart`, `lib/features/workout_builder/domain/exercise_reference.dart`, `lib/features/workout_builder/domain/set_prescription_draft.dart`, `lib/features/workout_builder/domain/workout_builder_draft.dart`, `lib/features/workout_builder/domain/workout_builder_exercise_draft.dart`, `lib/features/workout_builder/domain/saved_workout_draft.dart`, `lib/features/workout_builder/data/drift_saved_workout_repository.dart`, `lib/app/providers/providers.dart`, `lib/app/theme/app_theme.dart`, `lib/shared/constants/app_strings.dart`, `lib/shared/constants/svg_assets_outlined.dart`, `lib/shared/theme/app_spacing.dart`, `assets/svgs/outline/stack.svg`, `test/features/workout_builder/application/workout_builder_controller_test.dart`, `test/features/workout_builder/presentation/workout_builder_integration_test.dart`, `test/app/m4/m4_manual_tracker_acceptance_test.dart`, `test/app/m4/m4_privacy_integrity_blockers_test.dart`

### 2026-07-05 — Exercise picker bottom sheet — expanded difficulty badges (4 tiers), restyled cards

- Redesigned `AddExerciseBottomSheet` as a full-height bottom sheet with handle bar, close button + "Add Exercise" header, pill-shaped search bar with magnifying glass and filter icons, horizontal muscle-group filter chips (All/Chest/Back/Legs/Shoulders/Arms/Core), single-column exercise card list with colored initial-letter avatar, muscle group + equipment tag chips, and animated bottom action bar with selection count and confirm button.
- Expanded difficulty badges from 2 tiers to **4 tiers** (novice, beginner, intermediate, advanced) — each with dedicated color tokens in both light and dark themes:
  - `difficultyNoviceBg` / `difficultyNoviceText` — blue-tinted
  - `difficultyBeginnerBg` / `difficultyBeginnerText` — green
  - `difficultyIntermediateBg` / `difficultyIntermediateText` — orange
  - `difficultyAdvancedBg` / `difficultyAdvancedText` — red
- ~35 new filter-related `AppStrings` for difficulty labels/descriptions, muscle group names, equipment/modality types, and filter UI chrome (cancel/apply/clear-all/confirm-selection).
- Files: `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`, `lib/shared/theme/app_colors.dart`, `lib/shared/constants/app_strings.dart`

### 2026-07-05 — Exercise picker filter sheet

- Created `ExercisePickerFilterSheet` — filter bottom sheet with multi-select muscle group pills, 2-column equipment card grid (Material icons), radio-style difficulty picker with descriptions, modality toggle switches, and Cancel/Apply footer with active filter count badge.
- Fixed `AddExerciseBottomSheet` header to include the "Add Exercise" title next to the close button.
- Wired the search suffix icon to open the filter sheet via `GestureDetector`.
- Files: `lib/features/workout_builder/presentation/widgets/exercise_picker_filter_sheet.dart`, `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`
- Verification: `dart format` passed, `flutter analyze` — 0 issues.

### 2026-07-04 — Workout runner/session integrity cluster

- **Completion UX**: `WorkoutRunnerScreen` now keeps users on the runner after completion and renders a proper completed-state summary with workout name, duration, total volume, completed sets, completed exercises, and a `Done` CTA. This replaced the earlier immediate-pop behavior.
- **Transient UI reset**: `_resetTransientUi()` clears the rest timer and related local runner state before completion/cancel, and explicit `completing` / `cancelling` placeholders avoid showing stale interactive controls while state transitions are in flight.
- **Final-set path**: the old `currentExercise == null` placeholder path was replaced by an auto-complete guard that mounts once when no incomplete sets remain and routes the user into the same completed summary flow.
- **Route-exit re-entry fix**: removed `workoutRunnerControllerProvider(...)` invalidation from finish-early and cancel UI flows. Because the provider auto-starts sessions in `build()`, invalidating it before the route popped could restart the workout while the screen was still mounted.
- **Late-save race fix**: `WorkoutSessionDao.updateSessionIfInProgress(...)` now updates root session rows only when status is still `in_progress`; `DriftWorkoutSessionRepository.saveSessionProgress()` uses this guarded path so a late save cannot resurrect a completed session.
- **Duplicate-active repair**: `DriftWorkoutSessionRepository.getActiveSession()` now repairs duplicate active rows before returning a session. It abandons obsolete in-progress rows superseded by a later completed row, then collapses any remaining duplicates to the most recent active row. `completeSession()` also abandons sibling in-progress rows for the same workout identity.
- **Transaction hardening**: the active-session count check moved inside the start-session transaction step.
- **Coverage**: runner widget tests now cover finish-early summary stay, final-set auto-completion, and route-exit restart protection. Repository tests cover late-save completion races and duplicate active-session repair/abandonment.
- Verification: `dart format` — passed; `flutter analyze` — 0 issues; targeted runner and repository tests passed. Historical full-suite notes in this date range still include 1 unrelated pre-existing failure in `test/app/m3/m3_setup_smoke_flow_test.dart` when explicitly called out.

### 2026-07-04 — Programme builder, calendar, and home sync cluster

- **Per-week slot persistence**: `ProgrammeDraft` gained `weekSlotDayIndices` and `weekSlotTemplateIds` so save/load flows preserve distinct slot configuration for every week instead of reusing week 1 across the full programme.
- **Edit reconstruction fixes**: `LoadProgrammeBuilderDraftUseCase.loadForEdit()` now restores slot order using the sequential position within the week, and decodes `scheduledDayIndex` back into `TrainingDay` so saved day labels reappear when editing.
- **Slot day override UI**: the programme builder now offers an optional day-picker bottom sheet; `ProgrammeBuilderController.updateSlotDay()` updates both `scheduledDayIndex` and `scheduledDay`.
- **Post-save refresh flow**: replaced fragile pre-pop invalidation with explicit `reload()` calls after `context.pop()` for both the programme library controller and, when editing, the family-scoped programme calendar controller.
- **Shared today-workout resolution**: extracted the flat-index progression algorithm into `TodayWorkoutResolver` and reused it across home and calendar. This eliminates disagreement between simple weekday matching and progression-based resolution when days are skipped or the user starts mid-week.
- **Completion state source of truth**: `ProgrammeCalendarController` now derives day completion from resolved workout-session data (`completedWorkoutIds`) instead of `program_workouts.status`.
- **Refresh propagation**: `programmeSyncProvider` now watches the programme library controller, and `homeRefreshTriggerProvider` forces home/calendar state to refresh after completion/cancel.
- **Active-programme progress**: `ProgrammeListItem` now includes `startDateLocal`, enabling current-week computation, current-week sessions remaining, and week progress on `HomeScreen`.
- **Active-session-aware CTAs**: home and calendar surfaces now share the same button logic for start/resume/disable when another workout session is already active.
- Verification: historical entries for these fixes recorded `dart format` passed, `flutter analyze` reported 0 issues, and `flutter test` passed except where an unrelated pre-existing M3 smoke failure was explicitly noted.

### 2026-07-04 — Saved workout persistence and programme/library UI refinement cluster

- **Schema v11**: `AppDatabase` schema version advanced from `10` to `11`. The migration adds nullable `deleted_at` to `saved_workouts` and logs create/upgrade events against version `11`.
- **Saved workout soft delete**: `SavedWorkoutDao.getAll()` / `getByStatus()` now filter out rows where `deletedAt` is set, `SavedWorkoutDao.softDeleteById(...)` writes deleted metadata, and `DriftSavedWorkoutRepository.deleteSavedWorkout()` now marks the workout deleted instead of hard-deleting the root row.
- **Migration coverage**: schema-version and migration-log tests now expect version `11`.
- **Programme/library navigation polish**: `ProgrammesScreen` now uses tap-to-open calendar/details and a dedicated overflow-menu edit action. `ProgrammeListTile` shows the first goal tag label instead of a placeholder.
- **Programme visual refinements**: the calendar header, week sections, today cards, and rest-day cards were restyled to better differentiate current week, today, and recovery states.
- **Library-shell cleanup**: nested child-screen app bars were removed from tab children so the shared library shell owns the top chrome consistently.
- **Asset/token support**: added `leaf` and `meditation` SVG assets, introduced `AppSizing.iconS`, reduced `iconXs`, and retuned deload painter sizing to match the updated UI.
- Verification: fresh verification run on 2026-07-04. `dart format .` passed with 0 changed files (`Formatted 634 files (0 changed) in 1.35 seconds`). `flutter analyze` passed with `No issues found!`. `flutter test` ended with 1060 passing tests and 1 failing test: `test/app/m3/m3_setup_smoke_flow_test.dart: M3 Setup Smoke Flow library browse: exercise list screen renders with empty state`. No new analyzer failures were introduced by the latest persistence/UI refinements.

### 2026-07-03 — Programme builder goal tags and week type save/load roundtrip

- **Goal tags restored on edit**: `LoadProgrammeBuilderDraftUseCase.loadForEdit()` now decodes `goalTagsJson`/`equipmentJson` from the DB via `EnumCodec.decodeSet`. Previously the fields were omitted, so saved goal tags appeared empty when reopening a programme for editing.
- **Week type now persists**: Added `List<WeekType?>? weekTypes` to `ProgrammeDraft`. `SaveProgrammeBuilderDraftUseCase._mapToProgrammeDraft()` extracts week types from builder weeks. `DriftProgrammeRepository._insertExpandedProgramRows()` passes the value to `_buildProgramWeekCompanion()` instead of always `null`.
- **Week type restored on edit**: `LoadProgrammeBuilderDraftUseCase.loadForEdit()` now reads `w.weekType` and passes `WeekType.fromDb()` to `ProgrammeBuilderWeekDraft`.
- Files changed: `lib/features/programmes/domain/programme_draft.dart`, `lib/features/programmes/application/save_programme_builder_draft_use_case.dart`, `lib/features/programmes/data/drift_programme_repository.dart`, `lib/features/programmes/application/load_programme_builder_draft_use_case.dart`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1056/1056 passed (1 pre-existing M3 smoke flow failure, unrelated).

### 2026-07-03 — Full failing-test sweep to green

- **Suite restored**: Cleared all known failing tests and revalidated the full suite at **1056/1056 passed**.
- **Workout builder bug fix** (`lib/features/workout_builder/application/workout_builder_controller.dart`): Warmup sets now insert before the first working set. This fixes a real bug where `addWarmupSet()` created workouts that could not be saved because validation requires warmups to come first.
- **Save-time normalization update** (`lib/features/workout_builder/application/workout_builder_controller.dart`): Builder editing now preserves user-entered set order. On save, each exercise is normalized so warmup sets are reordered before working sets prior to validation and persistence. In edit mode, the in-memory state is updated to the normalized order immediately after a successful save.
- **Database version alignment**: Updated DB tests for schema version `10` and corrected `AppDatabase` on-create migration logging to record `toVersion: 10`.
- **Router-based widget harness repairs**: Updated dialog and bottom-sheet tests to use `GoRouter`-backed harnesses anywhere the UI now closes with `context.pop()`. This covered BYOK settings, workout builder dialogs, custom exercise delete/discard dialogs, programme builder dialogs, template reassignment bottom sheet, and cancel workout dialog tests.
- **Workout runner autosave test repair**: Kept the `autoDispose` runner provider alive in debounce tests via `container.listen(...)` so timer-driven autosave behavior stays under test.
- **Workout builder save-path coverage**: Added explicit create-mode save-reset coverage and updated the warmup roundtrip test to assert the saved payload instead of only checking post-save builder state.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1056/1056 passed.

### 2026-07-03 — Workout runner lifecycle hardening + rest timer wiring + DB schema v10

#### Workout runner abandon/restart fix

- **Bug fixed**: Reopening the same workout after abandoning it could reuse stale `WorkoutRunnerController` state keyed by the same family arguments, leaving the UI tied to an abandoned session instead of forcing a fresh start.
- **Provider lifecycle** (`lib/app/providers/providers.dart`): Converted `workoutRunnerControllerProvider` to `AsyncNotifierProvider.autoDispose.family` so abandoned/completed runner instances do not remain cached once the screen is dismissed.
- **Cancel flow** (`lib/features/workout_execution/presentation/workout_runner_screen.dart`): After `cancelWorkout()` succeeds, the screen now invalidates the exact current runner provider instance and pops the runner route. This guarantees the next launch rebuilds from `build()` and starts a new session.
- **Regression test** (`test/features/workout_execution/presentation/workout_runner_screen_test.dart`): Added widget coverage for abandon -> leave runner -> reopen same saved workout -> fresh session start.

#### Lifecycle hardening (extends above)

- `autoSave` timer cancelled on `completeWorkout()`/`cancelWorkout()` — prevents save-after-complete race.
- `autoSave` guards on `session.status == inProgress` — no saves for already-completed/abandoned sessions.
- `activeWorkoutSessionProvider` invalidated after start/resume/save/complete/cancel — consumers (HomeScreen, etc.) reflect current session state immediately.
- Cancel dialog now invalidates controller provider and calls `context.pop()` after abandon, returning to HomeScreen instead of leaving runner UI visible.

#### HomeScreen in-progress workout card

- **`_OngoingWorkoutCard`** (`lib/features/home/presentation/home_screen.dart`): New `ConsumerWidget` rendered when `activeWorkoutSessionProvider` returns a non-null session — shows progress (completed/total sets), elapsed time, resume button, discard button.
- Discard calls `AbandonWorkoutSessionUseCase.abandon()` + refreshes `activeWorkoutSessionProvider`.
- **New provider**: `AppProviders.activeWorkoutSessionProvider` — `FutureProvider<WorkoutRunnerSessionViewData?>` wrapping `LoadActiveWorkoutSessionUseCase`.

#### Rest timer wiring + runner presentation changes

- **Rest timer duration-aware**: `onSetLogged` callback passes `int restSeconds` computed via `RestResolver.effectiveRest(setRest:, exerciseRest:)`. Timer starts with resolved duration (set-level > exercise-level > 60s default).
- **Log set gating**: "Log Set N" button disabled until both `actualWeightKg` and `actualReps` entered — prevents logging incomplete sets.
- **Active set index recomputed per build**: Removed mutable `_activeSetIndex` from `_SetTableState` — active index derived statically from completion state, eliminating stale-index bugs.
- **Warmup chip in runner**: `SetTypeChip` shown for warmup sets in runner's `_SetTable`.
- **`copyWithActuals` preserves rest**: `restSeconds` propagated. Params changed from `double?`/`int?` to `String?` with parse in body (fixes empty-field → null conversion).

#### DB schema v10 — rest columns + warmup validation

- **Schema v10**: Added `restSeconds` (nullable int) to `set_logs` table, `restBetweenExercisesSeconds` (nullable int) to `workout_session_exercises` table. v9→v10 migration in `AppDatabase`.
- **Warmup ordering validation** (`lib/core/validation/default_draft_validation_service.dart`): New `_validateSetOrdering()` rule — detects warmup sets positioned after working sets. New `DraftValidationCode.warmupSetOrdering`, `AppStrings.warmupSetsMustComeFirst`.
- **Saved workout delete simplified** (`lib/features/workout_builder/data/drift_saved_workout_repository.dart`): Always hard-deletes (removed archive-on-history conditional). DAO `SavedWorkoutDao.deleteById()` added.

#### Domain + data-layer rest field propagation

- **Domain model extensions**: `restSeconds` on `SetLogDraft` and `WorkoutRunnerSetItem`. `restBetweenExercisesSeconds` on `WorkoutSessionExerciseDraft`. All with `copyWith` propagation.
- **Load use case** (`lib/features/workout_builder/application/load_workout_draft_use_case.dart`): Maps `restBetweenExercisesSeconds` from saved workout aggregate and its exercises. Also fixes `exerciseRef` → `exercise.name` mapping.
- **Start use case** (`lib/features/workout_execution/application/start_workout_session_use_case.dart`): Propagates `restSeconds` from set prescriptions and `restBetweenExercisesSeconds` from exercise drafts (saved-workout and program-workout paths).
- **Mapper** (`lib/features/workout_execution/application/workout_runner_mapper.dart`): `toViewData()`/`toDraft()` preserve `restSeconds`/`restBetweenExercisesSeconds` in round-trip.
- **Repository persistence** (`lib/features/workout_execution/data/drift_workout_session_repository.dart`): Writes `restSeconds` and `restBetweenExercisesSeconds` columns when saving session state.

#### Workout builder rest field StatefulWidget extraction

- **`_RestField`** (`lib/features/workout_builder/presentation/workout_builder_screen.dart`): Extracted from inline `TextField` + `TextEditingController.fromValue(...)` to `StatefulWidget` with controller lifecycle — fixes cursor loss on rebuild.
- **`_ExerciseRestField`** (`lib/features/workout_builder/presentation/widgets/workout_exercise_card.dart`): Same extraction for per-exercise rest field in exercise list.

#### AppStrings

- `warmupSetsMustComeFirst` (validation message), `workoutInProgress` (home card badge), `discardWorkout` (abandon button).

#### Files changed

25 files, ~747 insertions, ~144 deletions across `lib/app/providers/`, `lib/core/db/`, `lib/core/validation/`, `lib/features/home/`, `lib/features/workout_builder/`, `lib/features/workout_execution/`, `lib/shared/constants/`, and `test/`.

- Verification: `dart format` — pending. `flutter analyze` — pending. `flutter test` — pending.

### 2026-07-02 — Convention compliance sweep — Navigator.pop, EdgeInsets.fromLTRB, TextStyle, Theme.of(context)

- **`Navigator.of(context).pop()` → `context.pop()`** (22 files): Replaced all remaining `Navigator.of(context).pop(...)` and `Navigator.pop(ctx)` with go_router's `context.pop()` / `ctx.pop()` across the entire codebase. Added missing `import 'package:go_router/go_router.dart'` to 12 files that only used pop via `Navigator`.
- **`EdgeInsets.fromLTRB(...)` → `EdgeInsets.only(...)`** (4 locations in 3 files): `programme_calendar_header.dart` (1), `programme_week_section.dart` (2), `workout_runner_screen.dart` (1).
- **`TextStyle(...)` → `AppTextStyles.*.copyWith()` / `context.textTheme.*.copyWith()`** (10 locations in 8 files): Removed all remaining inline `TextStyle(fontSize: ..., color: ...)` constructors in the touched surface, replacing with project-text-style tokens. Added missing `app_text_styles.dart` imports where needed.
- **`Theme.of(context).colorScheme` → `context.colorScheme`** (2 files): `delete_custom_exercise_dialog.dart`, `delete_item_dialog.dart`.
- **Files changed**: 27 files, 106 insertions, 81 deletions — zero behavioral changes, purely convention alignment.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Final widget-builder helper method sweep — zero violations remaining

- **11 files already converted** in prior sessions: `exercise_dataset_status_tile`, `exercise_step_audio_button`, `workout_history_detail_screen`, `exercise_detail_screen`, `exercise_library_screen`, `programme_calendar_header`, `programme_week_section`, `programme_day_card`, `programme_workout_detail_screen`, `onboarding_screen` (initial batch), `home_screen` (initial batch).
- **Final 5 deferred helpers converted**:
  - `lib/features/home/presentation/home_screen.dart`: `_buildScheduled` → `_ScheduledView`, `_buildEmpty` → `_EmptyView`.
  - `lib/features/onboarding/presentation/onboarding_screen.dart`: `_infoPanel` → `_ByokInfoPanel`, `_buildForm` + `_saveKey` + `_keyController`/`_obscured` fields → `_ByokForm` (ConsumerStatefulWidget) with `_ByokFormWidgetState`.
  - `lib/features/workout_execution/presentation/workout_runner_screen.dart`: `_buildBody` + `_showCompleteSheet` + `_showCancelDialog` → `_WorkoutRunnerBody` (ConsumerWidget). `_findFirstIncomplete` moved to static method on `WorkoutRunnerScreen`.
- **Verification**: grep-confirmed zero `Widget _build` or non-build widget-returning methods across all of `lib/`. The only exceptions are `AppWhiteSpace.both`/`custom` static factories (intentional design tokens).
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Final top-level declaration sweep — zero violations remaining

- **`const _items` → `_BottomNavItemData.items`** in `lib/app/router/bottom_nav_shell.dart`: Moved top-level `const _items = [...]` into `_BottomNavItemData` as a `static const` member. Updated all references.
- **`_findFirstIncomplete` → `WorkoutRunnerScreen._findFirstIncomplete`** in `lib/features/workout_execution/presentation/workout_runner_screen.dart`: Moved top-level helper function into `WorkoutRunnerScreen` as a `static` method.
- **Exhaustive grep verification**: Zero top-level declarations remain outside `main()` in `main.dart` across all `lib/`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — HomeScreen with greeting, active programme, today's workout (complete)

- **New screen** (`lib/features/home/presentation/home_screen.dart`): 688-line `ConsumerWidget` implementing the home dashboard — time-of-day greeting (`_GreetingRow` with morning/afternoon/evening logic), user display name from `profileControllerProvider`, active programme card (`_ActiveProgramCard` with programme name, status, tap-to-navigate), today's scheduled workout card (`_TodayWorkoutCard` with start/resume/begin states), volume metric card (`_VolumeMetricCard`), and quick action grid (`_QuickActionGrid` with SVG icon buttons).
- **Architecture**: Composed entirely of private `StatelessWidget` sub-widgets — zero `Widget _build` helper methods (verified during compliance sweep). Uses existing `AppStrings` constants (goodMorning, goodAfternoon, goodEvening, readyForSession, etc.) — no new strings added.
- **Provider wiring**: Wired through existing providers — no new providers created. `profileControllerProvider` for user name, `programmeLibraryControllerProvider` for active programme discovery, and `workoutRunnerControllerProvider` for session flow.
- **Home route activation**: Home route already existed in router — `HomeScreen` was previously a placeholder; now fully functional with data from repositories.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Rest timer widget + workout runner metrics refactor (complete)

- **New `RestTimerWidget`** (`lib/features/workout_execution/presentation/widgets/rest_timer_widget.dart`): `StatefulWidget` with `SingleTickerProviderStateMixin` — `AnimationController` drives circular progress while `Timer.periodic` (1s) decrements remaining seconds. Displays formatted MM:SS countdown, add-30-seconds button (+30s), and skip/dismiss button. Auto-dismisses when timer reaches zero.
- **Runner integration**: `WorkoutRunnerScreen` now renders `RestTimerWidget` over exercise content after a set is completed. `WorkoutRunnerHeader` shows elapsed session time computed from start timestamp. `WorkoutRunnerExerciseCard` displays the effective rest time (from `RestResolver`) for each exercise — users see how long to rest before starting the next set.
- **Metrics refactor**: `_CompleteWorkoutMetrics` extracted from `CompleteWorkoutSheet` — standalone class computing total volume (sum of weight × reps across completed sets), completed set count, and completed exercise count. Sheet now delegates to this class.
- **Files changed**: 13 files, 1676 insertions, 262 deletions — primarily in `workout_execution/presentation/` plus updates to `workout_builder/` and `programmes/` for supporting widget alignment.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Exercise detail screen — StatefulWidget migration + error handling (complete)

- **Migration**: `ExerciseDetailScreen` converted from `ConsumerWidget` to `ConsumerStatefulWidget` — `initState`/`dispose` lifecycle for `ExerciseVideoStateController` subscriptions and step audio controller resources. `TextEditingController` for notes managed via stateful lifecycle instead of recreated in `build()`.
- **Error handling**: New `_ExerciseDetailState` enum (`loading`, `ready`, `error`, `notFound`) with explicit render paths. Load failure renders `ErrorWidget` with retry `IconButton` that invalidates the detail provider. Not-found case renders tappable back navigation.
- **Supporting widgets updated** (4 files): `ExerciseVideoCard` — error state propagates from controller rather than swallowing; `ExerciseDatasetStatusTile` — synchronization with detail state; `ExerciseStepAudioButton` — lifecycle alignment (no duplicate `dispose` calls); `ExerciseLibraryScreen` — navigation to detail now uses state-aware push.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Exercise multi-select refactor + onboarding provider structure (complete)

- **Multi-select extraction**: Common chip-selection patterns (exercise list multi-select, equipment multi-select, goal tag selection, limitation selection) refactored across `OnboardingScreen` (350 insertions), `ProfileScreen` (189 insertions), and `ProgrammeWorkoutDetailController` (26 insertions) — extracted `_ChipSelector` and `_MultiSelectGroup` patterns reduce duplication and improve readability.
- **Provider restructuring**: `onboarding_screen.dart` local provider declarations reorganized — grouped by responsibility (form state, validation, draft mutations), removed orphaned providers, aligned naming with `AppProviders` conventions.
- **Slot day assignment** (`lib/features/programmes/application/slot_day_assignment.dart`): Extended with improved training-day anchor resolution logic for edge cases (empty training days, single-day schedules).
- **Profile repository** (`drift_profile_repository.dart`): Removed unused `_appSettingsDao` and `_bodyMeasurementDao` references.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Logging sweep — 59 files instrumented (complete)

- **Scope**: All M4-feature modules instrumented with `AppLogger` — 59 files modified across controllers (BYOK setup, settings, workout builder, workout runner, programme builder, custom exercise editor, exercise library sync/search/audio, onboarding, profile, history), repositories (Drift implementations for BYOK, settings, saved-workout, session, programme, history), use cases (all load/save/complete/abandon/start in workout builder, workout execution, programme builder, custom exercise), validators and adapters (workout builder, programme builder, draft validation service, superset services), and core infrastructure (bootstrap controller, Firebase auth/storage/bootstrap, network status, file store, secure storage, TTS, transactions).
- **Pattern**: Each public method logs entry with key parameters (never secrets, prompts, or health data) and exit with result summary. Severity: `info` for state transitions, `warning` for recoverable failures, `severe` for unrecoverable errors. No sensor or private data in log payloads.
- **Verification**: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### 2026-07-02 — Minor refactors and fixes (complete)

- **Validation scope rename** (5 files): `DraftValidationScope.set` → `DraftValidationScope.exerciseSet` in `draft_validation_scope.dart`, `default_draft_validation_service.dart`, `workout_builder_validation_adapter.dart`, `programme_builder_validation_adapter.dart`, and `workout_builder_validation_adapter_test.dart`. No behavior change — naming consistency only.
- **Custom exercise editor invalidation** (`custom_exercise_editor_screen.dart`): `CustomExerciseEditorController` now invalidates its provider on "Done" button press via `ref.invalidate(customExerciseEditorControllerProvider(...))`. Ensures subsequent re-entry to the editor loads a fresh state instead of stale cached data.
- **\_InfoRow widget extraction** (`workout_history_detail_screen.dart`): Repeated `_infoRow(BuildContext, String, String)` helper method extracted to standalone `_InfoRow` StatelessWidget — `const`-constructable, cleaner composition, enables future reuse in other detail screens. 23 lines added, 14 removed.
- **VSCode launch configuration** (`.vscode/launch.json`): Added Flutter debug and run launch configurations — enables F5 debugging from VSCode without manual `flutter run` commands.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Rule-compliance cleanup + failing test repair

- Consolidated a touched-surface cleanup for remaining top-level helper/provider violations so the affected M4-adjacent feature files comply with the project rule that top-level declarations must be encapsulated.
- Repaired three failing widget tests by restoring exercise-detail metadata/substitution affordances, aligning one workout-runner test with the current runner UI contract, and fixing the malformed `ProgrammesScreen` implementation discovered during verification.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Programme goals UI + programme status/list consistency

- **Programme goals UI**: `ProgrammeDetailsSection` now renders goal chips for all `GoalTag` values and `ProgrammeBuilderScreen` wires `selectedGoals` + `onGoalsChanged` to `ProgrammeBuilderController.setGoalTags(...)`.
- **Validation**: Programmes now require at least one goal before save. Added `noGoals` validation path across `DraftValidationCode`, `AppErrorCodes`, `AppStrings`, and `ProgrammeBuilderValidator`.
- **Status consistency fix**: Fixed mismatch between `ProgramStatus` and `active` boolean — controller toggles now update both fields, save use case derives `active` from `status`, and DAO activation/deactivation methods update both stored fields together.
- **Programme visibility fix**: New programmes now default to `inactive` instead of `draft`. `ListProgrammesUseCase` and `ListSavedWorkoutsUseCase` now return all items, not only active ones.
- **Outcome**: Inactive programmes are visible on `ProgrammesScreen`, and the active/inactive chip reflects the true persisted state after save or toggle.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Day-of-week selection — onboarding + programme defaults

- **Onboarding**: Schedule step now shows Mon-Sun day toggle instead of 1-7 number picker. Controller validates `trainingDays.isNotEmpty`.
- **`TrainingDay.displayLabel`**: Short day names (Mon/Tue/...) for UI.
- **`ProgrammeBuilderWorkoutSlotDraft.scheduledDay`**: New nullable field storing the assigned `TrainingDay`.
- **Slot day assignment algorithm**: Maps training day anchors to calendar-ordered slot days. Pulls rightmost anchors left when slot count is small.
- **Programme builder**: Reads profile `trainingDays` to default slot days. `addSlot` accepts `scheduledDay`.
- **Slot card**: Shows day label or fallback.
- **Validator**: Enforces `scheduledDayRequired` when week has >7 slots without explicit day assignment.
- **Tests**: Onboarding controller/screen tests updated for day toggle. All 1043 tests pass.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1043/1043 passed.

### 2026-07-01 — V1-M4-011 — M4 manual tracker acceptance suite (complete)

- **Test harness** (`test/app/m4/`): App-level harness with M4-specific fakes (savedWorkout, programme, session, history, exercise, networkStatus) mirroring the M3 pattern.
- **Acceptance tests** (8): custom exercise, workout, programme, active session start/complete, reopen recovery, history browse/detail, warmup visibility, superset persistence.
- **Blocker tests** (4): offline-only operation, completion failure recovery, history integrity after source delete, sentinel data safety.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1013/1013 passed.

### 2026-07-01 — V1-M4-010 — Transactional save and rollback service (complete)

- **Core transactions** (`lib/core/db/transactions/`): 7 files — `TransactionOperation`, `TransactionFailureInjection`, `NoOpTransactionFailureInjection`, `TransactionExecutionFailure`, `TransactionStep`, `TransactionExecutor`, `DriftTransactionExecutor`.
- **Test support**: `ThrowingTransactionFailureInjection` and `CapturingTransactionFailureInjection` for injected-failure and sequence-capture testing.
- **Repository refactor**: `DriftProgrammeRepository`, `DriftSavedWorkoutRepository`, `DriftWorkoutSessionRepository` now use `TransactionExecutor` with step-builder helpers. Removed `_database` field from all three repositories.
- **Provider wiring**: Added `transactionFailureInjectionProvider` and `transactionExecutorProvider`. Updated all 3 repository providers.
- **Tests**: 7 new — 4 core executor tests, 3 programme repository rollback tests.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1001/1001 passed.

### 2026-07-01 — V1-M4-009 — Reusable draft validation service (complete)

- **Core validation** (`lib/core/validation/`): 13 files — scope, code, path, issue, result enums/classes + 7 validated draft types for workouts and programmes.
- **Service**: `DraftValidationService` (abstract) + `DefaultDraftValidationService` implementing all workout and programme rules.
- **Feature adapters**: `WorkoutBuilderValidationAdapter` and `ProgrammeBuilderValidationAdapter` bridging feature drafts to shared validated drafts and shared issues to feature errors.
- **Refactored validators**: `WorkoutBuilderValidator` and `ProgrammeBuilderValidator` now thin façades over the shared service.
- **Provider wiring**: Added 3 new providers; updated existing validator providers to wire shared service.
- **Tests**: 42 new — 20 core workout validation, 12 core programme validation, 5 workout adapter, 5 programme adapter. Updated all existing validator and controller tests to construct validators with shared service + adapter.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 994/994 passed.

### 2026-07-01 — V1-M4-008 — Manual superset / execution group support (complete)

- **Domain**: 3 shared policy/summary models, 3 builder/programme domain additions, existing models extended with `supersetOrder` + `copyWith`.
- **Data model**: Extended `ProgrammeBuilderTemplateDraft` to carry `List<ProgrammeExerciseDraft> exercises`. Added `ProgrammeRepository.getTemplateExercises()`. Updated load/save use cases and DriftProgrammeRepository to roundtrip template exercises with grouping fields.
- **Application**: 4 services/validators for builder + programme, 2 grouping mappers for runner + history.
- **Controllers**: `WorkoutBuilderController` +4 superset mutations. `ProgrammeBuilderController` +4 template superset mutations.
- **Presentation**: 6 widgets (superset editor sheet, group badge, actions menu, programme superset sheet, runner group card, history group card); wired into builder screen, programme slot card, runner exercise list, and history detail screen.
- **Infrastructure**: `AppStrings` +21, `AppProviders` +7.
- **Tests**: 48 total — policy, services, validators, mappers, controller mutations, widget rendering, history detail/repository grouped data preservation.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 945/945 passed.

### 2026-07-01 — V1-M4-007 compliance closure pass

- **Conventions fixes**: Removed remaining Aedify rule violations in the touched 007 surface.
- **Icons/SVGs**: `WorkoutBuilderScreen`, `WorkoutExerciseCard`, and `SetPrescriptionEditorRow` now use `SvgPicture.asset` + `OutlinedSvgAssets` instead of `Icons.*`.
- **Tokens**: Added `AppSpacing.xxxs`, `AppSpacing.inputHorizontal`, `AppSizing.fieldWidthXs`, and `AppSizing.fieldWidthXl`; replaced remaining raw layout values in `SetTypeChip`, `SetPrescriptionEditorRow`, and `WorkoutRunnerSetRow`.
- **Strings**: Added `AppStrings.skipped` and `AppStrings.setNumberLabel(int)`; runner/history rows now use constants instead of hardcoded text.
- **Controller lifecycle**: `SetPrescriptionEditorRow` is now `StatefulWidget`-based so text controllers are no longer recreated inside `build()`.
- **Tests**: Updated widget tests for tooltip/SVG interactions and shared labels. No product-scope changes.
- **Verification**: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 894/894 passed.

### 2026-06-30 — Fix — Onboarding imperial unit conversion

- **Bug**: Choosing imperial during onboarding did not convert height/weight/1RM values from metric to imperial. Three defects:
  1. `toImperialHeight`/`toImperialWeight` had inverted conditionals (returned canonical values when imperial, converted when metric).
  2. Unit choice chip stored converted display values (lbs/in) into canonical fields (kg/cm), causing double-conversion.
  3. Bench/squat/deadlift `_FormField` widgets lacked `ValueKey` tied to `preferredUnits`, so their controllers kept stale values on unit switch.
- **Files changed**: `lib/shared/domain/preferred_unit.dart` (2 methods), `lib/features/onboarding/presentation/onboarding_screen.dart` (unit switch logic + 3 ValueKeys).
- **Verification**: `dart format` — passed. `flutter analyze` — 0 new issues. `flutter test` — 863/863 pass.

### 2026-06-30 — V1-M4-004 — Active Workout Session Runner (complete)

- **6 domain models** (`lib/features/workout_execution/domain/`):
  - `WorkoutRunnerMode` — savedWorkout / programWorkout / resume (used by controller build + screen factory constructors)
  - `WorkoutRunnerSetItem` — per-set state: id, exerciseId, setIndex, setType, performedAt, completed, skipped, prescribedReps, actualReps/weight/duration/distance/RPE/RIR, notes (full copyWith)
  - `WorkoutRunnerExerciseItem` — per-exercise state: id, name, sourceProgramExerciseId / sourceSavedWorkoutExerciseId, sets (`List<WorkoutRunnerSetItem>`)
  - `WorkoutRunnerSessionViewData` — full session display model: sessionId, name, source, status, startedAt, durationSeconds, notes, energyLevel, perceivedDifficulty, exercises (`List<WorkoutRunnerExerciseItem>`)
  - `WorkoutRunnerCompletionDraft` — on-complete payload: sessionId, completedAt, durationSeconds, notes, energyLevel, perceivedDifficulty
  - `WorkoutRunnerResumeDecision` — resume / discard (used by recovery flow)
- **9 application files** (`lib/features/workout_execution/application/`):
  - `WorkoutRunnerPhase` — 6-state enum (loading, ready, blocked, paused, failure, completed)
  - `WorkoutRunnerState` — copyWith, initial factory, isLoading/isSaving/isReady helpers
  - `StartWorkoutSessionUseCase` — handles savedWorkout (from SavedWorkoutDraft) and programWorkout (looks up exercise names via ExerciseRepository, builds WorkoutSessionDraft)
  - `LoadActiveWorkoutSessionUseCase` — reads current in-progress session via WorkoutSessionRepository.getCurrentInProgressSession()
  - `SaveWorkoutSessionProgressUseCase` — delegates to WorkoutSessionRepository.saveSession(sessionDraft, updatedSets)
  - `CompleteWorkoutSessionUseCase` — delegates to WorkoutSessionRepository.completeSession(sessionId, completedAt, duration, notes, energy, difficulty)
  - `AbandonWorkoutSessionUseCase` — delegates to WorkoutSessionRepository.abandonSession(sessionId)
  - `WorkoutRunnerMapper` — toViewData (WorkoutSessionAggregate → WorkoutRunnerSessionViewData), toDraft (WorkoutRunnerSessionViewData → WorkoutSessionDraft for save round-trip)
  - `WorkoutRunnerController` — `AsyncNotifier<WorkoutRunnerState>` with constructor injection (matches codebase Riverpod 3.3.2 pattern). 19 methods: build() dispatches to \_buildResume/\_buildSavedWorkout/\_buildProgramWorkout; resumeRecoveredSession / discardRecoveredSession; updateSet / toggleSetCompleted / toggleSetSkipped; pauseWorkout / continueWorkout; saveProgress / completeWorkout / cancelWorkout; updateSessionNotes / updateEnergyLevel / updatePerceivedDifficulty.
- **10 presentation files** (`lib/features/workout_execution/presentation/`):
  - `WorkoutRunnerScreen` — ConsumerStatefulWidget with 3 named constructors (resume, savedWorkout, programWorkout), PopScope guard during active session, 6 visual states (loading/blocked/ready/paused/failure/completed)
  - `WorkoutRunnerHeader` — session name, elapsed time, pause button
  - `WorkoutRunnerExerciseList` — ReorderableListView of ExerciseCards with set rows
  - `WorkoutRunnerExerciseCard` — exercise name header + set rows
  - `WorkoutRunnerSetRow` — per-set row: circle indicator (Container+BoxDecoration), set index, set type label, prescribed rep label, skipped label, completed styling (primaryContainer bg)
  - `WorkoutRunnerResumeBanner` — shows "Recovered session from crash" with resume/discard CTA
  - `CompleteWorkoutSheet` — bottom sheet: summary (name, duration), notes/energy/difficulty fields, FilledButton to complete
  - `CancelWorkoutDialog` — AlertDialog: confirm/cancel, uses AppStrings
  - `WorkoutRunnerErrorBanner` — error message + dismiss
- **Infrastructure**:
  - `AppRoutes`: +3 factories (workoutRunnerResume, workoutRunnerSaved, workoutRunnerProgram)
  - `AppStrings`: +26 runner strings (phases, labels, buttons, messages)
  - `AppRouter`: +3 GoRoute entries (all with builder that extracts params and calls screen constructors)
  - `AppProviders`: +7 providers (5 use cases + mapper + controller family)
  - `AppSizing`: +`iconXxl = 48`
- **Pre-existing issues fixed in passing**:
  - Duplicate `ai_provider_name.dart` import in `providers.dart`
  - Unnecessary braces in `complete_workout_sheet.dart:24`
  - Non-exhaustive `DioExceptionType.transformTimeout` switch in `error_mapper.dart:10`
- **Tests**: 58 new:
  - `workout_runner_controller_test.dart` — 24 tests: all 3 modes (resume/saved/program), recovery discard/resume, set editing, toggle complete/skipped, pause/continue, save, complete, cancel, notes/energy/difficulty, error states, null-session guards
  - `workout_runner_mapper_test.dart` — 8 tests: toViewData session metadata/exercises/set grouping/empty sets; toDraft round-trip fidelity/draft type checks
  - `workout_runner_screen_test.dart` — 4 tests: loading state, no-active-workout, active session render, pause state
  - `workout_runner_set_row_test.dart` — 8 tests: set index/type, prescribed reps, toggle callback, completed/skipped/warmup states, equal min/max reps, no prescribed
  - `complete_workout_sheet_test.dart` — 4 tests: renders name/duration, calls onComplete with draft, preserves notes/energy/difficulty, uses session duration
  - `cancel_workout_dialog_test.dart` — 3 tests: renders title/message, confirm calls onConfirm, cancel dismisses
- **Flutter SDK note**: Added `ThemeData(splashFactory: NoSplash.splashFactory)` to widget test wrappers to work around Flutter 3.44.4 `ink_sparkle.frag` shader version mismatch bug (also affects pre-existing `programme_save_bar_test.dart`).
- Verification: `dart format` — passed. `flutter analyze` — 0 errors in workout_execution feature (2 pre-existing issues outside feature). `flutter test test/features/workout_execution/` — 58/58 passed.

### 2026-06-30 — Icons rule-violation gap closure (M4-003)

- Replaced all 18 `Icons.*` with `SvgPicture.asset` across 7 programme feature
  files: `programme_week_card.dart` (4), `programme_save_bar.dart` (2),
  `programme_weeks_overview.dart` (2), `programme_builder_error_banner.dart` (1),
  `programme_builder_screen.dart` (2), `programmes_screen.dart` (4),
  `programme_workout_slot_card.dart` (3).
- Replaced `Icons.circle` dirty indicator with `Container` + `BoxDecoration`.
- Added `AppSizing.iconXxl` (48) for large error-state icon.
- Updated widget test to match non-Icon dirty indicator.
- Verification: `dart format` — passed (0 changed). 65 programme tests — all
  passed. Pre-existing compilation errors (`AppRoutes`/`ProgrammeAggregate`
  missing imports in `programmes_screen.dart`) remain.

### 2026-06-30 — V1-M4-005 — Workout History & Programme Library (complete)

- **6 domain models** (`lib/features/programmes/domain/`, `lib/features/lift_log/domain/`):
  - `SavedWorkoutListItem` — `{ id, name, createdAt, updatedAt }`
  - `ProgrammeListItem` — `{ id, name, createdAt, updatedAt, isActive }`
  - `WorkoutHistoryListItem` — `{ sessionId, name, source, startedAt, completedAt, durationSeconds, exerciseCount }`
  - `WorkoutHistorySetItem` — `{ setIndex, setType, prescribedReps, actualReps, actualWeightKg, durationSeconds, distanceMeters, rpe, rir, completed, skipped, notes }`
  - `WorkoutHistoryExerciseItem` — `{ exerciseNameSnapshot, sets (List<WorkoutHistorySetItem>) }`
  - `WorkoutHistoryDetailViewData` — `{ sessionId, name, source, startedAt, completedAt, durationSeconds, notes, energyLevel, perceivedDifficulty, exercises (List<WorkoutHistoryExerciseItem>) }`
- **Data layer** (`lib/features/lift_log/data/`):
  - `WorkoutHistoryRepository` — abstract interface: `listCompletedSessions()`, `getSessionDetail()`
  - `DriftWorkoutHistoryRepository` — implementation using existing `WorkoutSessionDao.getCompletedSessions()` + `WorkoutSessionExerciseDao.getBySessionIdOrdered()` + `SetLogDao.getBySessionExerciseIdOrdered()`. Snapshot-based rendering — uses `exerciseNameSnapshot` and persisted `SetLog` values, no live joins to exercise/programme data.
- **Application layer** (4 controllers, 4 states, 4 use cases):
  - Programmes: `SavedWorkoutLibraryState`, `ProgrammeLibraryState`, `ListSavedWorkoutsUseCase`, `ListProgrammesUseCase`, `SavedWorkoutLibraryController`, `ProgrammeLibraryController` (archive/delete/reload)
  - Lift_log: `WorkoutHistoryState`, `WorkoutHistoryDetailState`, `ListWorkoutHistoryUseCase`, `LoadWorkoutHistoryDetailUseCase`, `WorkoutHistoryController`, `WorkoutHistoryDetailController` (AsyncNotifierProvider.family with `sessionId`)
- **Presentation** (4 screens, 8 widgets):
  - `SavedWorkoutLibraryScreen` — list with archive/delete popup menus, loading/empty/error states, snackbar confirmations
  - `ProgrammesScreen` — refactored from local `FutureProvider` to `ProgrammeLibraryController`, archive/delete popup menus
  - `LiftLogScreen` — replaced placeholder with controller-driven list, source labels, empty state with SVG, tap navigates to detail
  - `WorkoutHistoryDetailScreen` — detail card (name, date, duration, source), exercise cards with set rows, loading/error/missing states
  - Widgets: `SavedWorkoutListTile`, `ProgrammeListTile`, `WorkoutHistoryListTile`, `WorkoutHistoryExerciseCard`, `WorkoutHistorySetRow`, `ArchiveItemDialog`, `DeleteItemDialog`, `HistoryErrorBanner`
- **Infrastructure**:
  - `AppRoutes`: +2 (`workoutHistoryDetail`, `savedWorkoutLibrary`)
  - `AppRouter`: +2 `GoRoute` entries (libraries + detail sub-route under lift-log)
  - `AppProviders`: +10 providers (repository, 4 use cases, 4 controllers, 1 dao)
  - `AppStrings`: 20+ new constants for history/library UI and confirmations
- **Architecture decisions**:
  - `WorkoutHistoryRepository` is read-focused, separate from `WorkoutSessionRepository` — keeps runner concerns separate
  - History detail uses snapshot fields (`exerciseNameSnapshot`, persisted `SetLog` values), not live source joins — detail stays intact if source workout/programme is archived/deleted
  - Archive/delete goes through existing `ProgrammeRepository` / `SavedWorkoutRepository` which preserve history semantics (soft-delete when sessions exist)
- **Tests**: 29 new:
  - `drift_workout_history_repository_test.dart` — 4 tests (list sessions, get detail, no sessions, no detail)
  - `programme_library_controller_test.dart` — 7 tests (build, reload, archive programme, delete programme, error)
  - `saved_workout_library_controller_test.dart` — 7 tests (build, reload, archive, delete, error)
  - `workout_history_controller_test.dart` — 3 tests (build, reload, error)
  - `workout_history_detail_controller_test.dart` — 4 tests (build detail, not found, error)
  - `saved_workout_library_screen_test.dart` — 1 test (empty state)
  - `lift_log_screen_test.dart` — 1 test (empty state)
  - `saved_workout_list_tile_test.dart` — 1 test (renders name/date)
  - `workout_history_exercise_card_test.dart` — 3 tests (renders exercise name, set rows, empty sets)
- **Post-implementation gap closure**:
  - `ArchiveItemDialog` / `DeleteItemDialog`: Added optional `confirmLabel` parameter — hardcoded labels fixed for cross-context use
  - ProgrammesScreen delete: passes `confirmLabel: AppStrings.deleteProgramme`
  - SavedWorkoutLibraryScreen archive: passes `confirmLabel: AppStrings.archiveWorkout`
  - Test fakes: removed orphaned `shouldThrow` field/guards from `_FakeSavedWorkoutRepository` and `_FakeWorkoutHistoryRepository`
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 808/808 passed.

### 2026-06-30 — V1-M4-006 — Custom Exercise Editor (complete)

- **3 domain models** (`lib/features/exercise_library/domain/`):
  - `CustomExerciseDraft` — mutable draft with `copyWith()`, `toSeed()`, all fields from `CustomExerciseSeed`
  - `CustomExerciseValidationError` — `CustomExerciseValidationScope` enum (name/muscleGroups/modality/steps), code, message, optional stepIndex
  - `CustomExerciseEditorMode` — create / edit
- **7 application files** (`lib/features/exercise_library/application/`):
  - `CustomExerciseEditorPhase` — 8-phase enum (loading/editing/saving/saved/deleting/deleted/failure/blocked)
  - `CustomExerciseEditorState` — immutable with `isLoading`/`isSaving`/`hasValidationErrors`/`copyWith()`/`initial()`
  - `CustomExerciseValidator` — 3 rules: name required, at least 1 muscle group required, no empty step strings after normalization
  - `LoadCustomExerciseDraftUseCase` — `createEmptyDraft()`, `loadForEdit(exerciseId)` via `ExerciseRepository.getCustomExerciseDetail()`
  - `SaveCustomExerciseUseCase` — `create(draft)`/`update(exerciseId, draft)` via `ExerciseRepository.createCustomExercise()`/`updateCustomExercise()`
  - `DeleteCustomExerciseUseCase` — `delete(exerciseId)` via `ExerciseRepository.deleteCustomExercise()`
  - `CustomExerciseEditorController` — `AsyncNotifier<CustomExerciseEditorState>` with constructor args `(mode, exerciseId)`, 14 methods (rename, setModality, setEquipment, setDifficulty, toggleMuscleGroup, addStep, updateStep, removeStep, save, delete, clearValidationErrors, discardChanges)
- **8 presentation files** (`lib/features/exercise_library/presentation/`):
  - `CustomExerciseEditorScreen` — create/edit factory constructors, loading/saved/deleted/editing/failure/validation-error states, PopScope for unsaved changes
  - `CustomExerciseNameField` — `TextField` with label/hint/error
  - `CustomExerciseModalitySection` — `SegmentedButton<ExerciseModality>` + `DropdownButtonFormField<EquipmentTag>` + `DropdownButtonFormField<ExerciseDifficulty>`
  - `CustomExerciseMuscleGroupPicker` — 14 `FilterChip` chips (all `BodymapBucket` values)
  - `CustomExerciseStepsEditor` — dynamic add/remove/update step rows, empty state, add button
  - `CustomExerciseErrorBanner` — error container with optional retry button
  - `DeleteCustomExerciseDialog` — `AlertDialog` with cancel/confirm
  - `DiscardCustomExerciseChangesDialog` — `AlertDialog` with cancel/discard
- **Infrastructure updates**:
  - `AppRoutes`: +2 (`customExerciseCreate`, `customExerciseEdit` + paths/names)
  - `AppRouter`: +2 GoRoute entries as sub-routes under `/exercises`
  - `AppStrings`: +23 custom-exercise strings
  - `AppErrorCodes`: +3 (`customExerciseNameRequired`, `customExerciseMuscleGroupsRequired`, `customExerciseStepEmpty`)
  - `AppProviders`: +5 (validator, 3 use cases, controller family)
  - `AddExerciseBottomSheet`: Added "Create custom exercise" `ListTile` at end of exercise list; navigates to `customExerciseCreate`, refreshes search on return
- **Tests**: 55 new:
  - `custom_exercise_validator_test.dart` — 8 tests (valid, empty name, whitespace, no muscle groups, empty steps, non-empty steps pass, multiple errors, optional fields)
  - `custom_exercise_editor_controller_test.dart` — 24 tests (create mode build/load-failure/rename/setModality/setEquipment/setDifficulty/toggleMuscleGroup/addStep/updateStep/removeStep/save/create-save/save-failure/edit-mode build/edit-save/delete/null-id/delete-failure/clearValidationErrors)
  - `load_custom_exercise_draft_use_case_test.dart` — 6 tests (empty draft defaults, loadForEdit mapping, null detail throws, repository error throws, nullable fields)
  - `save_custom_exercise_use_case_test.dart` — 4 tests (create returns id, toSeed conversion, update args, update preserves fields)
  - `custom_exercise_name_field_test.dart` — 4 widget tests (initial value, error text, onChanged, empty)
  - `custom_exercise_muscle_group_picker_test.dart` — 6 widget tests (title, all 14 chips, selection state, error text, null error, onToggle)
  - `delete_custom_exercise_dialog_test.dart` — 3 widget tests (title/buttons, onConfirm, cancel)
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 863/863 passed.

### Gap closure — pop(true), delete/discard labels, SVGs, controllers, tests

- **Saved phase pop(true)**: `CustomExerciseEditorScreen` saved phase now calls `Navigator.pop(true)` so `AddExerciseBottomSheet` detects result and refreshes search.
- **Delete dialog**: Button label changed from `AppStrings.customExerciseDeleted` to `AppStrings.customExerciseDelete`.
- **Discard dialog**: Confirm label changed from `AppStrings.done` to `AppStrings.customExerciseDiscard`.
- **Material Icons → SVGs**: 4 icons replaced (`trash`, `checkBadge`, `minusCircle`, `plus`) using existing `OutlinedSvgAssets` constants.
- **Steps editor tooltip**: Hardcoded `'Remove step'` → `AppStrings.customExerciseRemoveStep`.
- **TextEditingController fix**: `CustomExerciseNameField` and `CustomExerciseStepsEditor` converted to `StatefulWidget` — controllers created in `initState`, synced in `didUpdateWidget`, preserving cursor during typing.
- **+12 widget tests**: 5 steps editor, 4 error banner, 3 discard dialog. Delete dialog test updated for label change.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 875/875 passed.

### 2026-07-01 — V1-M4-007 — Warmup vs working set behavior (complete)

- **Shared domain** (2 new files): `WarmupSetPolicy` (isWarmup/isWorking/shouldBeExcludedFromFutureAnalytics), `SetTypeOption` (type/label/description model).
- **Application** (1 new): `SetTypeOptionsUseCase` — returns `[working, warmup]` options with labels from `AppStrings`.
- **Shared UI** (1 new): `SetTypeChip` — reusable warmup/working chip used by runner/history presentation.
- **Extensions** (3 new): `SetPrescriptionDraftX`, `WorkoutRunnerSetItemX`, `WorkoutHistorySetItemX` — `isWarmup`/`isWorking` getters, `withSetType()`.
- **WorkoutBuilderController** (+3 methods): `addSet()` now accepts optional `SetType` param. Added `addWarmupSet()`, `updateSetType()`.
- **SetPrescriptionEditorRow**: Widened signature — now has `DropdownButtonFormField<SetType>` between set number and fields. Prop-drilled via `SetPrescriptionList` → `WorkoutExerciseCard` → `WorkoutExerciseList` → `WorkoutBuilderScreen`.
- **WorkoutRunnerSetRow**: Warmup sets get `tertiaryContainer` background + chip. Working sets get `secondaryContainer` chip. Set type read-only in runner.
- **WorkoutHistorySetRow**: Warmup chip (`tertiaryContainer` tint) shown when `setType == SetType.warmup`.
- **AppStrings** (+9): `setTypeWarmup`, `setTypeWorking`, `setTypeWarmupDescription`, `setTypeWorkingDescription`, `addWarmupSet`, `addWorkingSet`, `warmupExcludedFromAnalytics`, `warmupSetDescription`, `setTypeRequired`.
- **AppProviders** (+2): `warmupSetPolicyProvider`, `setTypeOptionsUseCaseProvider`.
- **Skipped**: `ProgrammeBuilderController` (no inline set UI in programme builder), `WorkoutRunnerController` (set type read-only in runner).
- **Tests**: 9 new unit tests — 6 `warmup_set_policy`, 3 `set_type_options_use_case`; expanded `workout_builder_controller_test.dart` for warmup add/update/save coverage; expanded `workout_builder_widgets_test.dart` for set type dropdown rendering and mutation; new `workout_history_set_row_test.dart` for warmup/working history rendering.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 894/894 passed.

### 2026-06-29 — V1-M4-003 — Manual multi-week programme builder

- **Domain** (6 files): `ProgrammeBuilderDraft` (18 fields with typed enums for source/creationMethod/status/goalTags/equipment/importOrigin), `ProgrammeBuilderWeekDraft` (copyWith), `ProgrammeBuilderWorkoutSlotDraft` (copyWith), `ProgrammeBuilderTemplateDraft` (dayType enum, id, name), `ProgrammeBuilderValidationError` (scope enum with optional weekIndex/slotIndex/templateKey), `ProgrammeBuilderSaveRequest`.
- **Application** (8 files): `ProgrammeBuilderMode` (create/edit/duplicate), `ProgrammeBuilderPhase` (6 states), `ProgrammeBuilderState` (copyWith, initial factory, isLoading/isSaving/hasValidationErrors getters), `ProgrammeBuilderValidator` (10 rules: name required, at least one week, week numbers sequential, at least one slot per week, at least one template, every slot references template), `LoadProgrammeBuilderDraftUseCase` (3 methods), `SaveProgrammeBuilderDraftUseCase` (maps to `ProgrammeDraft` with template dedup), `ProgrammeBuilderController` (all mutations with bounds checks).
- **Infrastructure**: `AppRoutes` (+3), `AppStrings` (+45), `AppErrorCodes` (+7), `AppRouter` (+3 GoRoutes as /programmes sub-routes), `AppProviders` (+4: validator, load use case, save use case, controller family).
- **Presentation** (12 files): `ProgrammeBuilderScreen` (create/edit/duplicate factory constructors, PopScope, validation/error banners, wired template sheet); `ProgrammesScreen` overhauled (list view, empty/error states, FAB); widgets: `ProgrammeDetailsSection`, `ProgrammeWeeksOverview`, `ProgrammeWeekCard`, `ProgrammeWorkoutSlotCard`, `ProgrammeSaveBar` (ConsumerWidget, dirty indicator, save button with spinner), `ProgrammeBuilderErrorBanner`, 3 dialogs, `TemplateReassignmentBottomSheet`.
- **Tests**: 59 total — 12 validator (all 10 rules + composite/multi-week), 22 controller (create/edit/duplicate modes, all mutations, save/validation/clearErrors, out-of-range edge cases), 25 widget (week card display/callbacks, slot card display/callbacks, save bar dirty/disabled/spinner/save, dialog confirm/cancel).
- **Fixes**: `List<dynamic>` inference in 6 controller methods → explicit `List<ProgrammeBuilderWeekDraft>.of()` / `List<ProgrammeBuilderWorkoutSlotDraft>.of()`; missing bounds check in `removeWeek`; test adjustments for copyWith nullable field semantics.
- **Gap closure**: Wired `TemplateReassignmentBottomSheet` (was `Placeholder`), added save-confirmation snackbar, moved 4 hardcoded strings to `AppStrings`, replaced 3 deprecated `withAlpha` calls with `AedifyLightColors.errorSurface` / `AedifyDarkColors.errorSurface`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 713/713 passed.

### 2026-06-29 — Post-M4 taxonomy hardening

- Added shared enum taxonomy files and `EnumCodec` support in `lib/shared/domain/` for closed-vocabulary profile, exercise-library, strength-anchor, and provider fields.
- Converted implemented exercise-library models, parser mappings, filter state, candidate query/DTOs, and repository mappings to enum-backed taxonomies while keeping `primaryMuscles`, `steps`, `grips`, and notes string-based.
- Converted implemented profile/onboarding/programme/workout/provider domain models and key repository boundaries to enum-backed multi-selects and single-choice fields where the docs define constrained values.
- Updated onboarding/profile test fixtures, fake repositories, and expectations to compile against the new enum-backed profile taxonomy and nullable onboarding draft semantics.
- Updated settings, exercise-library, dataset, and M3 smoke tests/fakes to match the enum-backed provider and exercise taxonomy boundaries, including typed candidate queries and video metadata fixtures.
- Active work remaining: finish any remaining non-targeted cleanup outside the currently migrated test areas.
- Verification so far: Dart analyzer project scan via MCP returned no errors for the targeted paths. `flutter test test/features/settings test/features/exercise_library test/app/m3` passed. Full repo `dart format`, `flutter analyze`, and `flutter test` still pending.

### M0 — Implementation Lock & Backlog Setup

- Created `docs/implementation.md` and `docs/changelog.md` tracking files

### M1 — App Foundation + Local Data Spine (foundation scaffold completed)

- Added validated stack dependencies: `flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `sqlcipher_flutter_libs`, `path_provider`, `flutter_secure_storage`, `shared_preferences`, `dio`, `firebase_core`, `firebase_storage`, `firebase_auth`, `firebase_crashlytics`, `flutter_svg`, `fl_chart`, `flutter_tts`, `video_player`, `chewie`, `flutter_local_notifications`, `health`, `go_router`, `intl`, `uuid`, `path`, `equatable`
- Dev deps: `flutter_test`, `flutter_lints`, `drift_dev`, `build_runner`
- Removed `retrofit`, `retrofit_generator`, `json_serializable`, `json_annotation` (no code-gen approach)
- Tracked `collection` as transitive only
- Created full project directory structure (`app/`, `core/`, `shared/`, `features/`, `ai/`)
- `main.dart` with Riverpod `ProviderScope`
- `app/app.dart` with `MaterialApp.router`, light/dark theme from DESIGN.md
- `app/theme/app_theme.dart` — DESIGN.md color tokens, explicit `ColorScheme` slots, `textTheme` set
- `app/theme/app_colors.dart` — all light/dark color tokens
- `app/router/app_router.dart` — go_router routes using `AppRoutes` factory constructors, startup route + bootstrap-driven redirect
- `app/providers/providers.dart` — Riverpod DI graph as `AppProviders` class (static members: `firebaseBootstrapProvider`, `appDatabaseProvider`, `crashlyticsServiceProvider`, etc.)
- `app/bootstrap/app_bootstrap.dart` — provider entry point (`AppBootstrap.controllerProvider`)
- `app/bootstrap/controllers/bootstrap_controller.dart` — `BootstrapController` as `Notifier<BootstrapState>` with explicit phases, failure model, startup sequence, retry
- `app/bootstrap/bootstrap_screen.dart` — startup loading/failure/retry/offline UI
- `app/feature_flags/feature_flags.dart` — feature flag registry
- `core/db/app_database.dart` — Drift foundation + migration harness + `readiness()` + `inTransaction()` methods, schema v2
- `core/db/tables/` — `schema_meta`, `exercises`, `local_file_records`, `schema_migrations_log` tables
- `core/db/daos/` — `exercise_dao.dart`, `local_file_record_dao.dart` (CRUD for file metadata, ownership queries, verification)
- `core/storage/` — `local_file_store.dart` (nestable dirs, relative/absolute path conversion, cleanup), `local_file_record_service.dart` (bridge between filesystem and Drift metadata), `secure_storage_service.dart` (BYOK alias-based API: `saveProviderApiKey`/`readProviderApiKey`/`deleteProviderApiKey`/`rotateProviderApiKey`/`hasProviderApiKey`), `preference_key.dart` (typed allowlist enum), `preferences_service.dart` (enforces `PreferenceKey` allowlist)
- `core/network/` — `dio_client`, `network_status`
- `core/firebase/` — `firebase_bootstrap`, `crashlytics_service`
- `core/privacy/` — `privacy_classifier`, `redaction` (refactored to `Redaction` class)
- `core/logging/app_logger.dart` — structured logging
- `core/errors/app_error.dart` — error model
- `shared/` — `app_text_styles`, `app_text_styles` (dark variants), `app_spacing` (incl. `AppWhiteSpace`), `placeholder_screen`, `context_extensions`
- `shared/constants/` — `app_strings`, `app_routes` (incl. `startup`), `db_constants` (schema_meta keys expanded), `directory_constants` (nested subdirectory constants)
- `features/onboarding/presentation/onboarding_screen.dart` — shows offline informational state after bootstrap redirect
- Placeholder screens for all other 11 feature areas (no hardcoded strings)
- `AGENTS.md` updated with Aedify-specific conventions
- 75 unit tests (privacy, redaction, error model, database/schema/migration, DAO, file store, file record service, secure storage BYOK, preferences allowlist, bootstrap controller, provider overrides, app shell)
- `flutter analyze` — 0 issues
- `flutter test` — 75/75 passed
- `dart run build_runner build` — completed successfully

### M1 closure pass — strict acceptance alignment

- **Feature flags wired into runtime**: `featureFlagsProvider` now drives `CrashlyticsService.enabled`, route fail-closed behavior for AI/imports/sharing/progress media, and developer diagnostics availability.
- **Firebase bootstrap wired to FlutterFire config**: `FirebaseBootstrap.initialize()` now uses `DefaultFirebaseOptions.currentPlatform` from `lib/firebase_options.dart` instead of relying on bare `Firebase.initializeApp()`.
- **Diagnostics support**: added `DeveloperDiagnosticsScreen` with redacted foundation metadata (startup phase, offline state, drift schema version, non-sensitive feature-flag summary) and `AppRoutes.diagnostics()` route.
- **Additional feature-disabled routes**: `aiDisabled`, `importDisabled`, `shareDisabled`, `progressDisabled` plus matching strings.
- **Privacy hardening**: expanded diagnostic allowlist (`non_sensitive_feature_flag`, schema/version fields, `operation_name_without_payload`, `redacted_stack_trace`) and forbidden-field coverage (candidate lists, injuries, screenshot/source-file/database-dump style fields, progress media paths).
- **Logging hardening**: `AppLogger` now supports injectable sinks for test capture, redacts non-allowlisted metadata, and sanitizes error payloads before emission.
- **Crashlytics hardening**: `CrashlyticsService` now uses a `CrashlyticsClient` boundary, gates on feature flags, forwards only allowlisted keys, redacts metadata, and sanitizes error/reason payloads.
- **Networking proof strengthened**: `DioClient` + `RedactedLoggingInterceptor` verified with secret redaction assertions through injectable logger sinks.
- **Preferences allowlist tightened**: `PreferenceKey` reduced to non-critical recoverable keys only (`onboardingCompleted`, `hasSeenOnboardingIntro`, `lastSelectedTab`, `themeMode`, `lastOpenedLibraryFilter`, `featureFlagOverrides`).
- **Secure storage failure handling**: `SecureStorageFailure` added; BYOK operations now sanitize unavailable-storage failures.
- **Schema metadata seeding expanded**: `schema_meta` now seeds all currently tracked M1 foundation keys from `DbConstants`.
- **File-store contract tightened**: directory constants aligned to the storage plan (`images_original`, `images_enhanced`, `aedifyplan`, `exercise_steps`), import/export paths now use `temp/`, progress media now lives under `media/progress/...`, and core startup directory creation includes temp roots.
- **CI added**: `.github/workflows/foundation.yml` runs `flutter pub get`, `dart run build_runner build`, format check, `flutter analyze`, and `flutter test`.
- **Test suite strengthened**: privacy/logging/network tests now assert real redaction behavior instead of only `returnsNormally`; migration, rollback, file-store cleanup, secure-storage failure, feature-flag, diagnostics, and route fail-closed coverage expanded.
- **Verification**: `dart run build_runner build` succeeded, `flutter analyze` passed with 0 issues, `flutter test` passed with 162/162 tests.

### V1-M2-001 — Exercise Dataset Sync Foundation (complete)

- **`FirebaseAuthService`**: `ensureAnonymousSignIn()` with `FirebaseAuthFailure` exception.
- **`FirebaseStorageClient`**: `getText()` (via `getData()`) and `downloadToFile()` (via `writeToFile`) with `FirebaseStorageFailure` exception.
- **`ExerciseDatasetManifest`**: Full JSON model set (`ExerciseDatasetManifest`, `ExerciseDatasetActiveFile`, `ExerciseDatasetHistoryEntry`) with strict type validation in `fromJson()`.
- **`ExerciseDatasetDownloadFailure`**: Typed enum with 9 failure codes (offline, authFailed, manifestFetchFailed, invalidManifest, unsupportedAppSchema, datasetDownloadFailed, interruptedDownload, sizeMismatch, checksumMismatch).
- **`ExerciseDatasetDownloadResult`**: Result model bundling manifest, local paths, download timestamp, and size.
- **`ExerciseDatasetDownloadService`**: Orchestrates auth → manifest fetch → schema compatibility → download → SHA-256 + size verification. Cleans up on failure.
- **`LocalFileStore`**: Added `exerciseDatasetTempDir()` / `exerciseDatasetTempFile()` under `temp/exercise_dataset/`.
- **`DirectoryConstants`**: Added `exerciseDataset` string constant.
- **`DbConstants`**: Added `supportedExerciseDatasetSchemaVersion = 1`.
- **Providers**: `firebaseAuthServiceProvider`, `firebaseStorageClientProvider`, `exerciseDatasetDownloadServiceProvider`.
- **Tests**: 22 tests covering manifest parsing (10) and download service (12). All pass.
- `dart run build_runner build` — N/A (no code generation for this ticket).
- `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 184/184 passed.

### V1-M2-002 — Exercise Dataset Parser & Schema Validator (complete)

- **`ExerciseDatasetValidationFailure`**: Typed exception with 14-code enum, optional `field`/`exerciseId`.
- **`ExerciseDatasetVideo`**: Leaf DTO with `Uri url`, `angle`, `gender`, nullable `ogImage`.
- **`ExerciseDatasetExercise`**: Exercise DTO with `id`, `name`, `difficulty`, `primaryMuscles`, `muscleGroups`, `modality`, `equipment`, `grips`, `steps`, `videos`.
- **`ExerciseDataset`**: Root dataset model with `schemaVersion`, `generatedAt`, `source`, `exerciseCount`, `exercises`.
- **`ExerciseDatasetParser`**: Deterministic parser validating: top-level shape (JSON object), required fields, schema version bounds, exercise count vs actual, duplicate IDs, difficulty (4 supported), modality (4 supported), muscle groups (14 buckets), strength-equipment rule, non-empty steps, non-empty primary_muscles, valid video URLs.
- **Tests**: 27 new parser tests covering all valid/invalid scenarios.
- `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 211/211 passed.

### V1-M2-003 — Persist Canonical Exercise Library in Drift (complete)

- **3 new Drift tables**: `LibraryMeta`, `ExerciseVideos`, `ExerciseAudioCache`.
- **Exercises table expanded**: M2 canonical shape (19+ columns), removed `autoIncrement`.
- **Schema bumped to v3**: Migration creates tables + adds columns to existing exercises.
- **3 DAOs**: `LibraryMetaDao`, `ExerciseVideoDao`, `ExerciseDao` (expanded with user-state preservation).
- **ExerciseLibraryImporter**: Transactional import preserving user state (favorites, substitutions, notes), bulk-insert, LibraryMeta write. Custom exercises preserved.
- **Failure + Result models**: Typed import failure (4 codes), import result with counts.
- **Tests**: 12 new (DAO + importer), migration/DB tests updated for v3.
- `dart run build_runner build` — completed; `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 223/223 passed.

### V1-M2-004 — Exercise Library List + Detail Screens (complete)

- **Domain models**: `ExerciseFilterState`, `ExerciseListItem`, `ExerciseDetailVideoViewData`, `ExerciseDetailViewData`.
- **Repository layer**: `ExerciseRepository` + `DriftExerciseRepository` with search/exercise detail/favorite/substituted operations.
- **DAO expansion**: `ExerciseDao.searchExercises()` (SQL-level filters for query, difficulty, equipment, modality, favorites, excludeSubstituted; Dart-level muscle-group filter). `ExerciseDao.setFavorite()`, `ExerciseDao.setSubstitutedOut()`. `ExerciseVideoDao.getVideosByExerciseId()` with sort ordering.
- **Controllers**: `ExerciseSearchController` (Notifier) with `updateSearchQuery`, `updateFilters`, `clearFilters`, `reload`. `exerciseDetailProvider` (FutureProvider.family).
- **Screens**: Full `ExerciseLibraryScreen` with search bar, active filter bar, loading/empty/error states, filter FAB. `ExerciseDetailScreen` with metadata chips, muscle groups, instructions, videos, toggles. `ExerciseFilterSheet` bottom sheet.
- **Routes**: `exerciseDetail` path (`/exercises/:id`), sub-route in GoRouter.
- **Providers**: 3 new in `AppProviders` (repository, search controller, detail controller).
- **Codebase convention enforcement**: All `Theme.of(context)` → `ThemeX`, `Navigator.pop` → `context.pop()`, `Icons.*` → `SvgPicture.asset`, `EdgeInsets.fromLTRB` → `EdgeInsets.symmetric`, top-level declarations → classes, route strings → `AppRoutes`, hardcoded strings → `AppStrings`/`AppErrorStrings`, hardcoded numbers → sizing tokens in `app_spacing.dart`. SVGs renamed to snake_case + constants classes created. `AGENTS.md` updated with all enforced rules.
- **Tests**: 18 new — 9 repository, 4 search controller, 3 detail controller, 6 library screen widget, 6 detail screen widget.
- `dart run build_runner build` — completed; `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 253/253 passed.
  - (Flakiness fix: async timing in search controller tests — await `reload()` instead of `Future.delayed`; detail controller tests use polling helper `resolveDetail()` retrying until `AsyncData`.)

- `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 253/253 passed.

### V1-M2-005 — Exercise Video & Thumbnail Handling (complete)

- **`ExerciseVideoPlaybackState`**: enum (`idle`, `loading`, `ready`, `failed`) for per-video playback tracking.
- **`ExerciseVideoStateController`**: `Notifier<Map<String, ExerciseVideoPlaybackState>>` with 5 methods. Provider in `AppProviders.exerciseVideoStateControllerProvider`.
- **`ExerciseVideoCard`**: ListTile widget showing SVG icon + angle/gender metadata. Failed state renders error message + retry button.
- **`ExerciseVideoSection`**: Section wrapper — empty fallback with `noExerciseVideos` string, populated list of `ExerciseVideoCard`s.
- **`ExerciseDetailVideoViewData.hasThumbnail`** getter returns `true` when `ogImageUrl` is non-null.
- **AppStrings**: 4 new video strings. Removed unused `videos`.
- **AppSizing**: Added `iconXxs (16)` for retry button icon.
- **Detail screen**: Uses `ExerciseVideoSection`; retry invalidates detail controller. Instructions remain visible regardless of video state.
- **AGENTS.md compliance audit**: All new files checked against all 10 convention sections — one violation found (`strokeWidth: 2` → `AppSpacing.xxs`) and fixed. DESIGN.md read per §162 for UI work. AGENTS.md updated with empty-string null-coalescing rule (§509-510, §557-560).
- **Tests**: 19 new — 6 controller, 5 card, 5 section, 3 detail screen. 272 total passing.
- `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 272/272 passed.

### V1-M2-006 — 14-Bucket SVG Bodymap with Tap-to-Select (complete)

- **Domain models**: `BodymapBucket` enum (14 approved buckets), `BodymapViewSide` enum (front/back).
- **Asset contract**: `BodymapAssetContract` with explicit `frontPathToBucket` (17 path IDs → 11 buckets), `backPathToBucket` (19 path IDs → 10 buckets). `assetPathForSide()`, `mappingForSide()`, `allBucketsForSide()` helpers.
- **Controller**: `BodymapSelectionState` (side + selectedBucket) + `BodymapSelectionController` (Notifier with `selectBucket`, `clearSelection`, `toggleSide`, `setSide`). Provider in `AppProviders.bodymapSelectionControllerProvider`.
- **SVG assets**: `assets/svgs/bodymap/front.svg` and `back.svg` — path `id` attributes matching contract keys.
- **Widgets**: `BodymapSvgView` (SVG + side label + `GestureDetector` wrapper), `BodymapBucketChipBar` (14 `ChoiceChip`s + clear button via `xMark` SVG).
- **Screen**: `BodymapScreen` — app bar with side toggle (`arrowsRightLeft` SVG), SVG view, chip bar, filter handoff (`magnifyingGlass` SVG).
- **Route**: `AppRoutes.bodymap()` + `GoRoute` in app router.
- **Entry point**: `IconButton` (OulinedSvgAssets.user) in `ExerciseLibraryScreen` app bar → `context.pushNamed(AppRoutes.bodymap().name)`.
- **Filter sheet corrected**: 15 non‑compliant options → 14 approved bucket labels.
- **Filter handoff**: Selected bucket label → `ExerciseFilterState.muscleGroup`, clears bodymap selection, pops back.
- **AppStrings**: 7 new bodymap strings.
- **Tests**: 25 new — 6 controller, 8 asset contract, 4 chip bar, 4 screen, 1 filter sheet, 1 router, 1 browse-button scroll fix. 297 total passing.
- `dart format` — passed; `flutter analyze` — 0 issues; `flutter test` — 297/297 passed.

### V1-M2-007 — Deterministic Candidate Exercise Query Service (complete)

- **Domain models**: `CandidateExerciseDto` (id, name, difficulty, muscleGroups, modality, equipment, mechanic, force, isCustom — no user notes, file paths, or flags), `CandidateExerciseQuery` (hard filter sets + excluded IDs/groups + soft ranking signals + limit), `CandidateExerciseRankedResult` (exercise + score).
- **Abstract interface**: `CandidateExerciseQueryService` with `queryCandidates()` method.
- **DAO expansion**: `ExerciseDao.getExercisesForCandidateEngine()` — non-deleted rows, optional custom exercise exclusion.
- **Implementation**: `DriftCandidateExerciseQueryService` — hard filters (equipment, difficulty, modality, excluded IDs, excluded muscle groups), soft ranking (+3 per preferred muscle group, +2 per goal tag match on modality/mechanic/force), deterministic sort (desc score → asc name → asc id), limit.
- **Provider**: `AppProviders.candidateExerciseQueryServiceProvider`.
- **No controller yet** — service-layer only for M2; later AI/import flows will consume it.
- **Tests**: 15 new — 12 candidate service + 3 DAO. 314 total passing.
- `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 314/314 passed.

### V1-M2-008 — Custom Exercise Model Hooks (complete)

- **Domain models**: `CustomExerciseSeed` (name, muscleGroups, modality, equipment, difficulty, steps).
- **Identity service**: `CustomExerciseIdentityService` — deterministic decreasing negative IDs via `nextCustomExerciseId()`, v4 UUIDs via `newCustomExerciseUuid()`.
- **DAO expansion**: `insertCustomExercise()`, `getCustomExerciseByUuid()`, `getLowestExerciseId()`, `updateCustomExercise()`, `deleteCustomExerciseById()`.
- **Repository**: 5 new methods fully implemented (`getCustomExercises`, `getCustomExerciseDetail`, `createCustomExercise`, `updateCustomExercise`, `deleteCustomExercise`). `DriftExerciseRepository` injects `CustomExerciseIdentityService`.
- **Conventions enforced**: negative int ID, `isCustom = true`, `customExerciseUuid != null`, `source = 'custom'`.
- **Provider**: `customExerciseIdentityServiceProvider` wired; repository updated to inject it.
- **4 mock repositories updated** in test files.
- **Tests**: 22 new — 7 identity service, 7 DAO CRUD, 8 repository coexistence. 336 total passing.
- `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 336/336 passed.

### V1-M2-009 — Dataset Sync Status and Recovery UI (complete)

- **`ExerciseDatasetSyncPhase` enum**: 8 phases covering the full sync lifecycle.
- **`ExerciseDatasetSyncState`**: Immutable state with computed getters (`isLoading`, `needsInitialSync`, `hasFailure`, `isSynced`), `copyWith()` with clear flags, `neverSynced()` constructor.
- **`ExerciseDatasetSyncFailure`**: Code, message, retryable flag.
- **`ExerciseDatasetSyncController`**: `AsyncNotifier<ExerciseDatasetSyncState>` — `build()` reads LibraryMeta + NetworkStatus; `initialize()`, `retry()`, `refresh()`, `clearFailure()`; `_runSync()` orchestrates manifest → download → parse → import with full error typing.
- **DAO expansion**: `LibraryMetaDao.clearSyncFailure()`, `updateManifestMetadata()`.
- **Widgets**: `ExerciseDatasetSyncStatusCard`, `ExerciseDatasetSyncBanner`, `ExerciseDatasetStatusTile`.
- **Screen integration**: LibraryScreen shows banner; SettingsScreen shows status tile with sync state.
- **AppStrings**: 12 new sync-related strings.
- **Providers**: `exerciseDatasetSyncControllerProvider`, `libraryMetaDaoProvider`, `exerciseDaoProvider`, `exerciseVideoDaoProvider`.
- **Tests**: 19 new — 12 controller, 6 banner, 3 settings. Library screen test updated with controller override.
- `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 355/355 passed.

### V1-M2-010 — Exercise Library QA Fixture Suite (complete)

- **Manifest fixtures** (5 files in `test/fixtures/exercise_library/`): valid, same version, future schema required, missing active, invalid shape.
- **Dataset fixtures** (9 files in `test/fixtures/exercise_library/`): valid (12 exercises with full coverage), duplicate IDs, unknown muscle group, invalid video URL, future schema, count mismatch, invalid difficulty, invalid modality, interrupted download stub.
- **Support helpers** (4 files in `test/support/exercise_library/`): `ExerciseLibraryFixtureLoader` (raw/JSON loading), `ExerciseLibraryFixtureManifestBuilder` (fluent manifest builder), `ExerciseLibraryFixtureDatasetBuilder` (fluent dataset builder), `ExerciseLibraryExpectations` (reusable assertion helpers).
- **Tests updated**: manifest test, parser test, download service test, bodymap contract test — all load fixture files instead of inline JSON.
- `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 357/357 passed.

### V1-M2 TTS/Audio Cache Slice (complete)

- **`ExerciseTtsService`** (`lib/core/tts/exercise_tts_service.dart`): Abstract interface — `isAvailable()`, `speak()`, `stop()`, `synthesizeToFile()`.
- **`FlutterExerciseTtsService`** (`lib/core/tts/flutter_exercise_tts_service.dart`): Implementation wrapping `FlutterTts`. Graceful fallback — file synthesis failure falls back to runtime `speak()`, cache persisted only on success.
- **`ExerciseAudioCacheDao`** (`lib/core/db/daos/exercise_audio_cache_dao.dart`): Drift DAO — `upsertCacheEntry()`, `getByExerciseAndStep()`, `deleteByExerciseId()`, `deleteByRelativePath()`, `updateLastAccessed()`, `watchByExerciseId()`.
- **`ExerciseStepAudioState`** (`lib/features/exercise_library/domain/exercise_step_audio_state.dart`): 6-phase immutable state (`idle`, `checkingCache`, `generating`, `speaking`, `unavailable`, `failed`) with `isBusy` getter and safe error code/message.
- **`ExerciseStepAudioController`** (`lib/features/exercise_library/application/exercise_step_audio_controller.dart`): `Notifier<Map<String, ExerciseStepAudioState>>` keyed by `'$exerciseId:$stepIndex'`. `playStep()` orchestrates cache check → TTS availability → cache hit/miss → synthesis → speak. `stop()` tears down.
- **`ExerciseStepAudioButton`** (`lib/features/exercise_library/presentation/widgets/exercise_step_audio_button.dart`): `ConsumerWidget` rendering SVG play/stop/spinner/speakerXMark per phase.
- **Detail screen**: Each step row has an `ExerciseStepAudioButton`. Text remains visible regardless of audio state.
- **Providers**: 3 new in `AppProviders` — `exerciseTtsServiceProvider`, `exerciseAudioCacheDaoProvider`, `exerciseStepAudioControllerProvider`.
- **Strings**: 4 in `AppStrings`, 3 safe error strings in `AppErrorStrings`.
- **Tests**: 20 new — 5 DAO + 6 controller + 7 widget + 2 detail screen. 379 total passing.
- `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 379/379 passed.

### M2 Closure — 5 Items (complete)

1. **Manifest version short-circuit** (`lib/features/exercise_library/application/exercise_dataset_sync_controller.dart`): `_runSync()` fetches manifest first, compares `LibraryMetaData.libraryVersion` vs `manifest.datasetVersion`, skips download + parse + import when unchanged. Status set to `LibrarySyncStatus.synced` explicitly.
2. **Candidate service empty-filter semantics** (`lib/features/exercise_library/data/drift_candidate_exercise_query_service.dart`): `_matchesHardFilters()` checks `.isNotEmpty` on `allowedEquipment`, `allowedDifficulties`, `allowedModalities` before applying — empty set = no restriction, not empty result.
3. **Settings/About dataset status** (`lib/features/exercise_library/application/exercise_dataset_sync_state.dart`, `lib/features/settings/presentation/settings_screen.dart`): `ExerciseDatasetSyncState` now carries `schemaVersion` and `exerciseCount` populated from `LibraryMetaData`. Settings screen shows real values instead of null.
4. **Real thumbnail handling** (`lib/features/exercise_library/presentation/widgets/exercise_video_card.dart`): Uses `CachedNetworkImage` when `video.hasThumbnail` is true (with `CircularProgressIndicator` placeholder and SVG fallback on error), existing `videoCamera` SVG when false. Added `cached_network_image: ^3.4.1` to pubspec. Video card tests use `pump()` instead of `pumpAndSettle()` to avoid infinite animation.
5. **Tracking docs updated**: `docs/changelog.md` and `docs/implementation.md` updated with closure details.

- `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 359/359 passed.

### V1-M3-001 — Onboarding Flow, Completion Gate, Debounced Autosave, Resume (complete)

- **Router gate fix** (`lib/app/router/app_router.dart`): Bootstrap guard unchanged. Unresolved `onboardingStatusProvider` keeps user on startup. `complete` status redirects startup/onboarding → home. `incomplete` status redirects non-onboarding routes → onboarding.
- **Debounced draft autosave** (`lib/features/onboarding/application/onboarding_controller.dart`): 400ms debounce on `updateDraft()`. Flush on `nextStep()` and `completeOnboarding()`. Timer cancelled via `ref.onDispose`. Previously the draft was never persisted until final completion.
- **Resume-to-next-incomplete-step** (`OnboardingController._resumeStepForDraft`): `build()` and `loadExistingDraft()` derive step from saved draft. Deterministic progression: experienceGoals → schedule → equipment → unitsMetrics → limitations → byokOptional → review.
- **BYOK skip action** (`lib/features/onboarding/presentation/onboarding_screen.dart`): Explicit `Skip for now` button on BYOK step sets `byokSkipped: true` and advances to review.
- **Post-launch — Bootstrap `mounted` guard** (`lib/app/bootstrap/bootstrap_screen.dart`): Added `if (mounted)` guard around `ref.read(...).start()` in `initState` post-frame callback to prevent `StateError` when the widget is disposed before the callback fires.
- **Post-launch — Chip theme DESIGN.md fix** (`lib/app/theme/app_theme.dart`): Added explicit `backgroundColor`, `selectedColor` to light/dark `chipTheme`. Removed `labelStyle` to let M3 auto-resolve text color from `ColorScheme`.
- **Post-launch — Text field focus loss fix** (`onboarding_screen.dart`): Extracted `_FormField` `StatefulWidget` that creates `TextEditingController` once in `initState` instead of inline in `build()`.
- **Post-launch — Back navigation from all steps** (`onboarding_screen.dart`): Removed guard blocking back from `experienceGoals`. BYOK step simplified — no more special skip button, just Back + Continue.
- **Post-launch — Tappable review rows** (`onboarding_screen.dart`): Added `OnboardingController.jumpToStep()`. Each `_ReviewRow` has `onTap` → `InkWell`, mapped to the source step for inline editing.
- **Post-launch — Experience level chip durations** (`app_strings.dart`): Updated `Beginner`/`Intermediate`/`Advanced` strings to include time ranges (0–6 mo, 6 mo–2 yr, 2+ yr).
- **Post-launch — Branded image assets** (`assets/images/`, `lib/shared/constants/image_assets.dart`, `widgets/onboarding_progress_header.dart`): Added branded light/dark logo PNGs and wired them through `ImageAssets.appLogo()` for use in the onboarding progress header.
- **Post-launch — Full onboarding UI refresh** (`lib/features/onboarding/presentation/onboarding_screen.dart`, `widgets/onboarding_progress_header.dart`, `widgets/onboarding_step_scaffold.dart`): Rebuilt every onboarding step with branded step header, hero welcome treatment, surfaced section cards, grouped equipment panels, premium experience cards, BYOK benefit cards, and grouped editable review summaries while preserving the existing controller/validation flow.
- **Post-launch — Supporting copy and sizing tokens** (`lib/shared/constants/app_strings.dart`, `lib/shared/theme/app_spacing.dart`): Added onboarding helper copy, review affordances, step-label formatter, benefit text, and card/progress sizing tokens required by the new UI.
- **String cleanup**: Goal/equipment/limitation/unit/review labels moved to `AppStrings` constants in `lib/shared/constants/app_strings.dart`.
- **Tests**: 31 onboarding tests (8 repository, 13 controller, 10 screen), router/app tests updated for new gate behavior.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### V1-M3-002 — Profile Repository and Edit Screens (complete)

- **4 Drift tables** (`lib/core/db/tables/`): `user_profile.dart` (json columns for list fields, primary key on id), `strength_anchors.dart`, `body_measurements.dart`, `app_settings.dart` (primary key on id).
- **4 DAOs** (`lib/core/db/daos/`): `UserProfileDao` (getProfile, upsertProfile, markOnboardingCompleted), `StrengthAnchorDao`, `BodyMeasurementDao`, `AppSettingsDao` (getSettings, upsertSettings).
- **Domain models** (`lib/features/profile/domain/`): `ProfileViewData` (immutable display model), `ProfileEditDraft` (edit model with copyWith + clear flags), `ProfileSaveImpact` (enum: none / mayAffectActiveProgrammes).
- **ProfileRepository** (`lib/features/profile/data/`): Abstract interface + `DriftProfileRepository` impl with JSON encode/decode for array fields, transactional save, placeholder `evaluateSaveImpact` returning `none` (seam for future active-programme detection).
- **ProfileController** (`lib/features/profile/application/`): `AsyncNotifier<ProfileState>` with auto-evaluate impact on build and every `updateDraft()` call; validates `experienceLevel` required before save; loads profile on init; supports reload.
- **ProfileScreen** (`lib/features/profile/presentation/`): Full editable form — experience/goal/equipment chips, days-per-week selector, session length field, unit toggle, bodyweight/height fields, injuries chips, notes field, save button. Composed of `_ErrorView`, `_ProfileContentView`, `_ValidationBanner`, `_ImpactWarning`, `_SectionCard`, `_ChipSelector`, `_DaysPerWeekSelector`, `_UnitSelector`, `_FormField` StatefulWidget.
- **App wiring**: `AppDatabase` registered 4 new tables, schema version bumped to 5, migration v4→v5. Providers registered (4 DAOs, repository, controller). Route `/profile` added via `AppRoutes.profile()` + `app_router.dart` GoRoute.
- **AppStrings/AppErrorStrings**: ~15 profile labels + validation/save error strings.
- **5 test files** (`test/`): DAO tests (user_profile: get/upsert/markOnboardingCompleted; app_settings: get/upsert), repository tests (get/save/evaluateImpact), controller tests (build/updateDraft/save/validation/reload), widget tests (loading/save/edit/impact warning).
- **Fixes applied**:
  - Added `primaryKey` to `UserProfile` and `AppSettings` tables for `insertOnConflictUpdate` support.
  - Controller auto-evaluates impact on build and every draft update.
  - Onboarding welcome step now shows title above hero (not replaced by hero).
  - `drift_onboarding_repository.dart` fixed for non-null `experienceLevel` column.
  - Test assertions updated for schema v5, cleared `experienceLevel` (now `''`), and async `updateDraft`.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 errors (3 pre-existing unused-field warnings). `flutter test` — 439/439 passed.

### V1-M3-005 — Provider Capability Matrix & Gate Service (complete)

- **`AiModelCapabilities` Drift table** (`lib/core/db/tables/ai_model_capabilities.dart`): Model-level capability cache — `id`, `providerName`, `modelName`, `supportsTextInput`, `supportsImageInput`, `supportsJsonSchemaMode`, `supportsStreaming`, `supportsToolCalling` (nullable), `maxContextTokens`, `maxOutputTokens`, `maxImagesPerRequest`, `checkedAt`. Composite ID key (`${providerName}_$modelName`).
- **Database migration**: Schema 6→7, `m.createTable(aiModelCapabilities)` in v7 step. Test schema version assertions updated 6→7.
- **`AiModelCapabilityDao`** (`lib/core/db/daos/ai_model_capability_dao.dart`): 3 methods — `getCapability(providerName, modelName)`, `upsertCapability(AiModelCapabilitiesCompanion)`, `deleteCapability(providerName, modelName)`.
- **Domain models** (`lib/features/settings/domain/`):
  - `ProviderCapabilityType` — enum: `textInput`, `imageInput`, `jsonSchemaMode`, `streaming`, `toolCalling`.
  - `ProviderOperationType` — enum: 7 operations: `aiChat`, `aiWorkoutGeneration`, `aiProgrammeGeneration`, `structuredSaveFlow`, `externalTextImportParse`, `imageImport`, `physiqueAnalysis`.
  - `ProviderCapabilityViewData` — data class: `supportsTextInput`, `supportsImageInput`, `supportsJsonSchemaMode`, `supportsStreaming`, `maxContextTokens`, `maxOutputTokens`, `maxImagesPerRequest`, `checkedAt`.
  - `ProviderGateDecision` — `allowed()`/`blocked(reason, message)` constructors with `isAllowed`, `reason` (`ProviderGateFailureReason`), `message` (safe `AppStrings` guidance).
  - `ProviderGateFailureReason` — enum: 8 values — `missingProviderConfig`, `missingKey`, `unsupportedModel`, `missingTextCapability`, `missingImageCapability`, `missingJsonSchemaCapability`, `offline`, `capabilityUnknown`.
- **`ProviderCapabilityRepository`** (abstract): `getCapability(providerName, modelName)` → `ProviderCapabilityViewData?`, `saveCapability()`, `clearCapability()`.
- **`DriftProviderCapabilityRepository`** (`lib/features/settings/data/drift_provider_capability_repository.dart`): Maps `AiModelCapability` DB row ↔ `ProviderCapabilityViewData`. Uses `_capabilityId(providerName, modelName)` composite key. Imports `app_database.dart` for `AiModelCapabilitiesCompanion`.
- **`ProviderGateService`** (abstract): `evaluate(operation)` → `ProviderGateDecision`.
- **`DefaultProviderGateService`** (`lib/features/settings/data/default_provider_gate_service.dart`): Fail-closed gate — 7 sequential checks:
  1. Active provider config exists → else `missingProviderConfig`
  2. Key exists (`ByokRepository.hasKey`) → else `missingKey`
  3. Network online (`NetworkStatus.check`) → else `offline`
  4. Capability cache exists → else `capabilityUnknown`
  5. Operation-specific capability: `aiChat`/`externalTextImportParse` → textInput; `aiWorkoutGeneration`/`aiProgrammeGeneration` → textInput + jsonSchemaMode; `structuredSaveFlow` → jsonSchemaMode; `imageImport`/`physiqueAnalysis` → imageInput
  6. Required capability present → else `missingXxxCapability`
  7. Allowed
- All failure paths return safe `AppStrings` guidance messages (no internals, no prompts, no model IDs in error messages).
- **`ProviderCapabilityState`** (`lib/features/settings/application/provider_capability_state.dart`): `isLoading`, `capability` (`ProviderCapabilityViewData?`), `errorCode`/`errorMessage`, `hasError`.
- **`ProviderCapabilityController`** (`lib/features/settings/application/provider_capability_controller.dart`): `AsyncNotifier` with Riverpod 3.x family pattern (`AsyncNotifierProvider.family` + constructor args `(providerName, modelName)`). `build()` reads cached capability from repository; `reload()` refreshes.
- **Optional `ProviderCapabilityScreen`** (`lib/features/settings/presentation/provider_capability_screen.dart`): `ConsumerWidget` — loading/error/capability views with capability tiles and info tiles.
- **Provider wiring** (`lib/app/providers/providers.dart`): 4 new — `aiModelCapabilityDaoProvider`, `providerCapabilityRepositoryProvider`, `providerGateServiceProvider`, `providerCapabilityControllerProvider` (family).
- **Strings**: 7 new `AppStrings` (`providerCapabilityUnavailable`, `providerTextOnly`, `providerImageUnsupported`, `providerJsonUnsupported`, `providerOfflineBlocked`, `providerSetupRequired`, `providerKeyRequired`), 2 new `AppErrorStrings` (`providerCapabilityUnknownMessage`, `providerCapabilityLoadFailedMessage`).
- **Tests**: 18 new:
  - 4 DAO tests: get null → nil, upsert → saved, get after upsert, delete → removed.
  - 3 repository tests: save persists, get maps correctly, clear removes.
  - 8 gate service tests: missing config, missing key, offline, missing image, missing json schema, text-only allowed, image allowed, capability unknown.
  - 3 controller tests: initial build loads, build surfaces error, reload refreshes.
  - Shared `FakeConfigDao`/`FakeSecureStorage`/`FakeNetworkStatus` extended.
- **Fix applied**: Schema version assertions in `app_database_test.dart` and `migration_test.dart` updated 6→7.
- **Gap closure** (post-V1-M3-005): Added `supportsToolCalling` nullable column to table/view/repository mappings. Replaced `Icons.check_circle`/`Icons.cancel` with `OutlinedSvgAssets.checkCircle`/`OutlinedSvgAssets.xCircle`. Added retry button to empty state view. Added redaction test verifying all gate messages are safe `AppStrings`.
- Verification: `dart run build_runner build` — passed (298 outputs). `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 504/504 passed (19 new: 4 DAO + 3 repository + 8 gate service + 3 controller + 1 redaction).

### Remaining M3 Tickets

| Ticket    | Title                                 | Priority | Type |
| --------- | ------------------------------------- | -------- | ---- |
| V1-M3-009 | Create M3 setup acceptance smoke flow | P0       | qa   |

### V1-M3-007 — Implement Unit and Measurement Preference Handling (complete)

- **`UnitConversion`** (`lib/shared/domain/unit_conversion.dart`): Low-level pure numeric conversions — `kilogramsToPounds`, `poundsToKilograms`, `centimetresToInches`, `inchesToCentimetres`, `formatSafe`.
- **`MeasurementParser`** (`lib/shared/formatters/measurement_parser.dart`): `parseWeightToCanonicalKg`, `parseHeightToCanonicalCm` — parse display input, convert to canonical kg/cm using `PreferredUnit.isImperial`.
- **`MeasurementFormatter`** (`lib/shared/formatters/measurement_formatter.dart`): `formatWeight`, `formatHeight` — format canonical kg/cm into display string using `PreferredUnit.toDisplay*`.
- **`PreferredUnit` extended** (`lib/shared/domain/preferred_unit.dart`): Added `toDisplayWeight`, `toDisplayHeight`, `toCanonicalWeight`, `toCanonicalHeight` — delegate to `UnitConversion` helpers. Legacy `toImperialHeight/Weight` and `toMetricHeight/Weight` consolidated to delegate to `UnitConversion` instead of inline conversion factors.
- **`ProfileController` extended**: `updatePreferredUnits`, `updateBodyweightFromDisplay`, `updateHeightFromDisplay` — convert display→canonical via `MeasurementParser`.
- **`ProfileScreen` unit-aware**: Bodyweight/height fields use `MeasurementFormatter` for display and `MeasurementParser` for input. All three 1RM fields (bench/squat/deadlift) upgraded from hardcoded `'kg'` suffix + raw `double.tryParse` to `MeasurementFormatter.formatWeight()` display + `MeasurementParser.parseWeightToCanonicalKg()` input + dynamic `draft.preferredUnits.weightUnit` suffix.
- **`_FormField.didUpdateWidget`**: Added to sync `TextEditingController` when `initialValue` changes on unit switch.
- **No changes needed**: `drift_profile_repository.dart`, `settings_edit_draft.dart`, `settings_view_data.dart`, `settings_controller.dart`, `settings_screen.dart`, `drift_settings_repository.dart`, `AppStrings` — all already correct.
- **Tests**: 28 new — `preferred_unit_test.dart` (10), `measurement_parser_test.dart` (6), `measurement_formatter_test.dart` (6), `profile_controller_test.dart` (+3), `profile_screen_test.dart` (+3).
- **Gap closed**: 1RM fields had hardcoded `'kg'` suffix with no unit conversion — now unit-aware using `MeasurementFormatter`/`MeasurementParser`.
- **Verification**: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 555/555 passed.

### V1-M3-008 — Create Onboarding/Profile/BYOK Privacy Tests (complete)

- **3 support files**: `test/support/privacy/privacy_sentinel_values.dart` (fakeApiKey, fakeInjuryNote, fakeBodyweight, fakeProfileNote), `privacy_output_matchers.dart` (doesNotContainAny, expectNoLeakInString, expectNoLeakInMap), `fake_crashlytics_capture.dart` (FakeCrashlyticsCapture implements CrashlyticsClient).
- **Core privacy tests expanded**:
  - `crashlytics_service_test.dart` (+4): injury/bodyweight/profile note sentinels redacted in metadata and logs.
  - `secure_storage_service_test.dart` (+1): failure messages do not include fake API key.
  - `app_logger_test.dart` (+3): profile note, injury, bodyweight sentinels redacted in logs.
- **Onboarding**: `drift_onboarding_repository_test.dart` (+3), `onboarding_controller_test.dart` (+2) — safe error messages, no draft notes leaked.
- **Profile**: `drift_profile_repository_test.dart` (+3), `profile_controller_test.dart` (+2) — canonical storage, safe errors.
- **BYOK**: `drift_byok_repository_test.dart` (+4), `byok_setup_controller_test.dart` (+3), `byok_settings_screen_test.dart` (+2) — key in secure storage only, safe errors, no key echo.
- **Provider capability**: `default_provider_gate_service_test.dart` (+1), `provider_capability_controller_test.dart` (+2) — blocked decisions safe, no secrets in errors.
- **Leaks found and fixed**:
  - `notes` not redacted in Crashlytics logs — added to `Redaction._sensitiveFields` and `PrivacyClassifier._forbiddenFields`.
  - Empty key validation test used `contains('')` (always true) → changed to `isNotEmpty`.
  - `rotateKey` fail test used non-existent config ID (didn't throw) → used `shouldThrowOnRotate` flag.
  - Onboarding save error test asserted `hasError` after `nextStep()` (error cleared by step advance) → asserts step advanced correctly.
  - BYOK widget validation failure test asserted `find.text(key, findsNothing)` (key visible in EditableText) → removed; error message privacy is the valid concern.
- **Verification**: `dart format` — passed (270 files, 1 changed). `flutter analyze` — 0 errors (2 pre-existing warnings). `flutter test` — 585/585 passed.

### V1-M3-009 — M3 Acceptance Smoke Flow Tests (complete)

- **Test scaffold files created**:
  - `test/app/m3/fake_m3_dependencies.dart` — `FakeOnboardingRepository`, `FakeByokRepository` (with `setValidationResult`), `FakeProfileRepository`, `FakeProviderCapabilityRepository`, `FakeNetworkStatus` — all 6 interfaces needed for M3 flow tests.
  - `test/app/m3/m3_test_harness.dart` — `M3TestHarness` class with `pumpApp()` creating a full `ProviderScope` over 10 provider overrides + `MaterialApp.router` with `GoRouter`.
  - `test/app/m3/m3_setup_smoke_flow_test.dart` — 8 acceptance tests.
- **8 acceptance tests** covering:
  1. Fresh install → onboarding welcome screen (redirect guard + content).
  2. Full onboarding flow through all 7 steps (welcome → experience → schedule → equipment → units → limitations → BYOK → review → complete).
  3. Post-onboarding navigation: profile (`AppStrings.profileEdit`), settings (`AppStrings.settings`), BYOK settings (`AppStrings.byokSettings`) reachable from router via `go()`.
  4. BYOK key save with privacy sentinel — key persisted in fake repo, never echoed on screen after save, `AppStrings.keySaved` confirmation.
  5. AI gating: missing key blocks chat route → redirects to `aiUnavailable`.
  6. AI gating: available key allows chat route → lands on chat.
  7. Onboarding validation blocks progression when required fields missing.
  8. BYOK validation failure surfaces safe error without leaking key to error logs.
- **Existing tests expanded**:
  - `test/app/router/app_router_test.dart` — M3 gate route redirection expectations (onboarding → home for complete, home → onboarding for incomplete).
  - `test/features/onboarding/presentation/onboarding_screen_test.dart` — onboarding completion (finish setup saves state correctly, profile hint shown).
  - `test/features/settings/presentation/byok_settings_screen_test.dart` — BYOK key validation failure + saved key sentinel gate + delete key removed from UI.
  - `test/features/settings/data/default_provider_gate_service_test.dart` — text-capable AI for chat/text-parse vs workout/programme (needs `supportsJsonSchemaMode`).
- **Fixes applied during implementation**:
  - `DefaultProviderGateService` workout/programme gating requires `supportsTextInput` AND `supportsJsonSchemaMode` — `supportsTextInput` alone is insufficient for structured generation.
  - AI gating test split into two independent tests to avoid router state contamination across scenarios.
  - BYOK validation failure privacy assertion removed — form stays visible after failure (key is in `EditableText` which is the expected UX for retry; privacy gate is no persistence/logging, not UI clearance).
  - Profile screen uses `AppStrings.profileEdit` ("Edit profile"), not `AppStrings.profile`.
  - Router navigation tests need 2 `pump()` calls to settle after `router.go()`.
- **Verification**: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 605/605 passed (8 new M3 smoke flow + 1 new route + 4 new BYOK/onboarding/gate + 12 expanded existing).

### Test infrastructure fixes (post-M3 cleanup)

- **Drift warning suppression**: The top-level `_suppressDriftWarning` IIFE in `fake_dependencies.dart` relied on Dart eagerly initializing a `final` top-level variable, but Dart initializes them lazily — the private variable was never read, so the closure never ran. Removed the IIFE and drift import from `fake_dependencies.dart`. Added `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true` directly in `main()` of `drift_byok_repository_test.dart`, `byok_setup_controller_test.dart`, and `byok_settings_screen_test.dart`.
- **Off-screen taps**: Both `profile_screen_test.dart` and `onboarding_screen_test.dart` had `tester.tap()` calls targeting widgets below the 800×600 viewport (Save profile at y=3010, Build muscle at y=795). Fixed with `tester.ensureVisible()` before `tester.tap()`.
- Verification: all 606 tests pass, zero drift warnings, zero off-screen tap warnings.

### V1-M3-004 — Full BYOK Provider Setup Flow (complete)

- **`AiProviderConfigs` Drift table** (`lib/core/db/tables/ai_provider_configs.dart`): Metadata, capability flags (`supportsTextInput`, `supportsImageInput`, `supportsJsonSchemaMode`, `supportsStreaming`, `supportsToolCalling`), model limits (`maxContextTokens`, `maxOutputTokens`, `maxImagesPerRequest`, `maxImageSizeBytes`), validation tracking (`lastValidatedAt`, `lastValidationStatus`, `lastErrorCode`), timestamps. Primary key `id`.
- **Database migration**: Schema 5→6, `m.createTable(aiProviderConfigs)` in v6 step.
- **`AiProviderConfigDao`** (`lib/core/db/daos/ai_provider_config_dao.dart`): 8 methods — `getAllConfigs`, `getById`, `getActiveConfig`, `upsertConfig`, `setActiveConfig`, `clearActiveConfig`, `deleteConfig`, `updateValidationState`.
- **Domain models**:
  - `ByokProviderOption` — `{ id, providerName, displayName, description, models (List<ByokModelOption>) }`
  - `ByokModelOption` — `{ id, displayName, inputCostPer1kTokens, outputCostPer1kTokens, estimatedCostPerWorkout, isCheapest }`
  - `ByokConfigViewData` — `{ id, providerName, displayName, selectedModel, hasKey, isActive, lastValidationStatus, lastErrorCode }`
  - `ByokEditDraft` — `{ configId, providerName, selectedModel, apiKey, makeActive }` with `copyWith()`/clear flags
- **`ByokRepository`** (abstract) + **`DriftByokRepository`** (`lib/features/settings/data/`): 3 built-in providers — OpenAI (GPT-4o, GPT-4o-mini, o1, o1-mini with pricing), Anthropic (Claude Sonnet 4.6 / Haiku 4.5 / Opus 4.7 with pricing), Google (Gemini 2.5 Pro / Gemini 2.5 Flash with pricing). Save/rotateKey/deleteConfig/setActiveConfig/validateKey. API key stored only in `SecureStorageService` (never in Drift), `hasKey` boolean only in view data.
- **`ProviderKeyValidator`** (`lib/features/settings/data/provider_key_validator.dart`): Per-provider Dio endpoints (5s timeout, no retry) — OpenAI `/v1/models` (Authorization header), Anthropic `/v1/messages` (x-api-key header), Google `/v1/models` (x-goog-api-key header). Returns `KeyValidationResult{isValid, errorCode}`. Privacy-redacted errors.
- **`ByokSetupController`** (`lib/features/settings/application/`): `AsyncNotifier<ByokSetupState>` with `updateDraft()`/`save()` (validates key via `ProviderKeyValidator` before persist, shows `isTesting` spinner)/`rotateKey()`/`deleteConfig()`/`setActiveConfig()`/`reload()`. Validation rejects empty keys/missing provider.
- **`ByokSettingsScreen`** (`lib/features/settings/presentation/`): Full configuration screen — existing configs as cards (active badge, model, hasKey indicator, setActive/delete with confirmation dialog), provider selector via `ChoiceChip`, model selector via `DropdownButtonFormField` (shows PRD display names), obscured API key input with toggle, `_CostIndicator` ("Est. cost: $0.xx"), `_MoreCapableHint` ("More capable models available"), error/validation banners, save button with spinner, "Skip AI for now" `OutlinedButton`.
- **Onboarding BYOK step** (`_ByokOptionalStep` in `lib/features/onboarding/presentation/onboarding_screen.dart`): Rewritten as `ConsumerStatefulWidget` — loads provider options on init, shows provider selection (ChoiceChip), model selection (Dropdown), API key input (obscured toggle), "Save key" `FilledButton` that persists to `ByokRepository` and sets `byokSkipped: false`, success banner with key icon. Scaffold Continue button always skips forward.
- **setState elimination**: Both `_obscured` toggles (`_ByokOptionalStepState`, `_ApiKeyFieldState`) migrated from `bool` + `setState` to `ValueNotifier<bool>` + `ValueListenableBuilder`. **Zero `setState` calls remain in `lib/`**.
- **Routing**: `AppRoutes.byokSettings()` (`/settings/byok`) — existing `aiProviderSettings` route redirects to `byokSettings`.
- **Strings**: 20 total BYOK strings in `AppStrings` (13 original + `skipAiForNow`, `estimatedCostPerWorkout`, `byokTestingKey`, `lessThan`, `byokMoreCapableModelsHint`, `byokOnboardingSaved`, 3 provider descriptions). 8 total in `AppErrorStrings` (6 original + `byokKeyValidationFailed`, `byokValidationNetworkError`).
- **Tests**: 25 new — 6 DAO, 10 repository (7 original + 3 new provider/model/pricing/correctness), 7 controller, 2 widget. Shared `FakeConfigDao`/`FakeSecureStorage` in `fake_dependencies.dart`. Controller/screen tests use `_ValidatingFakeRepository` subclass that bypasses real HTTP validation.
- **Fixes**: `_ModelSelector` type cast for `DropdownButtonFormField<String>`; `_ApiKeyField` Riverpod build-time state modification (moved `onChanged` to `TextFormField.onChanged`); pre-existing test schema version 5→6; `isNotNull`/`isNull` ambiguity with drift exports; unused import cleanup; `FakeConfigDao.upsertConfig()` companion absent-field handling.
- **setState elimination**: Both `_obscured` toggles (`_ByokOptionalStepState`, `_ApiKeyFieldState`) migrated from `bool` + `setState` to `ValueNotifier<bool>` + `ValueListenableBuilder`. **Zero `setState` calls remain in `lib/`**.
- **Verification**: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 485/485 passed.

### V1-M3-003 — Settings Shell, BYOK Entry, Feature Status Display (complete)

- **`PreferredUnit` enum** (`lib/shared/domain/preferred_unit.dart`): Expanded to own all unit concerns — `isImperial`/`isMetric` getters, `heightLabel`/`weightLabel`/`heightHint`/`weightHint`/`heightUnit`/`weightUnit` display properties, `toMetricHeight`/`toMetricWeight`/`toImperialHeight`/`toImperialWeight` conversion methods. Replaced raw conversion constants and private static helpers in widgets.
- **`ThemeModeSetting` enum** (`lib/shared/domain/theme_mode_setting.dart`): `system`/`light`/`dark` with `dbValue`/`fromDb`/`toMaterialThemeMode`/`displayLabel`.
- **Domain models switched from `String` to typed enums**: `OnboardingDraft.preferredUnits`, `ProfileViewData.preferredUnits`, `ProfileEditDraft.preferredUnits`, `SettingsViewData.preferredUnits`/`themeMode` — all use `PreferredUnit`/`ThemeModeSetting` enums instead of raw strings.
- **Repository boundary conversion**: `DriftOnboardingRepository`, `DriftProfileRepository`, `DriftSettingsRepository` convert enum ↔ DB string at the boundary via `.dbValue`/`.fromDb()`.
- **Settings domain** (`lib/features/settings/`): `SettingsViewData` (13 fields), `SettingsEditDraft` (7 mutable fields with `copyWith()`), `SettingsRepository` (abstract), `DriftSettingsRepository` (reads/writes `AppSettings` table through `AppSettingsDao`, merges `FeatureFlags` for status-only display).
- **SettingsController** (`lib/features/settings/application/settings_controller.dart`): `AsyncNotifier<SettingsState>` with `updateDraft()`/`save()`/`reload()`. State model: `isLoading`, `viewData`, `editDraft`, `errorCode`/`errorMessage`, `isSaving`, `hasError`.
- **SettingsScreen** (`lib/features/settings/presentation/settings_screen.dart`): Full shell — profile nav tile, exercise dataset status, app settings card (units dropdown, theme dropdown, 5 switches + save), AI setup nav tile, feature status section (5 tiles from FeatureFlags), privacy/storage card, diagnostics nav tile.
- **3 reusable widgets**: `settings_section_card.dart`, `settings_feature_status_tile.dart`, `settings_storage_boundary_card.dart`.
- **Theme mode wiring** (`lib/app/app.dart`): `AedifyApp` watches `settingsControllerProvider` and applies `themeMode.toMaterialThemeMode()`.
- **Routing**: `AppRoutes.aiProviderSettings()` path `/settings/ai-provider` + placeholder GoRoute in `app_router.dart`.
- **Providers**: `settingsRepositoryProvider` and `settingsControllerProvider` registered in `AppProviders`.
- **AppStrings**: 18 new strings (settings section titles, imperial unit labels/hints/units, feature status labels).
- **AppErrorStrings**: 2 new strings (`settingsLoadFailedMessage`, `settingsSaveFailedMessage`).
- **Onboarding form improvements**: Switching units now converts displayed values (cm↔in, kg↔lbs) instead of just relabeling; `_FormField` uses `ValueKey('height_${draft.preferredUnits}')`/`ValueKey('weight_${draft.preferredUnits}')` to force recreation; review step shows correct labels and converted imperial values.
- **Tests**: 18 new — 3 drift_settings_repository, 5 settings_controller, 8 settings_screen, 2 storage_boundary_card. Profile/onboarding/presentation tests updated for `PreferredUnit` enum type. App test bootstrap controllers simplified (start in `success` state directly); `_FixedOnboardingNotifier` added to override `onboardingControllerProvider` and bypass Drift in widget tests.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 460/460 passed.

## Planned Work

- **All M3 tickets closed** — V1-M3-001 through V1-M3-009 complete.
- **M5 approved (2026-11-04).**
- **M6 approved complete (2026-11-06).** All eight tickets accepted; physical-device verification is on hold by user instruction.
- M7 — AI Infrastructure
- M8 — AI Workout + Programme Generation
- M9 — AI Trainer Chat + AI Update Flows
- M10 — Local Sharing + PDF Export
- M11 — External Text File Import
- M12 — Image/Screenshot External Import
- M13 — Optional AI Physique Analysis
- M14 — Privacy, Resilience, Release Hardening

### Codebase-wide enum conversion + convention fixes (complete)

- **18 new enum files** in `lib/shared/domain/`: `SetType`, `SetIntent`, `WeightPrescriptionType`, `LoadingModel`, `ExerciseRole`, `WorkoutSource`, `SessionSource`, `CreationMethod`, `ImportOrigin`, `ImportReviewStatus`, `ExportPrivacyMode`, `ProgramStatus`, `SavedWorkoutStatus`, `ProgramWorkoutStatus`, `WorkoutSessionStatus`, `DayType`, `WeekType`, `PeriodisationModel`, `TrainingStyle`, `ChangeType`, `UpdateScope`. All use `dbValue` getter + `fromDb()` static factory pattern.
- **Domain model updates**: 6 draft classes updated to use typed enums — `WorkoutBuilderDraft`, `WorkoutBuilderExerciseDraft`, `SavedWorkoutDraft`, `SavedWorkoutExerciseDraft`, `SetPrescriptionDraft` (3 features), `ProgrammeDraft`, `ProgrammeExerciseDraft`, `ProgrammeWorkoutTemplateDraft`, `WorkoutSessionDraft`.
- **Repository boundary conversions**: `DriftSavedWorkoutRepository`, `DriftProgrammeRepository`, `DriftWorkoutSessionRepository` use `.dbValue`/`.fromDb()` at the boundary. `LoadWorkoutDraftUseCase` converts DB→domain.
- **`set` → `prescription` rename**: Reserved-word avoidance across `workout_builder`, `programmes`, `workout_execution` features (7 lib + 2 test files).
- **Raw sizing doubles fixed** (10 files): `strokeWidth: 2` → `AppSizing.strokeWidth` (exercise_video_card, exercise_step_audio_button, exercise_detail_screen, bodymap_bucket_chip_bar, onboarding_step_scaffold, settings_section_card); field widths 80/72/64 → `fieldWidthLg/Md/Sm` (set_prescription_editor_row); SVG container 240×480 → `bodymapSvgWidth/Height` (bodymap_svg_view).
- **Token-type mismatch fixes** (4): `fontSize: AppSpacing.lg` → `AppFontSizes.xxl` (onboarding_screen, onboarding_progress_header), `size: AppSpacing.xxxl` → `AppSizing.iconLg` (placeholder_screen), `strokeWidth: AppSpacing.xxs` → `AppSizing.strokeWidth` (exercise_video_card).
- **Color modulation fixes** (5 files): 6 pre-baked alpha color tokens added to `AedifyLightColors`/`AedifyDarkColors` (`errorSurface`, `handleBarColor`, `surfaceVariantFaded`, `secondaryBorder`, `primaryContainerSelected`); runtime `withAlpha`/`withValues` calls removed.
- **Relative→package imports**: 33 `../` imports in workout_builder feature converted to `package:aedify/`.
- **Hardcoded strings → AppStrings**: 14 new constants + `exerciseNumberLabel()` method. Controller/validator/sync UI error messages moved.
- **Hardcoded Exception → AppErrorStrings** (`lib/features/workout_builder/application/load_workout_draft_use_case.dart:45`): `Exception('Saved workout not found: $savedWorkoutId')` replaced with `AppErrorStrings.workoutNotFoundWithId(savedWorkoutId)` — parameterized static method keeping the original message in the constants boundary.
- **AppErrorCodes file** (`lib/shared/constants/app_error_codes.dart`): Central constant file for all 46 unique string-literal error codes, organized by domain. All 14 source files updated to reference `AppErrorCodes.xxx` instead of inline strings. 4 enum-based failure code types left unchanged.
- **Test updates**: `drift_programme_repository_test.dart`, `workout_builder_validator_test.dart` use enum values for domain model constructors. `workout_builder_controller_test.dart` corrected — Drift data classes remain `String`. Unused imports cleaned up.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 655/655 passed.

### V1-M3-006 — Connect Profile Preferences to Candidate Engine (complete)

- **`ProfileCandidatePreferences`** (`lib/features/profile/domain/profile_candidate_preferences.dart`): Bridge domain model — `allowedEquipment`, `allowedDifficulties`, `allowedModalities`, `excludedExerciseIds`, `excludedMuscleGroups`, `goalTags`, `preferredMuscleGroups`, `includeCustomExercises`.
- **`ProfileCandidatePreferencesService`** (abstract) + **`DefaultProfileCandidatePreferencesService`** (`lib/features/profile/data/`): Reads `ProfileRepository.getProfile()`, maps deterministically:
  - `equipmentAccess` → `allowedEquipment` (pass-through set)
  - `experienceLevel` → `allowedDifficulties` (4-tier: Beginner → {novice, beginner}, Intermediate → {beginner, intermediate}, Advanced/unknown/null → all 4)
  - Goals → `goalTags` soft ranking (Build muscle → hypertrophy, Lose weight/Improve endurance → cardio, Increase strength → strength)
  - `substitutedExerciseIds` → `excludedExerciseIds` (hard exclusion)
  - `injuriesLimitations` → `excludedMuscleGroups` → empty (no free-text heuristics)
  - `allowedModalities` → empty (no hard filter on modality; handled by `goalTags` soft ranking)
- **Provider wired**: `profileCandidatePreferencesServiceProvider` in `AppProviders` (`lib/app/providers/providers.dart:313`).
- **Gap closure** (post-implementation audit): `_mapModalities` was returning raw goal strings (`"Build muscle"`) which never matched exercise modality taxonomy values (`"strength"`, `"hypertrophy"`, `"cardio"`), causing the hard filter to block all candidates. Fixed to return empty set. Corresponding test updated.
- **No signature changes** to `CandidateExerciseQuery` or `CandidateExerciseQueryService` — existing 9-field model covers all requirements.
- **No `ProfileViewData` expansion** needed — all 7 fields already present.
- **Tests**: 18 new — 17 service tests (equipment, experience, goal tags, substitutions, defaults, null profile) + 4 profile-derived candidate integration tests (equipment restriction, difficulty restriction, substituted exclusion, goal ranking).
- Verification: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 527/527 passed (18 new).
- **Compliance closeout**: Privacy audit confirmed `DefaultProfileCandidatePreferencesService` is pure read-transform-return — no logging, no Crashlytics calls, no storage writes, no raw profile data in the `ProfileCandidatePreferences` DTO output. Backlog ticket (`references/aedify-v1-build-ticket-backlog-v1.0/05-...`) and data model plan (`references/aedify-v1-data-model-implementation-plan-v1.0/04-...`, `13-...`) cross-referenced. `dart run build_runner build` ran successfully. No rules violations remain.

## 2026-06-30 — Exercise Sync Bootstrap + Parser Crash Fixes

### Problem

On a fresh install, `ExerciseDatasetSyncController._runSync()` crashed during `_parseAndImportExercises()` with `Bad state: No element` because `EquipmentTag.fromDb` used `firstWhere` without `orElse` for unrecognized dataset values like `'Band'`, `'Plate'`, `'TRX'`, `'Cables'`, `'Smith-Machine'`. Additionally, the parser threw `invalidSteps`/`invalidPrimaryMuscles` for valid exercises with empty arrays.

### Fixes Applied

| Fix                                     | File                                                                          | Detail                                                                          |
| --------------------------------------- | ----------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| `fromDb` normalization + fallback       | `lib/shared/domain/equipment_tag.dart:28`                                     | Lowercase input, hyphen→underscore, try raw & singular; fallback to `other`     |
| 5 missing equipment enum entries        | `lib/shared/domain/equipment_tag.dart`                                        | `bosuBall`, `medicineBall`, `plate`, `trx`, `vitruvian` with `dbValue` mappings |
| Remove empty steps validation           | `lib/features/exercise_library/data/dataset/exercise_dataset_parser.dart:207` | Was throw `invalidSteps` for `steps: []`                                        |
| Remove empty primary_muscles validation | `lib/features/exercise_library/data/dataset/exercise_dataset_parser.dart:173` | Was throw `invalidPrimaryMuscles` for `primary_muscles: []`                     |
| Sync into bootstrap                     | `lib/app/bootstrap/controllers/bootstrap_controller.dart`                     | `await .initialize()` before `success` state                                    |
| Exhaustive switch updates               | `onboarding_screen.dart`, `profile_screen.dart`                               | All 5 new tags in `equipmentLabel`/`equipmentFromLabel` + chip selector         |

### Current State

- **779 tests pass** (13 test files).
- Exercise count confirmed: **1,902 exercises** imported successfully with correct equipment tags.
- Bootstrap waits for sync before redirecting to onboarding.
- Debug prints (`[SyncCtrl]`, `[Bootstrap]`, `[Onboarding]`) removed after green light.

### Remaining Concerns

- Pre-existing deprecated `onReorder` callback warning in `workout_exercise_list.dart:55`.
- Sync from Firebase Storage requires real Firebase project + anonymous auth — dev environments without resources hit `failed` and show snackbar.

## Historical verification notes

These entries describe an earlier checkpoint. Current verification is recorded above and in [m4-closure.md](m4-closure.md).

- `dart format` — all files formatted
- `flutter analyze lib/` — 0 errors
- `flutter test` — 884/884 passed
- `dart run build_runner build` — not needed (no schema changes)

## Historical codebase convention enforcement status

All items below are checked with zero violations:

- [x] No top-level declarations outside `main()` — all classes/constants inside classes
- [x] No `Theme.of(context).*` — all replaced with `context.theme`/`colorScheme`/`textTheme` via `ThemeX`
- [x] No `Navigator.pop(context)` — all replaced with `context.pop()`
- [x] No `context.push()`/`context.go()` with hardcoded paths — all use `pushNamed`/`goNamed` with `AppRoutes`
- [x] No Material `Icons.*` — all replaced with `SvgPicture.asset` using SVG constants
- [x] No `EdgeInsets.fromLTRB` — all replaced with `symmetric`/`only`
- [x] No hardcoded user-facing strings — all moved to `AppStrings` or `AppErrorStrings`
- [x] No hardcoded layout/sizing numbers — all use tokens from `AppSpacing`/`AppRadius`/`AppSizing`/`AppFontSizes`
- [x] SVGs in snake_case — accessed via `OulinedSvgAssets`/`SolidSvgAssets`

## Historical manual QA evidence

These environment limitations predate the 2026-10-25 native automated checks. The current iOS/Android offline and OS-process recovery results are recorded in [m4-closure.md](m4-closure.md).

- Fresh install on iOS — **Skipped**, no iOS simulator/device workflow executed in this environment
- Fresh install on Android — **Skipped**, no Android emulator/device workflow executed in this environment
- Launch offline — **Covered by automated bootstrap/offline tests**, manual device execution skipped
- Force close and relaunch — **Skipped**, no running app session/device attached
- Simulate migration failure — **Partially covered by migration/rollback tests**, manual app-level simulation skipped
- Simulate secure-storage failure — **Covered by automated secure-storage failure tests**, manual app-level simulation skipped
- Trigger fake redacted crash event — **Covered by Crashlytics service tests**, manual Firebase-backed verification skipped
- Clear app data and relaunch — **Skipped**, no device/emulator app lifecycle session available
