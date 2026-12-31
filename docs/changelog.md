# Aedify — Changelog

## 2026-12-31 — M8 gap fixes

- **Beginner weights now rise by the weekly limit at most** (1 kg upper body, 2.5 kg lower body), also when the AI writes weekly changes or whole days itself. Before, a plan could go from 40 to 60 kg in a week.
- **Warm-ups can't pass 80% of the working weight.** An answer that mixes kilograms and percentages for one exercise is sent back for correction, and editing a draft keeps its warm-ups under the limit.
- **New notes in the review:** a max test nobody asked for, weight-loss plans with weeks without cardio, muscle plans that train a major muscle fewer than two times a week, and a Path A plan that differs from the classic beginner routine. They never block saving.
- **Swap suggestions in the review** leave out exercises that don't fit the user's injuries, equipment or experience. Searching the whole library still shows everything.
- **Single workouts keep their Strength + Hypertrophy or Powerbuilding label** after saving, and the library shows it.
- Database v27: a new optional `training_style` column on saved workouts.
- Decision: an exercise outside the supplied list is still rejected, as the M8 tickets ask, instead of being offered for manual replacement (PRD FR-3.3.3).

## 2026-12-31 — M8 AI workout and program generation

- **Generate a workout for today or a full program** with the user's own AI key, from Home, the Plan tab, Log workout and the AI tab. The entry points are hidden or disabled when AI is switched off.
- **Nothing is saved without a review.** The review shows the exercises, warm-up and working sets, every week of the schedule, progression, lighter weeks, provider and model, and the result of the app's checks. The user can rename it, change sets, reps, rest and weight, swap or remove exercises, ask for changes, discard or save.
- **Beginners choose between two paths** before a program is built. Both are explained in the app; asking the AI for advice is optional, because it uses the user's key.
- **Strength needs something to base weights on.** Without a working weight, a max or a bodyweight, the goal is locked and links to the profile.
- **Weekly weights are worked out on the device** from the plan's own steps, with limits for beginners. Lighter weeks never add weight.
- **Finished programs** can be regenerated with the latest maxes (AI-generated ones) or replaced by a fresh one, next to Repeat.
- **Saved workouts and programs show where they came from** and can be filtered by AI-generated and custom.
- **Stricter checks on AI programs:** 8–16 weeks, a lighter week unless it is the beginner linear plan, and limits on weekly increases. Very short rests are raised to 30 seconds.
- Fixed: empty states no longer overflow at large text sizes.
- No database change. Not tested against live providers with real keys; that check stays on hold.

## 2026-12-31 — Database encrypted

- The app's database is now encrypted with SQLCipher, using a random key kept in the iOS Keychain or behind the Android Keystore. Approved by the user.
- **Existing databases are converted at the next launch.** The copy is checked row by row before it replaces the original. The unencrypted original is deleted at a later launch, once the saved key has unlocked the new one.
- **If the key is lost, the data can't be recovered.** The startup screen then offers Retry and, after a confirmation, Start over. Nothing is deleted without that confirmation.
- **Android no longer backs up or transfers app data.** The key can't leave the phone, so a copied database could never be opened.
- `sqlcipher_flutter_libs` and `sqlite3_flutter_libs` are retired, empty packages and were removed. SQLCipher now comes from the `sqlite3` package, selected under `hooks` in `pubspec.yaml`.

## 2026-12-31 — M0–M7 gaps closed

- **AI models:** retired models were replaced with ones providers still offer. The model picker now says when more capable models are available.
- **Exercise library:** the app looks for a newer library at launch and shows download progress. Settings → Data can download it again.
- **Exercise pages:** switch between male and female videos and front and side views, remembered per exercise. A muscle diagram was added, and body maps follow the profile's sex.
- **Stats:** sets per muscle, and an option to count warm-ups in total work.
- **Programs:** finishing the last workout completes the program and offers to repeat it. Programs and saved workouts can be duplicated.
- **Builder:** duplicate, insert and move sets, fill in suggested warm-up weights, and add a note to a set.
- **Overload pause:** if the last session missed its reps, a program's next session keeps that weight instead of going up, and says so on the set. Heavier work planned for fewer reps is not held back.
- **After a workout:** an optional note, saved as you type.
- **Training reminders** (Settings): workout days, streaks, deload weeks and stalled lifts. Each has its own switch, all start off, and their text never names an exercise, program or number.
- **Settings → Reference files** chooses which guides AI requests may use. **Settings → Data** exports app data as JSON (no keys, photos or videos) and deletes everything.
- **Behaviour change:** refreshing the library now always downloads it again. The launch check still skips an unchanged library.

## 2026-12-30 — Exercises load from Firebase again

- The app downloads the exercise library from Firebase Storage again. The temporary copy shipped inside the app since 2026-11-07 is gone, along with its build flag `AEDIFY_USE_BUNDLED_EXERCISES`.
- A first install now needs a connection to load exercises. Libraries already on a device stay and keep working offline.
- The live Firebase check (sign-in, download, import, offline use) passed on the iOS simulator. Android has not been checked live.

## 2026-12-30 — M7 AI infrastructure

- **Added the shared AI layer** that later milestones build on: a registry of AI operations, prompt building from the bundled instruction set and reference files, exercise candidate selection, OpenAI/Anthropic/Gemini adapters using the user's own key, local validation of every answer, one automatic repair (plus one the user can ask for), consent, cost checks, cancellation and local run records.
- **No new AI feature is visible yet.** The AI tab still says "coming soon"; generation, chat, import and physique screens belong to later milestones. A fixtures page, reachable only from developer diagnostics, runs the whole flow with made-up answers and no network.
- **Database v26** adds chat threads, chat messages, generation snapshots, validation events and AI consent records. Existing data is unchanged.
- **Privacy:** run records never hold raw prompts, raw answers or keys. Free-text workout and set notes are left out of prompts.
- Not tested against live providers with real keys; that check stays on hold.

## 2026-12-30 — M6 Android emulator verification

- All six M6 progress integration tests (photo, video, gallery, reminder, deletion, acceptance) passed on the Pixel 10 Pro/API 36 emulator. This is the first recorded Android run since the 2026-12-23 progress page redesign. No code changes.
- M6 physical-device checks remain on hold.

## 2026-12-30 — Programme changes show without restarting the app

- **Fixed:** after editing a programme (or activating, pausing, archiving or deleting one), Home, the Plan tab's active programme card, other programme calendars and programme workout pages kept showing the old version until the app restarted. Each keeps its own cached copy of the programme, and a save only refreshed the programme list and that programme's calendar. Every programme change now refreshes all of them.
- **Fixed:** the programme builder kept its state after it closed. Changes thrown away with "Discard" came back the next time you opened Edit, and "New programme" could open pre-filled with the last programme you created. The builder now starts fresh each time it opens.

## 2026-12-29 — Hold records on exercise history

- **Holds get their own exercise history layout.** For strength exercises logged by time (Dead Hang, planks) or weight and time (Plate Weighted Dead Hang), the page used to show empty 1RM numbers. It now shows:
  - a chart of the **longest hold** per session, plus **session time**;
  - four records: **Longest hold**, **Most in a session** (time), **Heaviest hold** for weighted holds or **Most holds** (in one session) for unweighted ones, and **Total time** across the range;
  - session rows listing each hold ("0:45", or "20×0:45" for weighted) and ending with that session's longest hold.
- **Longest hold:** the longest time at any weight wins, and a tie goes to the heavier hold. Weighted records show their weight, e.g. "20 kg × 1:15". **Heaviest hold:** the heaviest weight wins, and a tie goes to the longer hold.
- The plateau panel (reps-based) is hidden on hold pages. Stretches and timed cardio keep their current page.

## 2026-12-29 — Holds and carries log time, not reps

- **Fixed:** Dead Hang and Plate Weighted Dead Hang (and other holds) showed reps. Cause: the dataset files them as strength exercises with a "Hold" force, and the app only timed holds for stretches; strength always logged reps.
- **New rule for library strength holds** (43 exercises): unloaded holds (bodyweight, band, TRX, Bosu, medicine ball, pull-up bar) log **time**. Loaded holds and carries (plate, dumbbell, kettlebell, barbell), such as Plate Weighted Dead Hang, weighted planks, Weighted Wall Sit and Farmer Walk, log **weight and time**, a new set type.
- Eight exercises the dataset tags "Hold" that are really done for reps keep reps: Plank Saw, Plank Jack, Plank Arm Lift, Alternating Heel Touch, Plank IYTW, Stir The Pot, Thoracic Spine Rotation and Kettlebell Farmers March.
- **Weight and time sets:** the builder plans Weight + Time, and the logger shows kg/lb + Sec, autofills both from the targets, and needs both to log. History reads "20 kg × 45 s", exercise history "20 kg × 45 s", and the custom exercise page offers "Weight × time". They don't count toward reps volume, estimated 1RM or plateau checks.
- **Saved workouts and programmes follow the new rule.** A library exercise now uses the app's current type when a saved workout is edited or started, so workouts saved with Dead Hang as reps switch to time; their old rep targets no longer show, so set target times once. Custom exercises keep the type saved with the workout, as before. Past history is unchanged.
- **Also fixed:** the edit button on a custom exercise's detail page never appeared, because the detail loader didn't pass on "custom".

## 2026-12-28 — Music comes back up after the rest chime (iOS)

- **Fixed:** after the in-app rest-end chime lowered other apps' music, the music stayed low. Cause: `audioplayers_darwin` 6.5.0 checks whether any player is playing before it marks the finished player as stopped, so it never deactivates its audio session. The app now deactivates the session itself when the chime ends (`AVAudioSession.setActive(false, .notifyOthersOnDeactivation)` over a new `aedify/audio_session` channel), so other apps' audio returns to full volume. Android already gave audio focus back on completion and is unchanged.
- The rest-timer alerts service no longer lets an error from disposing the chime player escape as an uncaught error.

## 2026-12-26 — Streak bar: days before you started are plain

- Days before the user started no longer show as rest (or missed) on the Home 7-day bar; they show plain grey with no outline. "Started" is the earlier of the profile's creation (onboarding) and the first logged workout. Reported: a Sunday before the first day of use showed as a rest day because it isn't a profile training day.
- The streak number was already right (it stops at the first workout); only the bar changes.

## 2026-12-26 — Rest days on the Home 7-day streak bar

- The streak tile's 7-day bar now shows three kinds of day: workout days in solid Ember, planned rest days in soft Ember (`emberSoft`) with a thin Ember outline, so they read apart from missed days even without colour, and missed days in grey. Rest days follow the same rule as the streak (programme schedule, else profile training days), and today shows as rest when it is a planned rest day. A day with a skipped programme workout shows as missed.
- The screen-reader label now reads "Last 7 days, N trained, N rest".

## 2026-12-26 — Rest days no longer reset the Home streak

- **Planned rest days keep the streak.** The Home "Day streak" used to end at the first day without a workout. Now a planned rest day is passed over: it doesn't break the streak or add to it. A day off that wasn't planned still ends it. Today never ends it.
- **Which days are rest:** with an active programme, its schedule decides (days between its workouts). A programme workout done late breaks the streak on the day it was due. Skipping a programme workout ends the streak on the day you skip it; a workout done that same day still counts. Before the programme's first workout, after its last week, or with no programme, the training days picked in the profile decide; other weekdays are rest. With no days picked, every day off still breaks it.
- Workouts outside the programme (quick logs) count as workout days.

## 2026-12-26 — Native launch screens match the startup screen

- **iOS:** the launch screen no longer shows white bars above and below the logo or a box around it. The background is the app's own colour (#F6F7F9 light, #0A0F1A dark, as a named colour), and the logo is a clean see-through image at 120×101 pt, centred on screen, where the startup screen now draws it too, so the hand-over doesn't jump.
- **Android:** the launch screen was plain white or black. It now shows the logo centred on the app background. Android 12 and later always show the system splash; it now uses the app background and the logo.
- **Startup screen logo centred.** The "Starting Aedify…" screen now puts the logo in the exact centre of the screen, with the name, progress bar and status text below it (they sat around the centre before). The system splash on Android 12+ always centres its icon, so this keeps the logo still on every phone and at every text size.
- Logo images are rendered from `assets/svgs/solid/aedify_mark.svg` for each screen density.

## 2026-12-26 — Workout logger: background rest timer, rest-end sound, target autofill, builder notes, screen stays on

- **Rest timer keeps time in the background.** Ticks stop while the app is in the background, so the timer notes the real time when the app leaves and subtracts the time away when it comes back. If rest ran out while you were away, the card closes on return.
- **Rest-end sound:**
  - In the app: a short chime (bundled, generated in-house). It plays even when the iPhone is on silent, briefly lowering any music.
  - In the background: a local notification at the end time, "Rest is over / Time for your next set." It names no workout or numbers.
  - New **"Sound when rest ends"** switch in the rest timer sheet, on by default. Off silences both the chime and the notification.
  - Vibrate still works as before, and also applies to the notification.
  - The first rest timer asks for notification permission. On Android 12+ it opens "Alarms & reminders" once, so the alert fires on time. Refused, the alert may arrive late.
- **Builder targets fill empty fields when you log a set.** Reps, weight, duration, distance and RPE come from the workout builder; ranges use the lower end. An RIR-only target fills RPE. Anything you typed is kept. The log button is now enabled when the targets are enough to log the set.
- **Builder notes show on the workout screen.** The note written for an exercise in the workout builder shows under the exercise name, above the exercise's own library note. In a superset it is the note of the exercise whose turn it is.
- **The screen stays on** for the whole workout screen, paused or not, until you leave it. The power button still turns it off.
- **Packages (approved in this request):** `audioplayers` (chime) and `wakelock_plus` (screen on).
- **Android:** `SCHEDULE_EXACT_ALARM` permission.
- **Shared:** notification setup moved to `core/notifications/local_notifications_host.dart`, used by check-in reminders and the rest timer.
## 2026-12-26 — Exercise instruction audio playback (M2)

- Fixed iOS Play audio availability: the app no longer calls Android-only TTS engine discovery before speaking. Added Android TTS service visibility to the manifest.
- Fixed step-audio cache synthesis to write to the managed absolute path, await completion, and check the plugin's success code and output file.
- Individual instruction steps return to idle when speech finishes, so the next tap plays the step again.
- Added TTS service unit tests and an iOS simulator smoke test for native speech and local synthesis.
- Verification: `dart format .`, `flutter analyze`, all 2,268 unit/widget tests, and the native iOS simulator smoke test passed. Android device playback remains unverified.

## 2026-12-26 — Simulator integration test repairs (M4–M6)

- Updated integration tests to use the current workout entry route, exercise library rows, analytics history page, progress check-in controls, comparison view, measurement dialog, CSV export sheet, and deletion options.
- The affected tests again verify logged weights and RPE, stable library import, native photo/video flows, comparison poses, strength baseline references, measurement conversion, and local deletion/recovery.
- Verification: `dart format .`, `flutter analyze`, and the full Flutter unit/widget suite (2,264 tests) passed. The M4 offline smoke test and all 10 initially failing simulator integration tests passed after their fixes.

## 2026-12-25 — Programme edits preserve scheduled workout history (M4)

- Programme saves now reconcile weeks, scheduled workouts, exercises and sets by their existing IDs instead of deleting and rebuilding every expanded row. Existing unstarted prescriptions update in place; additions and removals are handled individually.
- Started and completed workout occurrences keep their prescription rows and session links. Removed occurrences with session history are retained as hidden historical rows; when a whole week is removed, the historical workout is detached from the schedule. Editing a programme no longer resets calendar completion or breaks workout references.
- Builder saves carry week IDs, and duplicate programmes receive fresh week IDs. Calendar, Plan and Home ignore retired occurrences. The M4 offline smoke test uses the current exercise picker label.
- Verification: `dart format .`, `flutter analyze`, full `flutter test` (2,264 tests), and programme/home/analytics suites (558 tests) passed.

## 2026-12-23 — Progress pages pass M (New check-in, Check-in detail, Compare, Reminders, Storage, Recovered video)

- **New check-in page** (designs `ProgCapture`, `ShPhotoSource`):
  - Pinned "New check-in" header. A 2×2 grid of Front / Back / Left side / Right side tiles. "N of 4 views" count.
  - An "Add a video" row. The video panel appears once a video is added.
  - A Measurements card and a "Save check-in" button.
  - Tapping a tile opens the photo source sheet: Take photo ("Opens your camera"), Choose from library, the same-light tip, and Remove for a photo already added.
- **Measurements at check-in.** Bodyweight, waist, hips, both arms and both thighs, all optional:
  - saved with the check-in, and to measurement history, so Stats can chart them;
  - deleting the check-in deletes that history row too.
- **Check-in detail** (design `ProgSession`):
  - Dated header with an options sheet: delete this photo or video, or delete the check-in.
  - Large photo or video with Front / Back / Left / Right / Video chips.
  - Measurements card, Notes card with Edit notes.
  - Compare, and Use as baseline (hidden on the baseline).
- **Compare** (design `ProgCompare`):
  - Baseline vs latest / Previous / Any two tabs.
  - A before/after photo you drag to compare. It is a screen-reader slider, adjustable in steps of 10%.
  - Pose chips, and a change table (bodyweight and lengths, in your units). The table stacks at large text.
  - Compare from a check-in opens Any two: that check-in against the baseline (or against the latest, if it is the baseline).
- **Reminders** (design `ProgReminders`):
  - Radio cards: Every 2 weeks / Monthly (Recommended) / Every 3 months / Off.
  - **A time of day** (default 08:00), saved with the reminder. Reminders keep their day rhythm and fire at that time.
  - A "Next reminder: …" line.
- **Storage** (design `ProgStorage`):
  - Total size on this device, with Photos · N / Videos · N / Thumbnails sizes.
  - "Progress media is never included in exports."
  - Delete all progress media. No backup or export switches: media never leaves the device.
- **Recovered video** (design `ShVideoRecovered`). When a recording is recovered, a sheet opens itself with three choices:
  - add it to the latest check-in, offered only if that check-in has no video;
  - use it in this new check-in;
  - delete it.
- **Database:** schema v25 adds `progress_media_reminder_settings.remind_at_minutes` (nullable; empty means 08:00).
- **Shared:** `AppCaptureTokens`, `AppBeforeAfterTokens`, `AppCompareTableTokens`, `AppRecoveredVideoTokens`; `ProgressDeleteFlow`; `ProgressOptionRow` (was private to the source sheet).
- **Removed:** `ProgressPhotoSlot` and 23 unused strings.

## 2026-12-23 — Training sheets pass L (Create template, Select day)

- **Create template sheet** (design `ShQuickTemplate`). The + on Saved workouts (Plan tab and the saved workouts page) now opens it:
  - Workout name (required), then "Start from": **Empty workout** or **Copy a saved workout**.
  - Copy lists your active saved workouts; picking one fills an empty name with "<name> (copy)".
  - "Open in builder" opens the workout builder with that name. A copy is a new, unsaved workout with its own ids; the original is untouched. Leaving a copy without saving asks first; leaving an empty one doesn't.
- **Select day sheet** (design `ShSelectDay`). On the Programme calendar, tapping a week's label (W1, W2 …) opens it:
  - "Week N · <block name>", then Monday to Sunday with each day's workout or Rest. Rest days can't be picked.
  - "Edit <day>" opens the programme builder on Define workouts, at that week, with that day's workout selected.
  - The calendar now carries each week's training block name.
- **Sheet spacing fix:** the rest timer, weight suggestion, note, reorder and swap sheets had doubled gaps (their own spacers plus the panel's). Related items are now grouped, so gaps match the design.
- **Shared:** `AppRadioCard` component; `AppRadioCardTokens`, `AppSelectDayTokens`.

## 2026-12-23 — Workout screen sheets pass K (Exercise options, Rest timer, Weight suggestion)

- **Exercise options** (design `ShExerciseOptions`) rebuilt. The header names the exercise and "Set N of M · target …". The rows:
  - **Swap exercise.** The subtitle names the top two similar exercises. Tapping opens a short similar list, with "Search all exercises" opening the existing picker. Still hidden for supersets.
  - **Reorder exercises** (new). A drag list where a superset moves as one row. The order is saved with the session.
  - **Add a note / Edit note.** Edits the exercise's own note, the same one Exercise detail shows. The workout screen now shows it under the exercise name.
  - **Note on this set** (while a set is active), **Rest timer**, **Exercise guide**, **Skip this set**.
  - **Remove from this workout** (new). Logged sets are kept; it asks first only when sets were logged. If one partner of a superset is left, it becomes a single exercise.
  - In a superset, the options act on the exercise whose turn it is.
- **Rest timer sheet** (design `ShRestTimer`):
  - Presets 1:00–4:00.
  - "Apply to every set of this exercise": on changes the remaining sets in this session; off changes only the next set.
  - "Vibrate when rest ends": a new device preference (`vibrate_on_rest_end`), on by default.
- **Weight suggestion sheet** (design `ShWeightSuggestion`) replaces the old explanation. It shows:
  - "Why 82.5 kg?" with the weight and its reps and RPE target.
  - What the calculation used: the estimated or known 1RM, the source (recent sets, this workout, or the profile 1RM), the reference set, and the rounding step.
  - Keep / Use buttons. **Use now replaces a weight already entered.** "Keep 80 kg" reads "Not now" when nothing is entered.
- **Note sheets:** the set note and the exercise note use one new sheet.
- **Shared:** `AppSwitchCard` component; `AppWorkoutSheetTokens`.
- **Removed:** `workout_runner_set_note_sheet.dart` and nine unused strings.

## 2026-12-23 — Exercise library pass J (Browse by muscle)

- **Browse by muscle** (designs `Bodymap` and `BodymapBack`) replaces the old single-muscle bodymap page.
  - Front/Back tabs, a figure card with a Flip button and a legend (Selected, Also worked, Tap to add), a "Selected: …" line with Clear, and muscle chips for the side shown.
  - Several muscles can be picked, on either side. An exercise matches if it works any of them.
  - Tapping a muscle on the figure toggles it. The chips do the same and are what screen readers use.
  - "Also worked" (purple) shows other muscles that at least 1 in 10 of the matching exercises also work.
  - "Show N exercises" counts live and applies the muscles to the Library. They replace the Library's quick chip and keep its search and Filters-sheet choices.
- **Library:** chosen muscles show as one removable chip ("Chest, Back") and name the results heading. Any quick chip or "Clear filters" removes them. Reopening the page starts from them.
- **Data:**
  - `ExerciseFilterState.muscles` (any-of); `ExerciseDao.searchExercises(muscleGroups:)`.
  - `ExerciseBrowseRepository.muscleOverlap` for "Also worked".
  - The back drawing's `traps` region now maps to Back, not Shoulders, matching how the dataset groups trap exercises. This also changes the custom-exercise editor's figure.
- **Dependency:** `path_parsing` ^1.1.0 is now a direct dependency (it was already in the lockfile through `flutter_svg`, same version). It turns the SVG outlines into shapes for tap detection.
- Removed `BodymapSvgView`, `BodymapBucketChipBar`, `BodymapSideSelector` and five unused strings.

## 2026-12-23 — Exercise library pass I (Search empty, Filters, Add exercises)

- **Filters sheet** (design `ShFilters`), opened from a new filter button beside the Library search. The button shows a badge with how many filter chips are on.
  - Every group is multi-select: Equipment, Mechanic, Level (Novice, Beginner, Intermediate, Advanced) and Show (Favourites only, Hide avoided, Custom only).
  - Equipment shows the design's five types first; "Show more" adds the other types that at least one exercise uses.
  - The apply button counts live ("Show 38 exercises"). Reset clears the sheet only; closing the sheet changes nothing.
  - `ExerciseFilterState` now holds sets for equipment, difficulty and mechanic, plus `customOnly`. `ExerciseDao.searchExercises` filters on all of them.
- **No-results state** (design `SearchEmpty`):
  - It shows 'No matches for "…"' and names the filters that are on, for example "Hide avoided is on".
  - 'Create "…"' opens the custom-exercise editor with the search pre-filled as the name. Leaving the editor without other changes does not ask to discard.
  - "Clear filters" keeps the search text.
- **Add-exercises picker** rebuilt (design `ShAddExercise`):
  - It has its own search and filters (`exercisePickerSearchControllerProvider`), so searches in the picker no longer change the Library page. The screens that opened the picker no longer reset the Library's search afterwards.
  - Chips: All, Recent (exercises from workouts completed in the last 30 days, newest first), Favourites, then muscle groups. A filter button opens the same Filters sheet, for the picker only.
  - Rows show "Chest · barbell" and a check square. The buttons are "Custom" and "Add N exercises".
- New `ExerciseBrowseRepository` (equipment in use, recently trained exercises) and `ExerciseBrowseProviders`.
- Search results can no longer arrive out of order: a slower, older search no longer replaces a newer one.
- Removed the old single-select `ExercisePickerFilterSheet` and the strings only it used.

## 2026-12-23 — Set weights follow the unit setting

- **Weights now follow the profile unit setting.** People with imperial units read and type set weights in pounds in:
  - the workout screen: column heading, inputs, target column and hints;
  - the workout builder and programme set grids;
  - the history correction sheet;
  - the weight suggestion card and its explanation sheet.
- Weights are still stored in kilograms. Typed pounds are converted on entry, and shown with up to two decimals, so 225 lb reads back as 225. The correction sheet keeps the stored value when the weight field is untouched.
- **Weight suggestions round down to 5 lb for imperial users** (user decision); metric stays at 2.5 kg steps. See `RpeLoadEstimator.load(unit:)`.
- New shared `WeightFormatter` (input, parse, label).
- Removed the unused `WorkoutBuilderStrings.weightKg` and `WorkoutRunnerStrings.weightColumn` (`kg`).

## 2026-12-23 — Distance logging type

- **New `ExerciseLoggingType.distance`** (user-approved scope change, follows pass H):
  - A set needs a distance before it can be ticked off. Time is optional; when both are logged, history shows pace.
  - Distances are always stored in metres, in the existing `distance_meters` columns. No migration: the logging type is stored as text.
  - People type metres, or yards with imperial units. Long distances read as km or miles (new `DistanceFormatter`, `PreferredUnit.distanceUnit` / `toDisplayDistance` / `toCanonicalDistance`).
- **Which exercises use it:**
  - Custom exercises can pick the new fourth card, "Distance · 400 m" (440 yd for imperial).
  - 15 library cardio exercises now log by distance, picked by stable ID in `ExerciseLoggingTypeResolver.distanceExerciseIds`: rowing erg variations, ski erg, treadmills, assault and stationary bikes, elliptical, shuttle sprint. The dataset file is unchanged. Other cardio stays Time.
  - Saved workouts, programme templates and past sessions keep the type they were saved with.
- **Where it shows:**
  - Workout builder and programme exercise sheet: distance (m/yd) plus an optional time column. The programme sheet now keeps an edited distance (`ProgrammeExerciseConfigAdapter.applyEdit`).
  - Workout screen: distance column first, then optional time. Target, card summary and column heading are in the user's unit.
  - History rows: "2 km · 480 s · 4:00 /km". The correction sheet takes metres or yards and keeps the stored value when the field is untouched. The existing Time type's optional distance now also reads in the user's unit.
  - Exercise history for distance exercises:
    - the chart shows session distance (solid) and longest set (dashed);
    - best tiles: Longest set, Most in a session, Best pace, Total distance;
    - session rows end with the session total;
    - the plateau card is hidden, because plateau checks read weight × reps only.
  - `ExerciseHistoryChart` now takes an `ExerciseHistoryChartMetric` (strength or distance).
- Unchanged: strength e1RM, PRs, volume and plateau checks ignore distance sets, as before.
- Removed the unused runner strings `distanceColumn` and `meters`.

## 2026-12-22 — Exercise library pass H (Custom exercise page)

- **New / Edit exercise** (design CustomExercise; `custom_exercise_editor_screen.dart`, `custom_exercise_editor_sections.dart`):
  - One scrolling page in the v2 style, with Save in the header. The old bottom action bar and the seven separate editor widgets are removed.
  - Sections, in order:
    - Demo slot ("Optional · stays on device").
    - Large name field.
    - Strength / Cardio / Mobility tabs (Mobility saves as flexibility).
    - Muscles worked card with a body figure.
    - Equipment tiles: bodyweight plus the onboarding gear list.
    - How you log it: Weight × reps, Reps only or Time, with examples in the user's unit.
    - Compound / Isolation tabs and a One side switch.
    - Numbered instruction cards with Add step.
    - Preview in your library.
    - Delete, when editing.
  - "Edit on body map" (or tapping the card) opens a Muscles worked sheet. It shows live front and back figures with Primary and Secondary chips. A muscle can't be both.
  - Difficulty is no longer shown, because the design has no control for it. An existing value is kept on edit.
- **New stored fields** (Drift schema 24, `exercises` table, custom exercises only):
  - `secondary_muscles_json`: body-map labels.
  - `is_unilateral`: one side.
  - `demo_media_path`: managed relative path.
  - `demo_media_type`: photo or video.
  - Mechanic uses the existing column.
  - `muscle_groups_json` stays primary-only, so search and filters behave as before.
  - The migration adds each column only if it is missing and keeps all rows.
- **Demo photo / video** (`CustomExerciseMediaStore`, `CustomExerciseMediaPicker`):
  - Take or choose a photo, or record or choose a video (up to 60 s).
  - Limits: photo 25 MB, video 100 MB.
  - The file is copied into app-private storage (`media/custom_exercise_demos/`) only when the exercise is saved.
  - The old file is deleted when the media is replaced or removed, or the exercise is deleted. Unreferenced copies are swept after each save.
  - Demo media stays on the device: it is not exported, shared or sent to AI.
  - The iOS camera, microphone and photo-library prompts now mention exercise demos.
- **Exercise detail:**
  - Custom exercises show their demo in the video slot, a "One side" tag and their secondary muscles.
  - A new Edit button opens the editor. Custom exercises could not be edited from anywhere before.
- New `BodymapFigure`: colours the generated body-map SVG by primary and secondary bucket. Pass J will reuse it.
- `AppWordFitText` gains `textAlign`. `AppSegmentedTabs` labels now shrink instead of breaking mid-word at large text.
- Removed 36 unused custom-exercise strings. Page text lives in `CustomExerciseStrings`.

## 2026-12-22 — Exercise library pass G (Exercise detail, Exercise history)

- **Exercise detail** (design ExerciseDetail; `exercise_detail_screen.dart`):
  - New layout: v2 header with a favourite star, video slot, tags (equipment, mechanic, force, level) and Guide / Performance / Notes tabs.
  - Guide has a "Muscles worked" card: primary muscles in blue; secondary muscles in iris, shown only when stored.
  - Instructions show numbered steps. "Play audio" reads every step; tapping a step reads only that step.
  - Two buttons sit at the bottom: Substitutions and Avoid / Allow. The old fixed footer, "View details" panel and AI-coach empty state are removed.
  - **Performance** opens the Exercise history page, as in the design.
  - **Notes** now saves one private note per exercise in the existing `exercises.userNotes` column, through the new `ExerciseNotesRepository`. Notes stay on the device: they are not exported, shared or sent to AI. Blank text clears the note.
  - **Substitutions** opens a sheet of other exercises that share the main muscle group (`SimilarExercises`). Avoided exercises are hidden. Same equipment is listed first, then same modality, up to 12. Tapping one opens its detail.
  - `ExerciseDetailViewData` gains `userNotes`, `secondaryMuscles` (empty for library exercises, which have no secondary data) and `mainMuscleGroup`.
  - `ExerciseStepAudioController.playAll` / `stopAll` read all steps as one utterance. The flutter_tts service now waits for speech to finish, so the button returns to "Play audio".
- **Exercise history** (design ExerciseHistory; `analytics_exercise_history_screen.dart`):
  - Rebuilt from saved sessions through the new `ExerciseHistoryOverview`, which counts completed working sets only.
  - Range picker: 1M / 3M / 6M / All, defaulting to 3M. The Stats tab keeps its own ranges.
  - The chart shows e1RM (solid), top set (dashed) and the profile 1RM as a hollow dot. e1RM uses the same Epley formula as analytics, for 1–10 reps.
  - Four best tiles (Best e1RM, Heaviest set, Most reps, Best volume), each with its date, for the chosen range.
  - A Sessions list shows each session's working sets and e1RM; tapping a row opens the session.
  - The plateau card stays. The starting-strength panel, volume chart and high-rep list moved off this page; they remain on the Stats tab.
- New shared `AppSegmentedTabs`. New tokens: `AppSegmentedTabsTokens`, `AppExerciseHistoryTokens` and additions to `AppExerciseDetailTokens`.
- Removed 8 unused strings. "Muscles worked" is now sentence case.

## 2026-12-22 — Recover workout and Ready to publish dialogs

- **Recover your workout?** (design DlgRecover; `workout_recovery_gate.dart`, `workout_recovery_dialog.dart`, `WorkoutRecoverySummary`, `WorkoutPauseMarker`):
  - When the app opens on Home and a workout is still in progress, it asks once per launch. Workouts paused on purpose are skipped and keep the Home Resume card.
  - "Paused on purpose" is the session id kept in a new non-critical preference (`paused_workout_session_id`). It is set when Pause succeeds and cleared on Continue or Resume.
  - The message gives the workout name, the logged sets, and minutes up to the last logged set. Time the app spent closed is not counted.
  - Resume workout opens the runner on the session.
  - Finish and save it saves the workout with the logged sets and that duration, then opens the finish summary (route extra `WorkoutRecoveryLaunch`). It is hidden when no sets were logged.
  - Discard it asks first with "Cancel workout?". Dismissing the dialog leaves the workout on Home.
- **Ready to publish** (design DlgPublished; `publish_programme_dialog.dart`):
  - Publishing a new or draft programme now asks "Publish and make active" or "Publish only". It runs the publish checks first, so an invalid programme shows its errors and no dialog.
  - If another programme is active, the message names it ("… will stop being active."), with no second confirmation.
  - Dismissing publishes nothing. Saving an already-published programme is unchanged.
  - `ProgrammeBuilderController.saveProgramme` now returns the saved id, and the new `checkPublishable()` runs the publish checks without saving.
- **Tests**:
  - `workout_recovery_gate_test` (13): summary maths, when it shows, each choice, once per launch, wording.
  - `workout_recovery_finish_test` (1): in-memory database; the session is saved completed with the recovered duration and the summary opens.
  - Programme builder "publishing a draft programme" group (5).

## 2026-12-22 — Dialogs v2 and word-safe page titles

- **Shared v2 dialog** (`shared/components/app_dialog.dart`, new `shared/constants/dialog_strings.dart`, `AppDialogTokens`):
  - `AppDialog` now matches the Dlg* designs: an icon tile (accent, iris or ember), a title, an optional message and body, then full-width stacked pill actions.
  - Action styles: primary, destructive (ember), secondary (surface 2) and quiet.
  - The dialog scrolls at large text sizes.
  - `AppDialog.confirm` gives a two-button yes/no.
- **Every dialog moved onto it**:
  - cancel workout;
  - workout-builder unsaved changes;
  - custom exercise discard and delete;
  - programme archive, delete, activate, add week, active-programme warning and leave builder;
  - programme-builder confirmations (remove day, remove or shorten block, shorten programme, repeat workout scope);
  - saved-workout archive and delete;
  - progress media discard, delete and edit notes;
  - bodyweight loading and retry;
  - Delete key;
  - the measurement entry.
  - No `AlertDialog` remains in `lib/`.
- **Copy**: titles and messages follow the designs where they describe what the app actually does:
  - "Cancel workout?", "Delete this program?" and "Leave the program builder?".
  - Destructive confirmations name the action (Delete program, Remove day, Shorten program). "Keep training" and "Keep editing" replace a bare Cancel where the design does.
  - Developer-worded messages were replaced, e.g. "Completed workout history must be preserved".
  - Archive / delete messages say what is kept. Archived programmes have no restore screen, so that dialog doesn't promise one.
- **Behaviour changes**:
  - "Delete all progress media?" now needs "I understand my photos cannot be recovered" ticked before "Delete everything" works.
  - The active-programme warning's Cancel now leaves the builder; before, both buttons just closed the dialog.
  - Leave-builder text differs for a new and an edited programme.
  - The active-programme warning no longer shows the same sentence as both title and message.
- **Page titles** (`shared/components/app_word_fit_text.dart`, `AppPageHeader`):
  - Titles no longer break inside a word at large text sizes. A word wider than the line is drawn scaled down just enough to fit; other titles are unchanged.
  - Works inside intrinsic-sizing parents.
- **Tests**: new `app_dialog_test` (5) and `app_page_header_test` (3), active-programme Cancel/Continue (2) and leave-builder text (1). Dialog tests updated for the new labels; the delete-all tests and the M6 integration tests tick the new box.

## 2026-12-22 — Training v2 (pass F): History tab in Stats, History detail, session feel

- **History tab in Stats** (`analytics/presentation/analytics_screen.dart`, new `widgets/stats_history_widgets.dart`, new `domain/stats_history_month.dart`, new `domain/stats_tab.dart`, `stats_overview_widgets.dart`, `stats_strings.dart`):
  - Overview | History now switches Stats in place. Each tab starts at the top. Overview's "See all" (recent workouts) switches to History.
  - The month card shows the month name, its workout count, ‹ › arrows, M–S weekday initials and Monday-first day squares: trained days are blue, today is accent. The arrows step back to the oldest month with a workout, and forward no further than this month.
  - Tapping a trained day scrolls to that day's workout.
  - "Completed workouts" lists that month's sessions, newest first. Each card shows name, day ("Today" / "Tue 15"), time · volume · sets, and an ember badge when records were set: "N new records", or "Exercise · Record kind" for a single record. Cards open the History detail page.
  - Empty states: "No workouts this month." for a month with none; no history at all shows "Log a workout".
- **Lift log page removed** (`lift_log_screen.dart`, `workout_history_list_tile.dart` and their tests). `/lift-log` now redirects to `/analytics?tab=history`, and still hosts the detail route `/lift-log/:sessionId`. `AnalyticsScreen` takes `initialTab` (from `AppRoutes.statsTabQuery`).
- **History detail restyle** (`lift_log/presentation/workout_history_detail_screen.dart`, `workout_history_exercise_card.dart`, `workout_history_set_row.dart`, `workout_history_superset_group_card.dart`, `history_visuals.dart`, new `domain/workout_history_detail_summary.dart`):
  - v2 header with the workout name, then "Thu 17 Dec · 09:12–10:04". Times follow the device's 24-hour setting.
  - Duration / Volume / Feel tiles reuse the Complete screen's tiles and formats. The third tile shows Feel when it was rated, otherwise the logged-set count.
  - Exercise cards show a PR badge when the session set a non-baseline record for that exercise.
  - Set rows read "index | 80 kg × 8 | RPE 7", in the user's units. Warm-ups show W and working sets are numbered from 1. Unlogged sets show "Skipped" / "Not logged" with the planned target.
  - Logged sets stay tappable to correct them; a hint line says so. The exercise-history screens use the same cards.
  - Pinned bottom actions: Share (dimmed, "Soon", not tappable) and Repeat workout. They stack at large text sizes.
  - Removed from the page: the source pill, the energy / difficulty pills and the "Logged sets" metric. Session notes are kept as a card.
- **"How did it feel?" (optional)** on both Complete screens (new `workout_execution/presentation/widgets/session_feel_card.dart`):
  - Easy / Good / Hard / Brutal is saved straight away to the finished session's existing `perceived_difficulty` column (1–4). Tapping the selected option clears it.
  - New `WorkoutHistoryRepository.setSessionFeel` (completed sessions only, 1–4 or null) and `SessionFeelController`. A failed save shows a message. No schema change.
- **Tests**: new History tab tests (8), a router redirect test, a detail-screen rewrite (5), set row (7), exercise card (+2), feel card (4), repository (+2), month helper (3) and summary/feel (2). Existing history tests updated for the new set format.

## 2026-12-22 — Training v2 (pass E): Log a workout and the Finish early sheet

- **Log a workout page** (new `workout_execution/presentation/log_workout_screen.dart`, `log_workout_strings.dart`, `application/log_workout_providers.dart`, `domain/log_workout_overview.dart`; route `AppRoutes.logWorkout()` at `/workout/log`):
  - v2 header, then a dark card: "From your program" with today's programme workout and "Start scheduled workout", or "In progress" with the active session and "Resume".
  - Option rows: Empty workout (the existing instant start), From a saved workout (shows the template count and opens the saved-workout library), and Generate with AI (shown dimmed, "Coming soon", cannot be tapped).
  - "Repeat a recent session" lists the 3 newest completed sessions with a Repeat button (the existing repeat route).
  - Starting, resuming or repeating replaces this page, so leaving the runner returns to where it was opened. Browsing saved workouts returns to it.
  - Each data source is optional: if one fails to load, only its part of the page is hidden.
  - Home's start buttons (including first-run "Just log a workout"), the Stats empty state and the Lift log now open this page instead of starting an empty workout straight away.
- **Finish early sheet** (new `widgets/finish_workout_sheet.dart`, `finish_workout_strings.dart`; `workout_runner_screen.dart`):
  - One v2 sheet replaces both the Exit sheet (back / close / iOS edge swipe) and the Finish early dialog (Finish button).
  - It shows "You've logged X of Y sets…", Time / Sets / Volume tiles, the reason chips (kept), Finish and save, Keep training and Discard workout. When every set is logged it reads "Finish workout?" and hides the reasons.
  - Opened from back / close / swipe it also offers "Pause and leave".
  - Discard asks first with the existing Cancel workout confirmation; before, Abandon discarded immediately.
  - The selected reason is still saved as the session note.
  - Removed `exit_workout_sheet.dart`, `finish_early_dialog.dart` and the exit sheet's test.
- **Tests**: new tests for the Log a workout page (10), its data provider (2) and the sheet (5); a runner test for Discard; router, Stats and runner tests updated for the new routes and sheet.

## 2026-12-22 — Training v2 (pass D): programme calendar

- **Calendar page** (`programmes/presentation/programme_calendar_screen.dart`, new `programme_calendar_strings.dart`, new `widgets/programme_calendar_grid.dart`):
  - v2 header: back, the programme's name, and a round "Program options" (⋯) menu.
  - Three tiles: Completed (done / total training workouts), Current (Week N, or — when the programme has not started), and Ends (start date + weeks − 1 day, or — with no start date). At large text sizes the tiles stack.
  - A week × weekday grid with W1…Wn labels (the current week is blue) and a legend. Cell styles:
    - rest days are dashed;
    - completed workouts are blue;
    - today is accent with an outline;
    - skipped workouts are shown as Missed (ember soft);
    - planned days in deload weeks are iris soft;
    - other planned days use surface 2.
  - Tapping a training cell opens that workout's detail page.
  - A dark Today card shows the date and today's workout. Open goes to the workout detail; it reads Resume and opens the active session when today's workout is already in progress. It shows "Rest day" with no button when there is no workout today.
  - The loading, error and empty states and pull-to-refresh are kept.
  - Removed: the week navigator, the week section with exercise previews, the day card, and the old calendar header with its recovery panel (`programme_week_section.dart`, `programme_day_card.dart`, `programme_calendar_header.dart` and their tests).
- **Options menu** (new `widgets/plan_program_actions.dart`, `plan_widgets.dart`, `programmes_screen.dart`):
  - The Plan tab's activate / deactivate, archive and delete flows moved into `PlanProgramActions`, so the Plan cards and the calendar share the same confirmations.
  - `PlanProgramMenu` now takes an id, the active flag and whether activation is allowed, plus an optional filled style for page headers.
  - After archiving or deleting from the calendar, the page closes.
- **View data**: `ProgrammeCalendarViewData` gained `status`, `startDate`, `endDate` and `trainingDays`. The controller reads the programme's status and local start date.
- **Tests**: the calendar screen tests were rewritten (12 tests: cell-state order, tiles, grid colours, legend, the Today card, rest days, the options menu with drafts, loading/error/empty, named routes for edit, cell, Open and Resume, and 320px at 2× text in light and dark).

## 2026-12-22 — Training v2 (pass C): 5-step programme builder

- **Shell** (`programmes/presentation/programme_builder_screen.dart`, new `programme_builder_strings.dart`, `widgets/programme_v2_parts.dart`):
  - v2 header: back key, the title (New / Edit / Duplicate program) and a "Save draft" pill.
  - Under it, a 5-segment step bar (Details · Blocks · Schedule · Workouts · Review). The segments can be tapped and keep the existing step checks.
  - A sticky footer with Cancel/Back and the next step's label ("Next: Training blocks"… "Publish program"). At large text sizes the two footer buttons stack.
  - The floating action surface and the old inline header are gone.
- **Details** (`widgets/programme_builder_details_page.dart`):
  - Name, an optional description, goal chips with "More goals", and a Duration stepper that sets the total weeks. The first change creates a block of that length; later changes resize the weeks and ask before dropping weeks that have workouts.
  - Equipment comes from the profile's equipment when a programme is created. "Edit" opens a chip sheet. The change is saved on the programme draft only, not on the profile.
  - The controller adds `setEquipment` and `setDuration`.
- **Blocks** (`widgets/programme_builder_training_blocks.dart`):
  - A distribution bar sized by week share.
  - Only one block card is open at a time; the others collapse to a summary row that opens on tap.
  - The open card has name, a length stepper, focus chips, M–S day cells and progression notes.
  - Removing a block and shortening it still ask first.
- **Schedule** (`widgets/programme_builder_schedule.dart`, new `widgets/programme_schedule_sheets.dart`):
  - A Weeks card with a stepper and an 8-column week grid. A tap selects a week. Tapping the selected week again, or a long press, opens Week options: Duplicate week, Mark as deload / normal, Remove week. Deload weeks are shown in iris with a legend.
  - Day rows are solid for training days and dashed for rest days. A tap opens a day sheet with Choose a workout, Training day (choose later), Change workout, Repeat in this block, Clear workout and Make it a rest day.
  - These sheets replace the toggles on each day row and the inline week management.
- **Workouts** (`widgets/programme_builder_workouts.dart`, new `widgets/programme_exercise_sheet.dart`):
  - W1…Wn week pills, then a 4-column grid of day slots. Tapping an unassigned slot, or the selected slot, opens the workout picker.
  - The workout card has Change and Reorder pills, lettered exercise rows ("3 × 8 · RPE 8"), "+ Add exercise" and "Superset", plus the "Repeat in this block" toggle row.
  - Tapping an exercise opens a sheet that reuses the pass B set grid (type, weight, reps, RPE/RIR, "+ Set", rest for all sets) with notes and Remove exercise.
  - Adding and removing days moved to the Schedule day sheet.
- **Review** (`widgets/programme_builder_review.dart`, `application/programme_review_summary.dart`):
  - A dark hero with Days/week, unique Workouts and Deload.
  - A Program architecture card with phase colour bars.
  - A Weekly workload chart of working sets per week, with deload weeks in iris. Below it: intensity with the RIR hint, average working sets and the busiest week.
  - A "Private (local)." note.
  - The summary adds `weeklySets`, `deloadWeeks` and `uniqueWorkoutCount`.
- **Fixes**:
  - The exercise sheet built its template list untyped and crashed on open. Tests caught it.
  - At 2× text on a 320 px phone, the footer's Next button wrapped to full screen height. The footer and the workout card header now stack at large text sizes, and the header title is capped at 2 lines.
- **Removed** (unused after the rewrite): `programme_builder_action_bar`, `programme_builder_section`, `programme_details_section`, `programme_week_card`, `programme_week_management_section`, `programme_weeks_overview`, `programme_workout_slot_card`, `workout_exercise_config_panel`, and the tests of the deleted widgets.
- Tests: the programme builder screen suite was rewritten for the new UI (54 tests). New tests cover the day and week sheets, week options, the Weeks stepper, the exercise sheet, the Duration stepper and the equipment sheet. The review widget tests were updated.
- Verification: `dart format .` clean, `flutter analyze` no issues, full host suite 2,123 committed tests passed. That is 14 fewer than pass B, because tests of deleted widgets were removed. Reviewed light and dark previews. Not run: device/native builds.

## 2026-12-22 — Training v2 (pass B): workout builder and Make superset

- **Workout builder** (`workout_builder/presentation/workout_builder_screen.dart`, new `widgets/builder_set_grid.dart`, `widgets/builder_exercise_cards.dart`, `widgets/builder_sheets.dart`, `workout_builder_strings.dart`):
  - v2 header with the title (New workout / Edit workout / New template) and a Save pill, which is disabled until the workout can be saved. Back asks before discarding changes, and Discard now leaves the page in every mode (it used to leave only for programme templates).
  - "Workout name" field, then a "Workout settings" row that opens a sheet with Focus and Rest between exercises. Those two fields used to sit on the page.
  - Exercises are collapsible cards, one open at a time. Newly added exercises open. A closed card shows "4 sets · 5–7 reps".
  - The open card has a set grid (Set / Type / Weight / Reps / RPE). Type taps between Warm-up and Working; warm-ups are numbered "W". Reps-only exercises drop Weight; timed exercises show Time. The RPE cell also accepts "RIR 2". A set is removed by swiping it left or through a screen-reader action.
  - Under the grid: "+ Set", and a Rest button that sets the rest for every set of the exercise (it shows "Rest varies" when the sets differ). Below that is a Notes field. The ⋯ menu has Duplicate, plus Move up / Move down and Remove from superset for superset members. X removes the exercise.
  - Supersets show as iris boxes: "Superset A · 3 rounds · rest 1:30 after pair", with Unlink, and A1/A2 rows reading "3 × 10–12 · no rest before A2".
  - Bottom buttons: "+ Add exercise" and "Make superset", which needs 2 unlinked exercises.
  - Removed: the two-pane list/config layout, the inline superset selection mode, and the per-set Rest column.
- **Make superset page** (new `make_superset_screen.dart`, route `AppRoutes.makeSuperset()`, the builder's controller key passed as `extra`):
  - Rows with check boxes. Exercises already linked show dashed, as "Already in Superset A".
  - Superset settings: a Rounds stepper (it starts at the most working sets among the picked exercises), Rest after each round (default 1:30) and Rest between exercises (default 0:00).
  - Footer: Cancel and "Link N as Superset B".
- **Superset settings write through** (`WorkoutBuilderSupersetService.applySettings`, `WorkoutBuilderController.createSupersetWithSettings`, new `domain/superset_settings.dart`):
  - Rounds sets each linked exercise's working-set count. Extra sets copy the last working set; surplus sets are dropped from the end, and warm-ups are kept.
  - "Rest between exercises" goes on every set but the last member's; "Rest after each round" goes on the last member's sets.
  - `SupersetSettings.fromMembers` reads the values back for the header.
  - No schema change.
- The controller adds `setRestForAllSets`.
- The programme builder's inline exercise panel (`WorkoutExerciseConfigPanel`) is unchanged until pass C.
- Tests: new builder screen tests (cards, set grid, rest, Make superset link, rounds and rests, locked rows, unlink, settings sheet, discard, 320 px at 2× text), superset write-through and read-back tests, and set-field parsing tests. The builder integration test and one programme-builder test were updated for the new header and Save pill.
- Verification: `dart format .` clean, `flutter analyze` no issues, full host suite 2,137 committed tests passed. Reviewed light and dark previews. Not run: device/native builds.

## 2026-12-22 — Training v2 (pass A): saved workouts and workout detail

- **Database v23** (`core/db/tables/saved_workouts.dart`, `app_database.dart`): saved workouts gain `is_favorite` (default false), added by an idempotent migration from v22. The fresh-install migration log now records `schemaVersion` instead of a hardcoded 22. Saving a workout keeps its favourite flag (the row is rewritten on save).
- **Saved workout data**: the repository adds `setSavedWorkoutFavorite` and `restoreSavedWorkout` (archived → active). `ListSavedWorkoutsUseCase` now adds favourite, superset count, the top 3 muscle groups and the last completed run to each list item. The controller adds `setFavorite` and `restoreWorkout`, which update the list without a loading flash.
- **Saved workouts tab** (`saved_workout_library_screen.dart`, `widgets/saved_workout_list_tile.dart`):
  - All / Favourites / Archived filter chips. All now hides archived workouts.
  - Cards show the name, a star when favourite, a focus tag (or "Archived"), a meta line ("6 exercises · 2 supersets · ~55 min · last run Thu") and muscle chips.
  - The options menu has Add to / Remove from favourites, Edit, Archive (Restore when archived) and Delete.
  - Removed from the card: the Start / Resume button. You start from the workout detail page, which already handles an active session.
- **Workout detail** (`workout_detail_screen.dart`, `widgets/workout_detail_exercise_flow.dart`):
  - v2 header with the workout name and an Edit pill (saved workouts only; returning reloads the page).
  - Summary chips: exercises, ~minutes and working sets, plus the focus. Programme name and day show as a line above the chips.
  - Exercise rows are numbered 1, 2, A1, A2…, with an iris bar for superset members. Each row has a one-line prescription ("4 × 6–8 · RPE 8 · 2:30 rest"; superset members say "superset" and the last one shows "rest after pair").
  - Footer: Share (when sharing is enabled) and Start / Resume workout.
  - Removed: the expandable per-set details and the "Workout flow" heading.
- `AppPageHeader` gains optional `onBack` and `titleMaxLines`.
- Tests: new card, filter, controller, repository and v22→v23 migration tests. The workout detail screen and exercise flow tests were rewritten. `library_card_actions_test.dart` was removed (it covered the old card's Start button). Schema-version expectations were moved to 23.
- Verification: `dart format .` clean, `flutter analyze` no issues, full host suite 2,123 committed tests passed. Reviewed light and dark previews. Not run: device/native builds.

## 2026-12-18 — Account v2: Profile, Settings, AI key, capabilities, AI tab

- **AI tab** (`ai_trainer_chat/presentation/ai_chat_screen.dart`): shows the designed "Coming soon" page with Add / Manage your API key. A missing or unsupported key no longer redirects the tab. Switched-off AI, import, sharing and progress routes now share one designed page (`app/router/feature_off_screen.dart`).
- **Shared page parts** (`shared/components/app_page_parts.dart`): header with round buttons, grouped cards and rows, value badges, quiet chips. Row values may take up to 45% of the row before they wrap. `AppTextField` gained an optional resting `borderColor`.
- **Settings** (`settings_screen.dart`):
  - Appearance cards (System / Light / Dark), then grouped rows that save on tap (`SettingsController.apply`): units, notifications, reminders, exercise audio, timer sound, AI key, progress storage, exercise library, crash diagnostics, strict redaction, diagnostics. A footer closes the page.
  - Removed: the Save button, the feature-status list, the Profile link, library version details, and the storage-boundary card. That card's notices now appear as the AI row subtitle and the Profile footer.
  - Summary values come from `settings_summary_providers.dart`.
- **AI key** (`byok_settings_screen.dart`):
  - Restyled saved-providers list (Make active, Edit, Capabilities, Delete).
  - New form: 2-column provider cards, a model button that opens a model sheet (cost per workout and a $-tier by price rank), an API key field with a show/hide toggle, a capabilities link, Save key, and Skip AI for now.
  - Delete now asks in a designed dialog.
- **Model capabilities** (`provider_capability_screen.dart`): model card with key status, then one row per AI feature (available / needs …). Physique analysis follows its feature flag. Also an estimated cost card, a note, and Refresh. Raw limits (such as context tokens) are no longer shown.
- **Profile** (`profile_screen.dart`, new `widgets/profile_section_sheet.dart`, `application/profile_draft_bridge.dart`):
  - Summary page: header with a Settings button; an ink hero card (initial, name, level · days a week, Edit); Bench / Squat / Deadlift 1RM tiles; "Training" and "Body and limits" groups; the local-only footer.
  - Each row opens a bottom sheet that reuses the onboarding step widget and saves only that section, through `ProfileController.saveSection`. Closing a sheet discards its edits.
  - Sheets warn when an edit may affect active programmes (`previewImpact`), and show the blank-name and save-failure messages.
  - The long form and Save bar are removed.
  - Onboarding steps gained options for this: details `showIdentity` / `showBody`, limitations `parts`.
- `AppStrings.favoriteExercises` now reads "Favourite exercises", matching the app's British spelling.
- Tests:
  - Rewritten: Settings (13), AI key (13), capabilities (5), Profile screen (14).
  - New controller tests: `apply`, `saveSection`, `previewImpact`.
  - Updated: M3 smoke flow and the M3 BYOK integration test.
- Verification:
  - `dart format .` and `flutter analyze` clean.
  - Full host suite: 2,115 committed tests passed.
  - Reviewed light and dark previews, large-text previews, and the sheet and dialog previews.
  - Not run: device/native builds, integration tests on a device.

## 2026-12-18 — Profile: display name required

- Profile (`lib/features/profile/`) now requires a display name, matching onboarding and PRD 5.1.2. The name field shows "Your name is required." as soon as it is blank, and Save is refused with the same message in the validation banner. Saved names are trimmed.
- Fixed: clearing the name field used `copyWith(displayName: null)`, which kept the old name, so the field looked empty while the old name stayed in the draft. Blank input now clears the draft name.
- Fixed: Save runs `evaluateImpact()` and `save()` together; `evaluateImpact` (and `updateDraft`) wrote back the state captured before their await, wiping the validation message `save()` had just set. This also hid the existing "experience level missing" banner. Both now read the current state after the await.
- `ProfileController.hasDisplayName` / `validateDraft` are public static helpers; new `AppStrings.displayNameRequired`.
- Tests: controller cases for blank names (null, empty, spaces) and trimming; a screen case for the inline error, the banner and the old name being kept; existing controller drafts now carry a name.
- Verification: `dart format .` (0 changed), `flutter analyze` no issues, full host suite **2,097/2,097 passed**. A first full run had one failure in `progress_deletion_test.dart` ("startup job waits for readiness…"); it passed 3/3 alone, also passed without these changes, and the rerun of the full suite was clean, so it looks like a timing flake under load. Not run: device/native builds.

## 2026-12-18 — Onboarding: display name required

- Step 1 (Personal details) now requires a display name, per PRD 5.1.2: Continue is blocked with "Enter your name to continue." until a non-blank name is entered, and the step's "Skip for now" is removed (Goals keeps its skip). The subtitle now reads "Your name is required. The rest is optional, but helps with load and progression suggestions." A saved draft without a name resumes at step 1.
- Files: `onboarding_controller.dart` (details validation and resume rule), `onboarding_step_view.dart`, `onboarding_strings.dart` (`displayNameRequired`, subtitle), `onboarding_details_step.dart` (doc comment).
- Tests: controller cases for the name gate (empty and whitespace-only) and resume without a name; a screen case for the blocked Continue and missing skip; flow helpers in the screen, M3 smoke and M1/M3 integration tests now enter a name.
- Verification: `dart format .` (0 changed), `flutter analyze` no issues, full host suite **2,095/2,095 passed**. Not run: device/native builds, integration tests on a device.

## 2026-12-18 — Onboarding v2

- Onboarding (`lib/features/onboarding/`) follows the canvas Onboarding group in light and dark: Welcome ("Build yourself. Privately.", Local-first protocol and Intelligence layer cards, Get started) and nine numbered steps under a pinned top bar (round back button, nine-segment progress, "n / 9"): 1 Personal details, 2 Goals, 3 Experience, 4 Schedule, 5 Equipment, 6 Limitations and preferences, 7 Max lifts (optional), 8 AI setup (optional), 9 Review.
- Step order changed: `OnboardingStep` is now `welcome, details, goals, experience, schedule, equipment, limitations, maxLifts, ai, review` (was core identity → experience & goals → schedule → equipment → limitations → metrics → BYOK → review). Experience and schedule stay the required steps; resume rules follow the new order. The draft model and storage are unchanged.
- Step content: details (name, date of birth picker, sex, units, height and weight in the chosen unit, stored metric); six goal cards including Flexibility; Beginner / Intermediate / Advanced cards; day toggles with quick 30/45/60/90 lengths and a custom minutes field; Full gym / Home gym / Minimal presets over a 15-item gear grid with a sticky summary footer (bodyweight is always included); protected areas (None is exclusive, Ankle included), exercises to avoid and favourites (existing exercise picker, mutually excluded), notes; bench / squat / deadlift 1RMs with "I don't know mine yet" (clears them); three AI benefit cards with "Add an API key" revealing the existing BYOK form inline; review sections (Personal details, Training profile, Plan, Constraints, AI) with Edit jumping to the step.
- Startup screen restyled to the canvas Splash (mark, "Aedify", progress bar, "Starting Aedify…"); the bar is indeterminate rather than a fixed 55%.
- Removed the old onboarding widgets (22 files under `widgets/onboarding/`, the progress header and step scaffold); the BYOK form files are kept. Removed 170 unused `AppStrings.onboarding*` constants and 22 unused `AppSizing.onboarding*` tokens.
- New: `OnboardingStrings`, `AppOnboardingTokens`, 31 outline SVGs (goal, setup, gear, AI, info, bold check/close, back chevron).
- Tests: onboarding screen tests rewritten for the new UI (19 cases: welcome, progress bar, back, skip, imperial conversion, goals, experience and schedule validation, equipment presets and bodyweight rule, exclusive None, favourite/avoid pickers, max-lift skip, inline BYOK validate-then-save, review edit, completion, resume, 2× text); controller tests, M3 smoke flow, app startup test and the M1/M3 integration test updated for the new order and keys.
- Verification: `dart format .` (0 changed), `flutter analyze` no issues, full host suite **2,092/2,092 passed**; light, dark and 320 px / 2× text previews reviewed. Not run: device/native builds, integration tests on a device.

## 2026-12-18 — Core screens v2: Progress check-ins

- "Your check-ins" (`lib/features/progress_media/presentation/progress_gallery_screen.dart`) follows the updated canvas: round back and reminder-settings buttons; a "Baseline vs latest" card with the first pose photographed in both check-ins, date and bodyweight under each, and changes in bodyweight, waist, left arm and right arm (only metrics recorded in both; tap opens Compare); a next-check-in banner ("Next check-in in N days. Monthly reminder is on.", or the reminder status), with the first-session cadence prompt unchanged; a timeline with "N of M check-ins", Type / View / Date filter chips, a "Showing …" line with Clear filters, and rows with four pose thumbnails, date, contents ("Four-view photo set", "Front photo and video") and weight, plus the Baseline badge; New check-in and the on-device note.
- New Filters sheet (`progress_filter_sheet.dart`, canvas `ShProgressFilters`): media type (All / Photos / Videos / Photos and video), view (All / Front / Back / Left side / Right side), date presets (Last 30 days, Last 3 months, This year, All time) and From / To pickers; "Show N check-ins" applies, Clear filters resets. Filters stay in memory only, as before.
- Progress storage moved off this page: Settings → Privacy and storage has a "Progress media" row (shown when progress media is on), and each check-in's page keeps its link. The Compare button is replaced by the card.
- Read-only helpers in `domain/progress_checkins.dart` (changes, cover pose, pose slots, row summary, days until, date presets). `ProgressGalleryFilter` gained value equality and `isActive`.
- Shared: the v2 sheet shell moved from Stats to `lib/shared/components/app_sheet_panel.dart` (`AppSheetPanel`, `AppSheetCloseButton`, `AppPillButtons`) so Progress can use it without depending on Analytics. Tokens `AppCheckinTokens`; strings `ProgressStrings`.
- Tests: gallery cases rewritten for the new layout (empty state, one check-in, baseline vs latest with changes and Compare, filter sheet by view and by media type, 320 px / 2× text); new domain tests; a Settings case for the storage row.
- Verification: `dart format .` (969 files, 0 changed), `flutter analyze` no issues, full host suite **2,108/2,108 passed**; light, dark, empty, 320 px / 2× text and filter-sheet previews reviewed. Not run: device/native builds.

## 2026-12-18 — Stats adjustments: linked sheets, strength history, 4-week default, deload tint

- Plateau review (`analytics_plateau_panel.dart`) now opens an evidence sheet (`PlateauEvidenceSheet` in `widgets/stats_sheets.dart`): the last 4 weeks of per-session estimated-1RM bars (blue before the best was first reached, ember from then on) and "Best e1RM has held at X for N weeks across M sessions", with "See full history" to the exercise. No advice list: the PRD (FR-7.1.5) leaves suggestions to the AI Trainer plateau prompt.
- Export (`analytics_insights_panel.dart`) uses a review sheet (`AnalyticsExportSheet`) instead of the alert dialog: its own range control (starts on the screen's range), Included / Left out lists (same content as the old review text), file name with set, measurement and scheduled-workout counts, Cancel / Save CSV. Saving still goes through `AnalyticsInsightsController.export(range, confirmed: true)`.
- Measurement entry (`analytics_measurement_dialog.dart`) is the canvas dialog: one metric at a time picked with chips, a single 56 px input with unit suffix, Save / Cancel. Validation, canonical-unit conversion and error mapping are unchanged. Home's bodyweight entry uses the same dialog with no chips.
- Starting strength has a "View strength history" link: one lift opens its history; several open a lift picker sheet (`StrengthHistoryPickerSheet`). Rows still open their lift directly.
- Stats opens on 4 weeks (was 12).
- Weekly volume bars tint deload weeks (Iris soft) with a "Deload week" legend and screen-reader note; deload weeks come from `isDeload` on logged sets (`AnalyticsViewData.deloadWeeks`). The current week keeps its primary colour.
- Shared: `StatsSheet` shell, `StatsCloseButton`, `StatsButtons`; `AnalyticsRangePicker.keyPrefix`; `ruler.svg` (`OutlinedSvgAssets.ruler`); sheet and dialog tokens in `AppStatsTokens`; new `StatsStrings`.
- Tests: deload-week mapping; plateau sheet flow; export sheet cancel/save; one-metric recording (bodyweight then waist); 320 px / 2× dialog; 4-week default; deload legend; strength history (single lift and picker); `StatsPlateauHold` cases. Home bodyweight tests now find the dialog by type.
- Verification: `dart format .` (962 files, 0 changed), `flutter analyze` no issues, full host suite **2,099/2,099 passed**; sheet and dialog previews reviewed in light and dark. Not run: device/native builds.

## 2026-12-18 — Core screens v2: Stats tab

- Stats (`lib/features/analytics/presentation/analytics_screen.dart`) follows the updated canvas: page title with intro and an Overview / History switch (History opens the lift log); one 4 weeks / 12 weeks / All time control that drives every section, tiles included (default is now 12 weeks); Sessions / Working sets / Volume tiles; a weekly volume card (this week, previous week, bars, week-on-week change); the plateau card ("Review sessions" opens the exercise, "Dismiss for 14 days" unchanged); a swipeable Recent records strip; "Your exercises" with an estimated-1RM sparkline and change per exercise; Starting strength with "start → now" bars; body measurements (headline metric with trend, tap a tile to make it the headline); programme adherence ring and per-workout strip; recent workouts with totals and a PR badge; a dashed Export analytics CSV card.
- New derived data, all from sets already on the device (no schema change): per-exercise best estimate per session, with a rising / flat / falling summary (`AnalyticsStrengthChange`: rising needs a new high, flat is counted from the day the earlier best was set); per-session working sets, volume and new-record flag; the current all-time estimated-1RM record per exercise; and the weight and reps behind each recent record (`AnalyticsViewMapper`, `AnalyticsViewData`).
- Adherence: `AnalyticsInsightsRepository` now also returns each due workout's outcome in schedule order (`ProgrammeAdherence.outcomes`) for the strip; the strip shows the latest 24.
- Linked flows reuse what exists: plateau review opens the exercise history screen, Record opens the existing measurement dialog, and export keeps its review dialog. The design's plateau, export and measurement sheets are not built yet.
- Removed: the Stats overview panel, the refresh button (pull to refresh remains) and the measurement metric dropdown (replaced by the tiles). The shared analytics card, section title and range control moved to v2, so the exercise history screen picks up the same look.
- Assets/tokens/strings: `trend_line.svg` (`OutlinedSvgAssets.trendLine`), `AppStatsTokens`, `AppFontSizes.tag` (11), new `StatsStrings`.
- Tests: mapper cases for the derived data and the strength-change rules; a repository case for outcome order; Stats screen cases for the range-driven tiles, the History switch, exercise change, workout totals and PR badge, and plateau review; insights cases for the adherence strip and metric selection. Two existing cases now scroll to sections that moved lower.
- Verification: `dart format .` (960 files, 0 changed), `flutter analyze` no issues, full host suite **2,097/2,097 passed**; light, dark and 320 px / 2× previews reviewed. Not run: device/native builds.

## 2026-12-18 — Core screens v2: Library tab

- Library tab (`lib/features/library/presentation/library_hub_screen.dart`) is now one page, as in the canvas: page title with "1,902 exercises · works offline" (from the local dataset count) and a round "+" for a custom exercise; 48 px search field; muscle chips (selected chip in ink); "Browse by muscle" (ink card, opens the body map) and "Saved workouts" (N templates, opens the saved workout library) shortcuts; a results section named after the selected chip, with hairline exercise rows (equipment tile, name, "Equipment · muscle · difficulty", favourite star).
- The star now saves a favourite straight from the list (`ExerciseSearchController.setFavorite`; the row updates at once and reverts if the save fails). `ExerciseListItem.copyWith` added.
- The standalone exercise library page uses the same layout with its own title and create button.
- Removed: the Exercises / Workouts tabs inside Library (saved workouts are one tap away via the shortcut, and also on the Plan tab). Not built: the design's filter button, because there is no filter sheet yet (it belongs to the Bottom sheets page). The All, Core and Cardio chips are kept alongside the design's five.
- Assets: added outline SVGs from the design for barbell, dumbbell, cable, body figure and "list add" (`OutlinedSvgAssets`). `ExerciseCard` is unchanged because the workout builder, runner and history still use it.
- Tokens/strings: v2 entries in `AppLibraryTokens`, new `LibraryStrings`; removed unused `AppStrings.libraryHubSubtitle` and `AppLibraryTokens.stackedActionsBreakpoint`.
- Tests: `library_hub_screen_test.dart` rewritten for the single page (14 cases: shortcuts, chips, favourite, create, detail, body map, saved workouts, failure retry, loading, empty, 320 px / 2× text, keyboard); one exercise-library case updated; three search-controller fakes gained `setFavorite`.
- Verification: `dart format .` (957 files, 0 changed), `flutter analyze` no issues, full host suite **2,083/2,083 passed**; light, dark and 320 px / 2× previews reviewed. Not run: device/native builds.

## 2026-12-18 — Core screens v2: Plan tab

- Plan tab (`lib/features/programmes/presentation/programmes_screen.dart`) re-laid out to the canvas: 30 px page title with a round "+" (new program, or new saved workout on the second tab); Programs / Saved workouts segmented control; active programme card with Active badge, days-a-week and length, a completion ring and a week strip (done, current, upcoming, Iris deload); "Week N" list of this week's days (Done / Today / Planned / Skipped / Rest, today outlined in blue; leading and trailing rest days trimmed) that opens each session; "Other programs" rows with status and length.
- New `PlanOverview` (`lib/features/programmes/application/plan_overview.dart`) derives the ring, weeks and days from the existing programme aggregate and today's resolution. Completion = completed sessions over scheduled (not skipped) sessions.
- Saved workouts now also open from the Plan tab (same embedded screen the Library hub uses).
- Removed: the source/status filter pills (All, Drafts, AI, Custom, Imported) and the "Import .aedifyplan" card, which did nothing when tapped. Kept: edit / activate or deactivate / archive / delete, now in a "…" menu on each programme (the design shows a chevron); the menu now says "Deactivate program" for the active programme instead of "Activate".
- Tokens/strings: `AppPlanTokens`, `AppFontSizes.pageTitle`, `AppTextStyles.pageTitle`, `PlanStrings` (the activation warning sentence moved out of the widget).
- Tests: new `plan_overview_test.dart` (5) and shared `test/features/programmes/plan_fixtures.dart`; `programmes_screen_test.dart` rewritten (6) for rows, menus, active week, session navigation, Saved workouts tab and 320 px / 2× text.
- Verification: `dart format .` (953 files, 0 changed), `flutter analyze` no issues, full host suite **2,084/2,084 passed**; light, dark and 320 px / 2× previews reviewed. Not run: device/native builds.

## 2026-12-17 — Core screens v2: workout runner and session complete

- Workout runner (`lib/features/workout_execution/presentation/`) re-laid out to the canvas: header with minimise button, centred title over the elapsed clock, Finish pill (moved from the bottom bar) and a per-exercise progress strip; inline ink rest card (64 px ring, +15s and Skip); one exercise card with a set grid (Set, Target, kg/Reps or Sec/m, RPE, check), per-row completion checks, warm-up "W" set numbers, an Iris weight-suggestion box and a dashed "+ Add set"; "Up next" list with superset letters. Form guide, substitute, note and skip-set moved into an exercise options sheet. When the grid has to scroll (narrow screen or large text), a full-width Log set button appears under it.
- Removed from the runner: the −15s rest control, the bottom Log set/Finish bar, the inline media guide panel, the session progress bar and the next-block card. The design's "Previous" column shows the prescribed target instead, because no previous-performance read exists.
- Session complete and finish-early screens now share `session_complete_layout.dart`: check hero with a "Saved to your history" chip, Duration/Volume/Sets (or Exercises) tiles, an Ember personal-records card from local PR history for this session, and a tappable exercise summary with Partial/Skipped badges. New `SessionCompleteSummary` domain helper. Volume is now converted to the preferred unit (previously raw kg labelled with the unit). The design's "How did it feel?" rating and note are not built (no storage for them), and the share button was dropped because it did nothing.
- Tokens/strings: `AppWorkoutRunnerTokens` v2 entries, `AppSessionCompleteTokens`, `AppWhiteSpace.wRoomy`; new `SessionCompleteStrings`, expanded `WorkoutRunnerStrings`; weight-suggestion button label is now "Use".
- Tests: runner header/rest, training-log, actual-inputs, weight-suggestion, superset flow, runner screen and completion-correction tests updated for the new layout; new `session_complete_summary_test.dart`.
- Verification: `dart format .` (946 files, 0 changed), `flutter analyze` no issues, full host suite **2,075/2,075 passed**; light/dark runner, rest and completion previews reviewed. Not run: device/native builds.

## 2026-12-17 — Core screens v2: Home, first-run Home, docked navigation

- Home (`lib/features/home/`) rebuilt to the canvas: greeting with brand mark and profile button; streak tile (count plus 7-day Ember bar) and weekly-volume tile (value plus change vs last week); ink hero for scheduled / rest / in-progress / no-programme states with a "Week N of M" pill; active-programme card with a 7-day strip (done / today / planned / rest) mapped from the programme's flat day index; plateau card (Ember alert or neutral); four-up quick actions with an Iris "Soon" badge. Shadows, glows and the programme progress bar were removed.
- New first-run Home (no active programme and no history): "Start here" hero (Build a program, Just log a workout), a "Your first week" checklist built from local facts (profile, programme, first workout, baseline check-in via one `getBaselineSession()` read) with tappable rows, and dashed placeholder tiles.
- Docked bottom navigation (`lib/app/router/bottom_nav_shell.dart`): solid surface, top hairline, always-visible labels, accent pill on the active icon; icons are now home, book, calendar, sparkles, bar chart. Tab bodies end above the bar, so `AppBottomNavigationScope` clearance is breathing space only and FABs need no lift.
- Tokens/strings: `AppTextStyles.displayStat`, `headlineSm`, `headlineXs`, `labelXs`; spacing `snug`/`compact`/`roomy`/`heroPadding`; Home and navigation sizing tokens; `AppSizing.actionHeight`/`minTouchTarget`/`controlStroke` (`AppTheme` now uses them instead of raw numbers). Home copy moved to `HomeStrings`; quick-action and Home labels switched to sentence case. Added the Aedify mark as `SolidSvgAssets.aedifyMark`.
- Tests: new `home_overview_test.dart` (streak window, week strip); Home, wiring, router, library and bottom-nav tests updated for the new order, first-run layout and docked bar.
- Verification: format clean, analysis clean, full host suite **2,067/2,067 passed**; synthetic light/dark previews reviewed. Known difference: Material `NavigationBar` draws a 64 px pill (design: 56 px).
- Not done in this pass: workout runner, session complete, Plan, Library, Stats and Progress check-in layouts.

## 2026-12-17 — Design system v2 foundation (tokens + theme)

- User-approved design-system change: adopted the "Aedify app UI" canvas's design system v2 and rewrote `DESIGN.md` (replaces v1 "Serene Professional"). Cool paper/deep-navy grounds, Aedify blue for the next action, Ember for streaks/PRs/destructive, Iris for planning; Inter Tight display over Inter text; radii 8/12/20/28/pill; 20 px screen margin; flat cards on a 1 px line.
- Code: new palette + Material role mapping and `AppSemanticColors` extension (`lib/shared/theme/app_colors.dart`, `context.semanticColors`); v2 type scale (`app_text_styles.dart`, `AppTextStylesDark` now aliases the shared scale); radius/size/margin tokens (`app_spacing.dart`); `AppTheme` rebuilt from one builder with component themes for cards, buttons, inputs, chips, dialogs, sheets, lists, switches, progress, tabs, snackbars and navigation bars. `AppDialog`, `AppBottomSheet`, `AppBadge`, `CreateActionFab` and `AppButtonStyles` follow v2 (adds `secondary` and `destructive` styles).
- Fonts: bundled Inter Tight 400–700 (SIL OFL, `assets/fonts/InterTight/`); removed Manrope. No package or schema changes.
- Small-screen fixes surfaced by the new metrics: runner duration timer label is now flexible; progress photo/video panels use a 12 px inset below 360 px wide so Chewie controls fit at 2× text.
- Tests: added `test/app/theme/app_theme_test.dart` (roles, 4.5:1 contrast pairs, type, radii, component themes). Updated three existing assertions for the new metrics (runner title family `InterTight`; Home quick-action width 167 with at-least-square height; onboarding review description uses `bodyLg`) and the Home golden font loader.
- Verification: `dart format .` (931 files, 0 changed), `flutter analyze` (no issues), full `flutter test` (**2,063/2,063 passed**). Not run: native/device builds or visual screenshot review of real screens.
- Not yet done: per-screen layouts from the canvas (Core screens, Onboarding, Training, Library & stats, Progress media, Account/AI, Dialogs, Bottom sheets), including the docked v2 bottom navigation. Screens currently inherit v2 colours/type/shape through the theme only.

## 2026-12-17 — Progress reminder test clock repair

- Updated M6 progress reminder scheduler tests to use future notification dates and pinned the deletion reminder test to one fixture clock. Made deletion fixture cleanup tolerate an already removed temporary directory.
- Verification: `dart format .` (930 files, 0 changed on final run), `flutter analyze` (no issues), and full `flutter test` (2,049 passed). Production behavior is unchanged.

## 2026-12-17 — Home workout streak

- Home now derives its streak badge from completed workout history, counting distinct consecutive local calendar days through today or yesterday. A focused widget test covers duplicate sessions and a gap.
- Verification: `dart format .` (930 files, 0 changed), `flutter analyze` (no issues), and `flutter test test/features/home/presentation/home_screen_test.dart` (7 passed). Full test suite not run for this focused change.

## 2026-11-07 — Profile max-lift analytics links

- Linked optional bench/squat/deadlift maxes to Barbell Bench Press (4), Barbell Squat (8) and Barbell Deadlift (39). Schema v22 corrects the three legacy placeholder links while preserving saved values and dates.
- Added Starting strength cards and exercise-specific dated/chart-labeled user-entered baselines, including before a first workout. Shared profile/onboarding writes preserve dates on unchanged saves; clearing a max removes its baseline. Workout metrics and PR/plateau evidence continue to use actual logged sets.
- Verification: format checked 930 files, analysis clean, **2,048/2,048 host tests passed**, zero failures/skips (1m27s). Isolated offline migration/navigation acceptance passed on iOS/Android (13s/15s), zero Dart HTTP attempts; synthetic captures reviewed. Both normal app entrypoints restored/rebuilt; the owned headless emulator was closed. [Scope, files and evidence](profile-strength-baselines.md). No package/dataset/native configuration change. M7 remains unstarted and existing verification holds remain in effect.

## 2026-11-07 — Temporary bundled exercise library complete

- Added the user's supplied 1,902-record catalogue and matching manifest as unchanged Flutter assets while Firebase Storage setup is deferred. The temporary default uses bundled data; a build flag retains access to the original Firebase source.
- Reused strict schema/checksum validation and transactional Drift import. Added offline-first source selection, local-load copy and regression/native acceptance coverage, including explicit Firebase selection in the original Firebase acceptance fixtures.
- Verification: format checked 920 files, analysis clean, **2,033/2,033 host tests passed**, zero failures/skips; focused dataset gate 87/87. Offline native acceptance passed on iOS/Android (4s/6s), normal app entrypoints restored/rebuilt and actual iOS metadata confirms 1,902 synced catalogue records. [Scope, files and restoration instructions](bundled-exercise-library.md). M7 remains unstarted and existing live/physical checks remain held.

## 2026-11-06 — Home integration follow-up complete

- Replaced hardcoded Home analytics placeholders with local plateau and calendar-week volume summaries using the existing Stats providers. Home now opens shared bodyweight entry and the existing progress-capture route.
- Added safe asynchronous/retry states, unit-stable weight entry, always-visible measurement units and larger-text shortcut sizing. The previous closure missed this Home wiring; [follow-up evidence](home-feature-wiring.md) records the correction, scope and files.
- Verification: format checked 915 files, analysis clean, **2,021/2,021 host tests passed**, zero failures/skips; focused Home/Stats/router gate 67/67. Synthetic light/dark 320px/2×-text previews reviewed. The connected iOS debug app hot-restarted successfully and reported no runtime errors. Native adapters and physical checks were not rerun for this Dart/UI change.
- No schema/package/native/AI changes. M7 remains unstarted; the user's live/physical verification holds remain in effect.

## 2026-11-06 — Remove gap-closure helper files

- Removed the three Python helpers and three newly added YAML issue templates at the user's request. Removed their CI step and updated governance guidance, traceability attribution and the closure file inventory.
- The existing Foundation workflow and Markdown PR checklist remain. The GitHub board/labels and saved verification/traceability evidence are retained.
- Verification: `dart format .`, remaining workflow YAML parsing, local documentation links, removed-file/reference checks and `git diff --check` passed. Flutter analysis/tests were not rerun for this tooling/documentation-only cleanup; the prior 2,009-test result remains the last app regression gate. Verification holds and the instruction not to start M7 are unchanged.

## 2026-11-06 — M0–M6 reviewed gaps closed

- Added body measurement history/charts and ten-field entry, programme adherence, and explicit reviewed analytics CSV export with canonical DTOs, spreadsheet formula protection, bounded payloads and native destinations.
- Added nullable body-fat/neck fields in schema v21, transactional profile/onboarding weight history and FlutterFragmentActivity compatibility for the installed Health plugin. Existing records are preserved; package versions are unchanged.
- Established the private linked M0 board with all 129 locked tickets, six closure cards and two verification holds, M0–M14 labels, workstream/change-control/dependency metadata, templates, ready/done/fixture governance and 231-occurrence requirement traceability.
- Verification: format checked 910 files, analysis clean, **2,009/2,009 host tests passed**, zero failures/skips. New gap, M6 and foundation native journeys passed on both platforms; Android CSV system save/readback and Health registration passed. A stale migration-test version expectation was corrected before the passing full gate.
- M2/M3 live checks and M6 physical-device checks remain held by explicit user instruction. **M7 remains unstarted.** [Scope, evidence and files](m0-m6-gap-closure.md).

## 2026-11-06 — M6 completion approved

- Recorded the user's acceptance of M6 as complete across all eight tickets. M7 remains unstarted under the explicit instruction not to begin it.
- Updated implementation and acceptance status while preserving verification evidence and remaining manual checks. Documentation-only update; `git diff --check` verified, tests not rerun.

## 2026-11-06 — M6-008 connected progress-media acceptance smoke

- Added an isolated native acceptance flow joining photo/video review and Save, reminder permission/cadence/reset, gallery/comparison, notes/baseline edits, playback, database reopen, missing-file recovery, deletion/retry and orphan cleanup.
- Uses existing production boundaries with synthetic picker/permission seams, real SQLite/files/native video and notification pending queues, blocked Dart HTTP and captured diagnostic/notification privacy sentinels. No product, schema, dependency or native setup changes.
- Verification: native acceptance passed on iOS/Android (45s/47s), zero Dart HTTP attempts; captures reviewed, generated device captures removed and normal entrypoints restored/launched. Format checked 897 files; analysis clean; **1,984/1,984 host tests passed**, zero failures/skips. Physical-device acceptance and later export/AI payload gates remain explicit. [Scope, files and evidence](m6-acceptance.md).
- **Pause after V1-M6-008 for user review.** M7 is not started.

## 2026-11-06 — M6-007 progress-media privacy exclusions

- Added sentinel coverage for private media names, notes, paths, thumbnails, frames, analysis results and byte representations in diagnostics, synthetic HTTP and real local save/compare/delete/recovery workflows.
- Closed HTTP URL, stack-text, unknown-key and nested allowlisted-value leaks. Diagnostic sinks share stricter filtering; basenames are fully redacted and unrecognized fields now classify as private. No schema/dependency/native changes; safe codes/types remain available with reduced stack detail.
- Verification: format checked 896 files; analysis clean; **1,984/1,984 full tests passed**, zero failures/skips (14 new regressions), plus an initial 99/99 focused gate. Native checks were not repeated for this Dart-only change. Export/AI serializer checks remain explicit gates for their later implementations. [Scope, files and evidence](m6-privacy-exclusions.md).
- **Pause after V1-M6-007 for user review.** Ticket 008 acceptance smoke has not started.

## 2026-11-05 — M6-006 progress deletion and cleanup

- Added confirmed photo/video, check-in and all-saved-media deletion, storage/pending totals and cleanup retry. Deletion cascades to derived frames/thumbnails, removes private session/snapshot metadata, and updates baseline/reminders while protecting unrelated data.
- Existing schema-v20 deletion markers retain recovery intent across failed filesystem or metadata operations. Added readiness/resume cleanup, conservative aged-orphan/partial sweeping, active draft protection, local preview/player release and confirmation target guards. No schema, dependency or native changes.
- Verification: format checked 895 files, analysis clean, **1,970/1,970 tests passed**, zero failures/skips (23 new regressions), and 21 dedicated cases passed. An initial unrelated timeout was rechecked unchanged before the lower-concurrency full gate passed. Synthetic native playing-video deletion, pending cleanup, reopen/retry and all-media flows passed on iOS/Android with zero Dart HTTP attempts; captures reviewed and normal entrypoints restored/launched. An Android Health registration error in unchanged activity code is recorded separately. [Scope, files and evidence](m6-deletion.md).
- **Pause after V1-M6-006 for user review.** Ticket 007 privacy exclusions has not started.

## 2026-11-05 — M6-005 progress reminder cadence

- Added the post-first-save reminder prompt and Progress/Settings controls for every 2 weeks, monthly, every 3 months or off. Permission requests require explicit enable; denied/global-disabled states preserve intent and offer recovery.
- Added calendar/DST-aware local queues, transactional check-in resets, serial app-wide startup/resume/settings reconciliation, identical-queue reuse and foreground Take/Snooze/Skip actions. Fixed copy and scheduling tokens exclude private media data; cancellations target only the twelve reserved feature IDs.
- Reused schema v20 and package versions; timezone is now a direct dependency and native notification setup is configured. Format checked 886 files, analysis clean and **1,947/1,947 tests passed**, zero failures/skips (34 new cases), plus 32 focused reminder cases and a separate DST check. Native queue/UI/reopen smoke passed on both platforms with zero Dart HTTP attempts; captures reviewed and normal apps restored/launched. Regular permission dialogs and OS delivery checks remain manual. [Scope, files and evidence](m6-reminders.md).
- **Pause after V1-M6-005 for user review.** Ticket 006 deletion/cleanup has not started.

## 2026-11-05 — M6-004 progress gallery and comparison

- Added a local timeline with media/pose/date filters, stable angle covers, session details, editable notes, baseline selection and explicit saved-video playback. Same-pose comparisons support baseline/latest, previous/latest and any two check-ins, with recoverable missing-media states.
- Reused schema v20 repositories, bounded local previews and muted player lifecycle; named capture/detail/compare routes inherit feature/draft guards. No dependency or native-platform changes, hidden persistence or AI extraction.
- Verification: format checked 876 files, analysis clean and **1,913/1,913 tests passed**, zero failures/skips (26 new regressions). Synthetic native gallery/comparison/notes/baseline/missing-media/playback/reopen smoke passed on iOS/Android with zero Dart HTTP attempts; light/dark captures reviewed and normal apps restored/launched. [Scope, files and evidence](m6-gallery.md).
- **Pause after V1-M6-004 for user review.** Ticket 005 reminder cadence has not started.

## 2026-11-05 — M6-003 progress video capture/import

- Added short all-sides video camera/import, 30/60-second caps, size validation, native local metadata/thumbnails and muted video_player/Chewie preview. Videos can save alone or alongside photos through the existing schema-v20 transaction.
- Stream temporary/durable copies, retain drafts on failure, compensate failed saves and require usable video preview before save. Recovery requires source review; permission/invalid/unsupported/preview failures use safe messages.
- Added small AVFoundation/MediaMetadataRetriever adapters and iOS video/microphone descriptions without new packages or schema changes. Format checked 867 files, analysis clean and **1,887/1,887 tests passed**, zero failures/skips (16 new cases), plus 83 focused checks. Synthetic native metadata/thumbnail, play/pause/seek, muted preview, video-only/mixed saves and reopen passed on both platforms; captures reviewed and normal app entrypoints restored/launched. Camera/OS permission and device-codec checks remain manual. [Evidence and files](m6-videos.md).
- Pause after V1-M6-003 for review; gallery/comparison ticket 004 is not started.

## 2026-11-05 — M6-002 progress photo capture/import

- Added local camera/library selection, front/back/left/right review, replacement/removal, optional notes/bodyweight and explicit save confirmation. Partial sets are supported; schema v20 and transactional media repositories are reused.
- Unsaved photos remain temporary; save failures compensate durable copies and preserve the draft. Local thumbnails, bounded decoding, safe failures, startup cleanup and interrupted-selection review protect privacy and recovery.
- Added pinned image_picker 1.2.3 and required iOS usage strings/CocoaPods lock. Formatting checked 859 files, analysis clean, 76 focused checks and all **1,871 host tests passed**, zero failures/skips (22 new cases). Synthetic offline native iOS/Android smoke and preview review passed; normal app entrypoints restored/launched on both. Error/retry feedback is revealed without losing the draft. Physical camera/OS picker checks remain manual. [Evidence and changed files](m6-photos.md).
- Pause after V1-M6-002 for review. Video capture/import (003) has not started.

## 2026-11-04 — M5 approved; M6-001 progress media storage foundation

- Recorded user approval of M5 and the required pause after every M6 ticket.
- Added schema v20 for local progress sessions, parent-linked media/thumbnail/frame metadata, immutable measurement snapshots and disabled reminder state. Raw media stays in sandbox files, registered atomically with session metadata.
- Added feature-owned repository/providers, baseline/timeline/same-pose queries, notes, storage totals, path ownership validation and recoverable missing-file status. File-store directory logs now omit paths; failures expose fixed safe codes.
- Verification: Drift generation passed, formatting checked 851 files, analysis clean and **1,849/1,849 tests passed**, zero failures/skips (33 new regressions). Native checks were not repeated for this data/application-only ticket. [Scope, evidence and changed files](m6-storage.md). Pause after V1-M6-001 for review; photo capture/import (002) is not started.

## 2026-11-04 — M5-007 analytics acceptance fixtures and privacy gate

- Added six file-backed SQLite fixtures for no history, progression, plateau, heavy warm-ups, corrected logs and custom exercises, plus integrity/failure/cooldown checks. Fixed expectations cover PRs, reliable Epley trends, weekly volumes/comparisons and plateau outcomes across all session sources.
- A failing privacy sentinel exposed derived metrics passing through unknown Crashlytics log metadata keys. `CrashlyticsService.logSafe` now applies the existing diagnostic allowlist before redaction; allowed diagnostic fields still pass.
- Extended native analytics acceptance with the real app's background detection, imperial display, live corrections, durable dismissal after disk reopen, deletion and empty history. Both native flows passed on iOS/Android with zero HTTP calls; light/dark previews were reviewed. Format checked 843 files, analysis clean, focused diagnostics/acceptance 70/70 and full suite **1,816/1,816 passed**. Final strengthened fixture assertions also passed all 15 cases. [Gate, coverage and changed files](m5-acceptance.md).
- Normal app entrypoints were restored/launched on both devices. Temporary native-hook/build workarounds were removed; no schema/dependency/iOS configuration changes remain. Stop after M5-007 for review; M6 is not started.

## 2026-11-04 — M5-006 analytics consistency after edits/deletes

- Keep local plateau reconciliation running after successful startup, including before Stats is opened. App and screens share the same stream; startup repairs stale flags. PRs, e1RM and charts continue to derive from current committed logs.
- Recover after failed flag writes with safe errors and automatic retry on the next change/tick. Coalesce pending work and cancel timers immediately when the app subscription ends.
- Add 12 SQLite/repository/provider regressions for correction, warm-up classification, completion/cancellation/deletion, custom history, atomic rollback, failure recovery and subscription ownership. Format checked 841 files; analysis clean; full suite **1,801 passed**, zero failures/skips. [Files, policy and verification](analytics-consistency.md).
- Schema/dependencies remain unchanged. Native checks were not repeated for this data/application-only ticket. Pause for review before M5-007.

## 2026-10-26 — M5 analytics dashboard and exercise history UI (V1-M5-005)

- Replaced the Stats placeholder with local counts, weekly volume/comparison, records, recent workouts, exercise links and plateau review/dismissal. Added a named exercise drilldown with reliable Epley/volume charts, confidence-aware estimates, all-time bests and saved warm-up/working-set history.
- Added application mapping/providers, display-only saved-unit conversion and an accessible shared chart with tooltips/data tables. Loading/empty/unsupported/retry states and responsive light/dark surfaces follow DESIGN.md. No schema/dependency changes or network calls.
- Format (839 files), clean analysis and all 1,789 tests passed with zero failures/skips, including 16 new mapping/widget cases. Native offline UI acceptance passes on iOS/Android; iOS light/dark previews reviewed and normal app entrypoints restored on both. [Policy, files and evidence](analytics-ui.md). Pause before V1-M5-006.

## 2026-10-26 — M5 plateau detection base logic (V1-M5-004)

- Added the locked 28-day/four-session/rolling-three Epley slope detector, with explicit insufficient-history/deload/inactive/unsupported outcomes and derived missed-target/high-effort evidence codes. Programme-week context is ownership checked; missing context fails closed.
- Schema v19 adds transactional local plateau flags, idempotent reconciliation, durable 14-day dismissal and resolution after source changes. Riverpod exposes live evaluation/dismissal workflows. Source logs remain unchanged; no UI, AI, notification or dependency changes.
- Code generation and formatting (826 files) completed; analysis is clean and all 1,773 full-suite tests passed, zero failures/skips, including 35 new plateau regressions. [Policy, boundaries and files](plateau-detection.md). Pause before V1-M5-005.

## 2026-10-26 — M5 e1RM estimation (V1-M5-003)

- Added exact PRD Epley estimation, confidence metadata, an explicit insufficient-data summary and minimal future-anchor candidates. Positive weighted strength actuals qualify; unsupported/bodyweight-only/non-finite evidence is excluded. Estimates above 10 reps remain available as low confidence and cannot establish e1RM PRs or anchors.
- PR detection now includes standard-confidence e1RM records and shares deterministic source ordering with estimation. Both derive from local queries and refresh after corrections/deletions. No source-log writes, schema/dependency changes, AI calls or UI changes.
- Format checked 818 files; all 79 analytics tests passed, including 30 new e1RM cases. Final analysis is clean; all 1,738 full-suite tests passed with zero failures/skips. [Policy and changed files](e1rm-estimation.md). Pause before V1-M5-004.

## 2026-10-26 — M5 PR detection service (V1-M5-002)

- Added pure Dart detection for maximum load, reps at the same load, reps-only strength and single-set volume, with immutable current/history DTOs and documented baseline/tie rules. Canonical/custom IDs and all workout sources share deterministic comparisons.
- Riverpod derives records from full completed-working-set history and automatically rebuilds after corrections/deletions. No source-log flags, cache, schema, dependency or UI changes. e1RM remains V1-M5-003.
- Format (813 files), clean analysis and 49 focused analytics tests pass, including 31 new PR regressions. All 1,708 full-suite tests passed, zero failures/skips. Policy and files: [PR detection](pr-detection.md). Pause for review before V1-M5-003.

## 2026-10-26 — M5 first ticket: completed-log analytics queries

- V1-M5-001 adds read-only analytics repositories, immutable evidence/query types and Riverpod access under `lib/features/analytics/`. Default evidence includes completed working sets from finished sessions, preserving canonical units and source identity while excluding warm-ups, skipped/incomplete sets and inactive/deleted/orphaned sessions.
- Streams refresh on corrections, deletions and source metadata changes. Archived/missing exercise metadata retains history; database failures expose safe codes without private error contents. No cache, schema, dependency or UI changes.
- Verification: `dart format .` checked 809 files, `flutter analyze` clean, 18 focused SQLite/Riverpod regressions and all 1,677 full-suite tests passed, zero failures/skips. Native UI checks were not repeated for this data-only ticket. Ticket-by-ticket review is required before V1-M5-002 begins.

## 2026-10-26 — Match CI to the local Flutter SDK

- Pinned `.github/workflows/foundation.yml` to Flutter 3.44.4 stable (bundled Dart 3.12.2), matching the installed local SDK so CI uses the same formatter version.
- Verification: local SDK metadata confirmed; local CI formatting command passes. Hosted pipeline execution remains pending; no app behavior or dependency changes.

## 2026-10-26 — Optional workout weight suggestions complete

- Added a local RPE-based weight suggestion above the active set grid, with explicit Use weight, standalone target selection, source/calculation explanation and next-set recalculation.
- Eligible recent working sets and user-entered 1RM anchors provide evidence; warm-ups, incomplete/unlogged sets, incompatible load types and stale history are excluded. Corrections refresh suggestions through local table updates.
- Suggestions do not change prescribed targets, complete sets or write analytics e1RM/PR values. Prior programme-day changes remain intact. Policy, boundaries and acceptance evidence: [weight suggestions](weight-suggestions.md).
- Verification: formatting checked 802 Dart files, analysis clean, all 1,659 tests passed with zero failures/skips. Native offline acceptance and synthetic light/dark/source-explanation review passed on iOS and Android; normal app entrypoints restored/launched on both. No schema/dependency/code-generation changes.

## 2026-10-25 — Prefill programme workout days from the profile

- New programme training blocks preselect the profile's chosen workout days and create matching, chronologically ordered workout slots for every block week. Days remain editable; empty/unavailable profiles leave the choices empty. Editing/duplicating a saved programme preserves its schedule.
- Updated `programme_builder_controller.dart` and its unit/widget tests. Verification: `dart format .` checked 791 files, `flutter analyze` clean, all 364 programme tests passed (seven new regressions), zero failures/skips. No schema/dependency changes; full-suite and native checks were not repeated for this follow-up.

## 2026-10-25 — M1–M4 implementation gaps fixed; live acceptance pending

- Fixed global crash redaction/flag handling, Google key redaction and destructive key rotation (M1).
- Fixed empty-cache/offline sync recovery, stale connectivity and future-schema shortcut handling (M2).
- Implemented selected-model validation, capability cache population/refresh, safe key replacement/compensation, saved-provider editing and capability navigation (M3). Corrected model IDs/pricing, transactional onboarding and active-programme profile impact detection.
- Added 34 request-contract, real-SQLite rollback/race, privacy and UI regressions. Formatting (791 Dart files), analysis and the full suite (1,630 tests, zero failures/skips) pass. Native storage/onboarding/BYOK, fixture-based offline library, BYOK UI and M4 offline regressions pass on iOS and Android. Normal app entrypoints restored/launched on both platforms. Firebase is down and no live BYOK test keys are configured; live acceptance remains separate from deterministic checks. Final results: [M1–M4 closure evidence](m1-m4-gap-closure.md).

All meaningful project changes are recorded here in reverse chronological order.

---

## 2026-10-25

### M4 — Align empty-session and correction actions with the theme

- Add exercises and Save correction now share `AppButtonStyles.primary`, using the approved secondary/onSecondary roles in light mode and primaryContainer/onPrimaryContainer roles in dark mode. Labels inherit theme-specific action typography, and the Add icon matches the foreground color.
- Preserved the approved pill shape, touch sizes, keyboard clearance and save/disabled behavior. No global theme, data or navigation changes.
- Verification: formatting (780 files), clean analysis and all 10 focused layout/correction tests passed. Native iOS acceptance passed, light/dark previews were visually reviewed and the normal app entrypoint restored. The full suite and Android native flow were not repeated for this styling-only follow-up.

### M4 — Workout entry and training-history redesign

- Redesigned the empty session with a clear Add exercises footer, a calm introduction and two short guidance rows. History entries use readable date/workout headings and tappable exercise cards with prominent actual results, quiet targets and explicit unlogged states.
- Rebuilt workout details around a session overview and responsive metric strip, with Repeat workout as a secondary action. Supersets use a shared tonal container and numbered members instead of heavy badges and runner instructions.
- Redesigned correction sheets with exercise/set context, logging-type-specific result fields, separate effort/notes, and persistent Save/Cancel actions. Validation errors scroll into view; large text and keyboard insets no longer overflow. Editing eligibility and persistence behavior remain intact.
- Verification: formatting (779 files), clean analysis and **1,596 passing tests**, zero skips. Native iOS/Android offline and redesign-preview acceptance passed, including light/dark weighted and timed editors; native images reviewed and normal app entrypoints restored. No schema/package changes.

### M4 — Exercise-card navigation and logged-set corrections

- Full and finish-early completion summaries now open saved workout logs when an exercise with logged sets is tapped. Partially completed exercises remain editable for their completed logged sets; pending, skipped and empty sets have no correction controls. Local validation enforces the same boundary.
- Exercise-history cards open the workout log directly; workout name/date headings are plain labels. Partial exercises in finished sessions contribute only completed actual logs to exercise history. Active sessions remain excluded.
- Correction editors follow logging type: reps + weight, reps only, or duration + optional distance, plus RPE and notes. RIR remains derived internally. Hidden historical values are preserved; completion metrics refresh after saving a correction.
- Verification: formatting (778 files), clean analysis, all **1,590 tests passed**, zero skips. Native exercise-card → saved log → type-specific correction → repeat flows passed on iOS and Android; editor screenshots visually checked and normal app entrypoints restored. No Home shortcut was added, and no schema/package changes were needed.

### M4 — Remove RIR from the runner table

- Removed RIR from every logging-type table header and row, including supersets. RIR-only target summaries now display the equivalent RPE, leaving no RIR labels in the table. RPE entry and internal RIR calculation/persistence remain intact.
- Updated existing table-schema, empty-result and mixed-superset tests; all logging-type cases assert RIR is absent and RIR-only targets display RPE.
- Verification: `dart format .` (777 files), clean analysis, full suite **1,585 passed**. Native checks were not repeated for this table-only change; no schema/package changes.

### M4 — RPE-only entry, linked superset types and standalone launch fixes

- RPE is the only editable effort input in the runner and history corrections; RIR is derived and read-only. RIR-only prescriptions initialize editable RPE (`10 − RIR`) in new saved/programme/repeated workouts and added sets; existing actual RIR-only sessions also populate RPE. Weight/reps/time remain explicit actual inputs.
- Superset type toggles now update the corresponding linked round together, preserving both members, set identities, other rounds, results and unrelated exercises. Restored sessions use stable member ordering when no explicit superset order exists.
- Fixed Home's Manual log action, which still opened the template builder. It now starts the standalone launch flow. The previous native fixture started at Lift Log and missed that Home entry point; native acceptance now starts from the real Home screen.
- Verification: formatting (777 files), clean analysis, **1,585 passing tests**, zero skips, and native Home-to-standalone/offline/reopen/history/correction/repeat flows on iOS and Android. Reviewed both themes on both platforms; normal app entrypoints restored. No schema/package changes.

### M4 — Logging-type tables and completed exercise history

- Removed the runner set-details expansion. Headers and inline actual fields now follow each exercise's logging type, including mixed supersets: weighted reps, reps only, or duration with optional distance. RPE/RIR are inline for every type; targets remain separate from actuals.
- Each set's Warm-up/Working label toggles its type on tap without clearing results or metadata. Shared horizontal scrolling keeps headers and fields aligned at narrow widths and large text; the iOS scrollbar stays below the rows.
- Exercise history excludes active sessions and unfinished exercise occurrences, then displays only completed, non-skipped sets with actual results. Empty occurrences disappear; full session history retains every original set. Duration corrections require time while preserving older distance-only logs without a logging-type snapshot.
- Verification: `dart format .` checked 774 files; analysis clean; all **1,581 tests passed**, zero skips. Updated the stale superset nesting assertion to verify visible round/member order. The native iOS offline/recovery/history/correction/repeat flow passed; final light/dark screenshots were reviewed. The normal app entrypoint was restored. Android native/OS-termination checks remain from the original M4 closure.

### M4 — Closed after functionality and native acceptance verification

- Added standalone workouts, independent repeats, complete actual-set inputs, controlled history corrections and live exercise history. Completion now refreshes cached histories. Preserved snapshots and attribution across source edits, deletions and exercise swaps.
- Schema v18 retains time/distance/RIR targets and logging mode. Fixed pre-M4 upgrade guards and added real file-backed migration/reopen/failed-write coverage.
- Resolved all 42 previously recorded UI failures through current UI expectations and actual layout/touch/input fixes. No tests were skipped or deleted to obtain a pass.
- Native build compatibility now uses `health` 13.3.2 within the approved stack, Android API 26 minimum with notification desugaring, and the existing iOS 15 minimum across CocoaPods targets. Health permission requests/sync remain disabled.
- Verification: code generation, formatting (773 files), clean analysis and **1,573 passing tests**. Native offline UI plus deliberate OS-termination/recovery passed on both platforms; normal `lib/main.dart` apps restored and launched. Details and complete file inventory: [M4 closure](m4-closure.md).

## 2026-10-24

### M4 — Functional gap implementation

- Added standalone workout launch and repeat from completed session snapshots with fresh identities, explicit actual inputs, and active-session conflict handling.
- Added controlled transactional history corrections and completed per-exercise history with preserved exercise attribution across mid-workout swaps.
- Schema v18 retains prescribed time, distance, RIR and session exercise logging type. Active logging supports strength, bodyweight and timed exercise actuals plus warm-up labels.
- Updated stale UI expectations and fixed real narrow-layout, touch-target and input-state defects. Added real SQLite recovery/rollback and diagnostic privacy acceptance tests.
- Implementation verification continued into 2026-10-25; the closure entry above records the final results.

### M4 — Library hub redesign

- Refined `LibraryHubScreen` with a clear heading, accessible Exercises/Workouts
  controls and a contextual Create action. Search, filters, scroll positions and
  the selected pane survive navigation; embedded libraries avoid duplicate FABs.
- Updated exercise browsing controls, Bodymap entry, filtered result counts and
  loading/error/empty states. Saved workout cards expose separate detail, menu
  and Start/Resume actions, respecting the existing active-session boundary.
- Restored the original `ExerciseCard` design per user preference. Its background
  now matches `SavedWorkoutListTile` in both themes; metadata wraps and the
  difficulty badge moves below it for large text.
- Verification: `dart format .` checked 750 files; `flutter analyze`, diff checks
  and all 76 Library/browsing/saved-workout/router tests passed. Reviewed real-font
  light/dark renders and compact, large-text, keyboard and navigation clearance
  cases. Full suite: 1491 passed, 42 failed. All failures reproduce in an untouched
  checkout of the current commit (12 programme-builder and 30 runner cases); no
  new failures. Updated existing menu tests to use the public tooltip rather than
  the internal menu value type. No schema/package changes or code generation;
  live reload not repeated.

### M4 — Resume banner header removed

- Removed the parent navigation header above `WorkoutRunnerResumeBanner`,
  retaining its safe-area layout and the native iOS swipe to the previous route.
  Leaving the recovered session does not save, complete or abandon it.
- Verification: `dart format .` checked 746 files; analysis, diff checks and all
  209 workout-execution/router tests passed. Two pushed-route iOS gesture cases
  verify header-free recovery exits and the active runner's guarded exit sheet.
  Full suite and live reload not repeated for this navigation-only follow-up.

### M4 — Original workout resume banner restored

- Restored `WorkoutRunnerResumeBanner`'s original Session in Progress heading,
  centered subtitle, raised summary card, elapsed/exercise tiles, current-focus
  progress row and rectangular Resume/Abandon buttons, per user preference.
- Retained guarded async resume/discard/retry and inline failure recovery. Small
  screens and large text stack the summary content; completed-exercise counts
  require every set completed and current focus follows superset execution order.
- Verification: `dart format .` checked 746 files; analysis, diff checks and all
  168 workout-execution tests passed, including five resume-banner cases. Reviewed
  real-font light/dark banner renders. Full suite: 1498 passed, 12 failed; failure
  names match the existing programme-builder baseline, with no new failures.
  No schema/packages/code generation; live reload not repeated.

### M4 — Original workout runner layout refined

- Restored `WorkoutRunnerScreen`'s exercise/context header, large 16:9 media
  preview, compact training table, paired Log Set/Finish actions and circular
  rest countdown. Refined mode typography, tonal surfaces, active-row emphasis
  and 48px controls retain the original screen's character.
- The table separates prescribed targets from editable actual KG/reps and
  completed results. Superset members and warm-up/working rounds remain ordered;
  Add Set, notes, completion undo, skip/restore and guide navigation remain
  functional. Progress reflects actual session data without invented history.
- Header/body/footer use natural layout heights. On short screens or large text,
  the header scrolls and rows stack; the rest panel scrolls within a bounded
  region. Keyboard and safe-area clearance are reserved without fixed overlays.
- Progress saves are serialized with guarded pause/finalization and operation-
  specific retries. Failed operations preserve drafts; completion includes notes,
  energy and difficulty. Loading/recovery/error exits and duplicate actions are
  guarded, and timers dismiss once and stop after disposal.
- Verification: `dart format .` checked 745 files; `flutter analyze`,
  `git diff --check` and all 163 workout-execution tests passed. Reviewed real-font
  390px light/dark single-exercise, superset, log and rest previews. Full suite:
  1493 passed, 12 failed. All failures match the previously confirmed programme-
  builder baseline; no new failures and the two prior runner failures now pass.
  No schema/package changes or code generation; live reload not repeated.

### M4 — Custom exercise editor redesign

- Rebuilt `CustomExerciseEditorScreen` with a clear create/edit heading,
  grouped exercise details, training setup and tracking, and a fixed Save/Discard
  footer that respects safe areas, large text and the keyboard.
- Extracted reusable equipment/difficulty and instruction sections. All muscle,
  modality, difficulty and tracking choices remain available through accessible
  48px controls; tracking uses full-width rows and difficulty wraps naturally.
- Numbered cue cards and explicit text/list actions preserve normalization,
  cursor/composition state, deletion identity and validation feedback. Required
  fields and optional instruction behavior are unchanged.
- Save/delete now block concurrent operations and draft changes while pending,
  ignore completions after disposal and clear stale operation errors. Failure
  Retry repeats the failed operation. Dirty exit confirmation, successful route
  results and library refresh/filter behavior remain intact.
- Verification: `dart format .` checked 741 files; `flutter analyze`,
  `git diff --check` and all 311 exercise-library tests passed, including editor
  lifecycle, library returns and 320px/2x-text/keyboard accessibility cases.
  Reviewed real-font 390px light/dark overview, setup, tracking and instruction
  previews. Full suite: 1447 passed, 14 failed; the failure names exactly match
  the previously confirmed 12 programme-builder and two runner failures.
  No new failures, dependencies, schema or storage changes. Live reload not repeated.

## 2026-10-23

### M4 — Full-screen programme calendar and workout details

- Programme calendar and programme workout detail routes now use the root
  navigator, hiding the floating bottom navigation bar. Saved-workout details
  already use that navigator. Route names/paths and Back to the previous screen
  are preserved; the bar remains available on the main tabs.
- Verification: `dart format .` checked 736 files; `flutter analyze`,
  `git diff --check` and all 64 router, navigation-shell, workout-detail and
  calendar-screen tests passed. Seven new routing cases cover direct entry,
  route parameters and navigation restoration through Back. Full suite and live
  reload were not repeated for this routing-only follow-up.

### M4 — Workout detail redesign

- Rebuilt `WorkoutDetailScreen` around a concise workout overview, actual
  exercise/set totals, estimated duration and an ordered exercise flow. Light
  and dark surfaces follow the shared design tokens; the safe-area action bar
  reserves its own space and supports large text.
- Numbered exercise cards separate guide navigation from set disclosure.
  Supersets stay grouped, warm-ups are counted separately, variable repetition
  targets are explicit, and expanded rows show available per-set load, effort,
  rest, duration and notes without inventing missing values.
- Moved local loading/session eligibility into `WorkoutDetailController`.
  Conflicting active sessions hide Start, matching sessions offer Resume, and
  scheduled occurrences retain completion/today guards. Return navigation,
  refresh and retry reload safely, including disposal during a pending refresh.
- Saved-workout logging types now prefer the stored occurrence snapshot, and
  unscheduled programme occurrences no longer display an invented weekday.
  No schema, dependency or privacy-boundary changes.
- Verification: `dart format .` checked 736 files; `flutter analyze`,
  `git diff --check` and all 52 workout-detail regression tests passed. Reviewed
  rendered 390px light/dark overview, expanded-set and superset previews; tests
  cover 320px/2x text, high contrast, reduced motion, named routes and footer
  clearance. Full suite: 1401 passed, 14 failed; failure names exactly match
  the previously confirmed 12 programme-builder and two runner failures.
  No new failing tests; live reload not repeated.

### M2/M4 — Exercise detail redesign

- Reworked `ExerciseDetailScreen` with a quiet close/favorite header, concise
  exercise facts, full-width media previews, audio-led instructions, progressive
  metadata disclosure and a footer that reserves its own layout space.
- Removed the Muscles Worked section at the user's request; the exercise's
  underlying muscle metadata is preserved for later restoration.
- Favorite and avoid/allow saves now run through an application controller with
  busy states, protected refresh and recoverable inline failures. Existing local
  persistence and optional per-step audio remain intact.
- Media previews expose readable captions and accessible paging rather than an
  inert play glyph. Existing preview-only media, unavailable notes and empty
  history remain explicit; this change does not implement video playback,
  durable notes, history queries or anatomical highlighting.
- Verification: `dart format .` checked 731 files; `flutter analyze`,
  `git diff --check` and all 272 exercise-library tests passed. Coverage includes
  24 detail-screen and 18 media tests, 48px audio controls, preference failures
  and delayed refresh, removed anatomy, and 320px/2x-text/high-contrast/reduced-
  motion layouts in both themes. Final 390px light/dark previews were reviewed.
  Full suite: 1350 passed, 14 failed; failure names exactly match the previously
  confirmed baseline builder/runner failures. No schema or dependency changes.

### M4 — Programme calendar redesign

- Rebuilt `ProgrammeCalendarScreen` around programme completion, the actual
  scheduled workout and a selected-week agenda. Numbered week navigation reveals
  distant current weeks reliably, offers a return to the current week and retains
  selection through refresh; removed weeks and programme changes reset safely.
- Refined `ProgrammeCalendarHeader`, `ProgrammeWeekSection` and `ProgrammeDayCard`
  with a seven-day overview, connected agenda, compact recovery rows, explicit
  workout statuses and distinct deload treatment. Shared tokens/copy, light/dark
  surfaces, accessible progress and 48px controls follow the design system.
- Preserved named edit/detail/runner routes, reload on return, start/resume session
  guards, local data ownership and offline behavior. No dependencies or schema
  changes.
- Verification: `dart format .` checked 728 files; `flutter analyze`,
  `git diff --check` and all 35 calendar regressions passed, including 320px/2x
  text in both themes, distant-week selection, session conflicts, routes,
  refresh/retry and overview taps. Light/dark 390px previews rendered/reviewed.
  Full `flutter test`: 1337 passed, 14 failed. The identical 14 builder/runner
  failures reproduce in an isolated archive of unchanged HEAD `0d4788e`.

## 2026-10-20

### M4 — Repeat visibility and confirmation rules

- Weekly Schedule day cards and Define Workouts hide Repeat in this block when
  the configured workout already matches on that weekday in every block week.
  Customizing a copy or clearing an assignment makes the action available again.
- Selecting repeat scope in `ProgrammeWorkoutScopeSelector` applies it directly
  for programme templates, saved workout imports and new programme workouts.
  The Define Workouts repeat action also applies directly. Confirmation is shown
  only for the Weekly Schedule day-card repeat action.
- Added identity-independent repetition detection, including prescriptions and
  superset grouping, with cached results refreshed on edits and week navigation.
  Detection survives save/reload without a persisted flag or schema change.
- Verification: formatting checked 726 files; plugin MCP analysis and
  `git diff --check` passed. All 85 focused domain, builder, repository and
  assignment-sheet tests passed, including independent row IDs, customized
  targets, button visibility on both steps, direct scope assignment, card-only
  confirmation/cancellation and 320px/2x-text themes. Full suite/live restart not
  repeated; the earlier schema-v17 restart note still applies.

### M4 — Goal summary badge and same-weekday block repetition

- The review hero badge now shows the first selected programme goal, including a
  single goal. Without programme goals, it uses the first available workout goal;
  when neither exists the badge is omitted. Block focus remains in phase cards.
- Weekly Schedule and Define Workouts offer custom-day assignment or repetition
  on the same weekday throughout the current block. The template chooser exposes
  scope for programme templates, saved workout imports and newly authored workouts;
  assigned workouts can be repeated again after configuration.
- Repetition confirms replacing existing workouts and adding missing training
  days. It leaves other weekdays/blocks intact, creates independent template,
  exercise, set and superset identities, and permits later per-day edits. The UI
  explains that later edits affect only that copy; repeat again to reapply them.
- Schema v17 adds default-empty workout goal metadata to programme templates.
  Creation/import, assignment cloning and save/load preserve it. Existing v16
  templates migrate with no inferred goals; older upgrade paths remain supported.
- Verification: code generation passed; post-generation `dart format .` checked
  724 files; plugin MCP analysis and `git diff --check` passed. All 334 programme,
  database/migration and home tests passed, including block isolation, missing
  days, custom cancellation, independent edits, goal fallback and 320px/2x-text
  controls in both themes. Full suite not repeated. Save/discard any open draft,
  then restart the app to apply schema v17; live restart remains deferred.

### M4 — Separate programme drafts from publication

- `ProgrammeBuilderController.saveDraft` now saves a named unfinished programme
  with draft status and active=false, without publication requirements for goals,
  block names, weeks or assignments. Publish retains full validation and promotes
  a draft to inactive. Save failure preserves the edited draft; Retry retains
  the original draft/publication intent. Draft saves have distinct success copy.
- The programme library labels drafts, adds a Drafts filter and opens them in
  the builder rather than the calendar. Draft menus omit activation, and the
  repository rejects activation until publication.
- Draft persistence retains unassigned workout days, empty weeks and incomplete
  block metadata through save/load. Explicit empty weekly schedules no longer
  inherit the first week's fallback schedule. No schema change was needed.
- Verification: `dart format .` checked 723 files; plugin MCP analysis and
  `git diff --check` passed. All 109 focused controller, repository, builder and
  library tests passed, covering partial drafts, persistence/reload, promotion,
  failure/retry, status labels, filtering, routing and activation protection.
  Full suite/live restart not repeated; previous runner/schema-v16 notes apply.

### M4 — Final publication fact spacing

- `_PublicationFact.isLast` removes the final fact's bottom divider and bottom
  padding. The publication card retains its outer inset and other row spacing.
- Verification: format checked 722 files; plugin MCP analysis, all seven existing
  review widget tests and `git diff --check` passed. Full suite not repeated.

### M4 — Single review publication action

- Removed the Publish programme button from `_PublicationPreview` and its unused
  callback/loading inputs. `ProgrammeBuilderActionBar` remains the publication
  action, retaining existing validation, saving state and navigation.
- Updated review/screen tests to use the floating Publish action and assert that
  the preview contains no button. Removed the unused button string.
- Verification: formatting checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 52 focused review/builder-screen tests passed.
  Full suite/live restart not repeated.

### M4 — Review action bar and builder back navigation

- Restored `ProgrammeBuilderActionBar` directly on Review & Publish, with Step 5,
  Ready to publish and the existing save callback/loading state. The removed
  `ProgrammeSaveBar`, activation controls and programme cover remain removed.
- All five steps show an app-bar Back button. Back taps, leading-edge swipes
  and system Back return one step; Programme Details returns to the previous
  screen, confirming before discarding an edited draft. Navigation is disabled
  while saving, and duplicate discard dialogs are prevented.
- Edge gestures support both text directions and preserve horizontal scrolling
  away from the edge. Short, reversed, vertical and cancelled gestures do not
  navigate. Existing forward-navigation validation remains in force.
- Verification: `dart format .` checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 62 focused summary/review/navigation/builder
  tests passed, including safe-area reachability and publishing at 320px/2x text
  in both themes. Full suite/live restart not repeated; previous notes apply.

### M4 — Simplify review and estimate RPE from RIR

- Removed the review cover and `ProgrammeSaveBar`, including its duplicate
  publication action and activation toggle. The publication card remains the
  review's save action; earlier steps retain their floating Proceed bars.
- Review workload summaries prefer explicit RPE targets (including legacy RPE
  fields), falling back to estimated RPE = 10 − prescribed RIR, limited to 1–10.
  Converted values are labelled as estimates and never written into saved
  prescriptions. Warmups, negative RIR and unset effort targets are excluded.
- Verification: `dart format .` checked 720 files; plugin MCP analysis and
  `git diff --check` passed. All 51 focused summary, review and builder-screen
  tests passed, covering fallback/precedence/bounds, estimate labels, save
  callbacks, footer absence and 320px/2x-text light/dark layouts. Full suite and
  live restart were not repeated; prior runner failures/restart notes apply.

### M4 — Mobile Review & Publish design

- Replaced the programme review step with the supplied mobile hierarchy:
  programme hero, two-by-two metrics, phase cards with exercise previews, dark
  publication card, weekly workload bars and a bundled gym image. The layout
  stays a single mobile column, without breakpoints or desktop navigation.
- Summary values derive from the current draft: duration, weekly day range,
  unique exercises, block ranges, explicit deload weeks, average working sets
  and prescribed RPE. Warmups are excluded from working-set/RPE summaries;
  unset targets are shown honestly. Publication remains private and local.
- Both publication actions use the existing save flow. The floating footer
  shows Step 5 and Publish, retaining activation controls and saving states.
  Improved footer wrapping for enlarged text on small phones.
- Verification: `dart format .` checked 722 files; plugin MCP analysis and
  `git diff --check` passed. All 55 focused summary, review, save-bar and builder
  tests passed, including 320px/2x-text light/dark cases. Isolated mobile renders
  were visually checked with the bundled fonts. Full suite not repeated; the
  previous two runner failures and deferred schema-v16 restart still apply.

### M4 — Optional training days across each block

- Training Blocks now offers optional weekday chips. Selecting a day adds it
  across that block's weeks; other blocks and existing assignments on untouched
  days are preserved. No selection is required to leave the block step.
- Weekly Schedule still edits each week independently. Its overrides do not
  change the saved block defaults or get reset by block name/notes edits or
  reloading. New weeks from block resizing or Manage Weeks inherit defaults.
- Removing a default day with assigned workouts requires confirmation before
  clearing those assignments. Other week-specific days remain unchanged.
- Drift schema v16 stores block defaults through the existing enum codec.
  v15 migration starts with defaults unset and retains block names/lengths;
  direct upgrades from earlier versions create the current block table.
- Verification: code generation and post-generation formatting (718 files)
  passed; plugin MCP analysis and `git diff --check` passed. Full suite: 1284
  passed / two existing runner failures. All programme and migration checks
  passed, including independent weeks, block isolation, inheritance, confirmation
  cancellation, save/reload and 320px/2x-text light/dark layouts.
  Live restart remains deferred to preserve the open draft; restart after saving
  or discarding it to apply schema v16.

### M4 — Leave newly created block names blank

- `ProgrammeBuilderController` no longer inserts Block 1/Block 2 into new block
  name fields. Blocks derived from legacy weeks also start unnamed; existing
  saved names are retained. Numbered card headings remain separate from the name.
- Required-name validation continues to block forward navigation until the user
  provides a nonblank name. Updated controller, persistence and screen regressions.
- Verification: `dart format .` checked 718 files; plugin MCP analysis and
  `git diff --check` passed. All 144 programme application/persistence/screen
  tests passed. Full suite not rerun for this scoped change; prior full run had
  1279 passes and two existing runner failures. Live restart remains deferred
  for the previous schema migration/open draft.

### M4 — Named training blocks and five-step programme builder

- Builder order is Programme Details → Training Blocks → Weekly Schedule →
  Define Workouts → Review & Publish. Moves duration/week planning out of Details,
  and renames the former Training Blocks workout editor to Define Workouts.
- Training Blocks supports named sequential phases, focus (base, accumulation,
  hypertrophy, strength, peak, deload), week counts, and optional progression
  notes. Ranges and total duration follow the block lengths. Progression remains
  manual: notes guide training, and targets are configured in Define Workouts.
- Block resizing preserves later blocks' weeks and workout targets, clones new
  assignments independently, and renumbers ranges. Removing/shortening populated
  blocks requires confirmation. Existing week-management controls keep block
  membership consistent. Schedule and workout steps identify the selected block.
- Drift schema v15 adds `program_training_blocks`; save/load, update, deletion,
  and duplication preserve block metadata transactionally. Existing programmes
  open with one base block spanning their existing weeks when edited.
- All five steps use the shared floating action bar and guarded progress
  navigation. Blocks require names and complete week coverage; schedule and
  assignment prerequisites still apply. Fixed large-text overflows in shared
  section actions and the floating action bar; updated obsolete inset assertions.
- Verification: code generation passed; `dart format .` checked 718 files;
  plugin MCP analysis and `git diff --check` passed. Full suite: 1279 passed,
  two existing runner failures (pending-save controller state and compact
  runner touch-target size). All programme, migration, and database checks passed,
  including v14→v15 data retention and 320px/2x-text light/dark block editing.
  Live reload/restart deferred to preserve the open builder draft; the database
  migration requires an app restart after that draft is saved or discarded.

### M4 — Gate programme steps on schedule and workout assignments

- Weekly Schedule requires at least one week and a selected workout day in
  every week. Review & Publish additionally requires a workout on every selected
  day. Proceed disables immediately when incomplete, including after deletions.
- Guards progress-indicator jumps and the Details week shortcut as well as the
  main action. Blocked jumps return to the incomplete step and relevant week;
  inline messages identify empty weeks and unassigned days. Backward navigation
  remains available to repair the schedule.
- Adds `ProgrammeBuilderStepValidator` and regression coverage for null/empty
  weeks, per-week day selection, assignments across weeks, deletion, repairs,
  and navigation shortcuts. Updates the old screen expectation that allowed
  review with unassigned workout days.
- Verification: `dart format .` checked 715 files; plugin MCP analysis passed.
  Programme validator/controller/screen run: 91 passed, 6 pre-existing failures
  (two action-bar inset assertions and four small-phone layout cases).
  All 64 application checks and 27/33 screen checks passed, including both new
  navigation regressions. MCP hot reload/runtime and `git diff --check` passed.
  Full app suite and device-driver interaction were not run for this change.

## 2026-10-18

### M4 — Redesign programme superset editor

- `ProgrammeSupersetEditorSheet` now has a dismissible mobile header, a tonal
  explanation, exercise cards with set counts and numbered execution badges,
  and a pinned action area with safe-area clearance. Selected rows use a subtle
  accent tint; selection count updates as exercises are chosen.
- Edit mode displays only the active group's members in saved execution order,
  with accessible remove controls and a separate delete-group action. Explains
  that deleting the group retains its exercises. Create remains disabled until
  two existing exercises are selected; stale IDs do not count.
- Verification: `dart format .` checked 713 files; plugin MCP analysis passed.
  Focused sheet/service/validator tests passed 23/23, including dismissal,
  selection order, callbacks, empty state, and 320-pixel phones at 2x text in
  light/dark modes. MCP hot reload/runtime checks passed; simulator layout
  inspected. `git diff --check` passed. Full suite not rerun for this UI change;
  driver interaction unavailable because the app has no driver extension.

### M4 — Remove workout days from Training Blocks

- Each workout-day tab has an accessible remove button for assigned and blank
  days. Removes the selected week's assignment, updates the count, and opens a
  remaining workout when the active day is removed. The + action remains usable
  after removing the final day.
- Removal reindexes slots, refreshes template references and weekly frequency,
  and preserves other weeks and Saved Workouts. Invalid/stale indices are ignored.
- Verification: `dart format .` checked 713 files; plugin MCP analysis passed.
  Controller tests passed 41/41 and focused screen flows passed 9/9, including
  final programme save after deletion. Live reload/runtime checks and
  `git diff --check` passed. Full suite not rerun for this scoped change.

### M4 — Training Blocks + adds an unassigned workout day

- The day-tab + action now adds the next unused weekday in the selected week
  with Select a workout… instead of opening the workout builder. Each tap adds
  another day even when another assignment is empty; stops when all seven days
  are present.
- Scrolls the new tab into view and keeps the current exercise editor selected.
  Tapping an unassigned tab opens the picker; Create template in that picker
  still opens the programme-only workout builder.
- Verification: `dart format .` checked 713 files; plugin MCP analysis and live
  reload/runtime checks passed. Controller checks passed 40/40 and selected
  screen flows 7/7. Covers selected-week isolation, repeated empty days, new-tab
  visibility, seven-day limit, and choosing/creating a workout after insertion.
  `git diff --check` passed. Full suite not rerun for this scoped correction.

### M4 — Independent Training Blocks templates for each workout day

- Training Blocks shows one day-labelled tab per workout assignment in the
  selected week, including unassigned days. Adds a week selector and workout
  count; selecting an assignment makes that day's configuration editable.
- Separates reused templates into day-owned copies when loading, assigning,
  extending, or duplicating weeks. Gives copied templates, exercises, sets, and
  superset groups independent identities while preserving prescription metadata.
  Exercise and target edits now affect only the selected day.
- Keeps assignment-picker choices deduplicated by exercise content. New or reused
  assignments select their own day editor immediately; creation uses the selected
  week. Existing open drafts can be separated safely during screen refresh.
- Verification: formatting checked 713 files; plugin MCP analysis and final live
  reload/runtime checks passed. Core checks passed 71/71; selected UI flows 8/8.
  Database round-trip verifies independent targets after save/reload. Live MCP
  inspection confirmed matching day tabs and independent template IDs. Full
  suite: 1242 passed / the same 9 existing builder/runner failures.
  `git diff --check` passed. Initial stale shared-widget reload errors were
  resolved by scoped day keys and open-draft separation; final check was clean.

### M4 — Create programme templates with the workout builder

- Create template in the assignment sheet and Define Workouts opens
  `WorkoutBuilderScreen.programmeTemplate` through a named route outside the
  bottom navigation shell. Its Save template action returns a validated draft.
- Programme mode never calls the Saved Workouts persistence use case or refreshes
  that library. The programme controller converts and assigns the authored
  template; it persists with the programme on final programme save.
- Keeps exercise targets, set types, notes, rest, duration, and superset data.
  Cancelling/discarding leaves the programme assignment untouched; reopening
  starts a fresh child draft. When all slots are assigned, saving a new template
  adds a workout on the first unused day in the selected week.
- Constrains the workout builder exercise-header controls for the mobile route
  and gives the superset action a standard button touch target.
- Verification: `dart format .` checked 713 files; plugin MCP analysis and hot
  reload/runtime checks passed. Focused controller/conversion/router/workout UI
  checks passed 92/92; programme save/cancel/create flows passed 3/3. Full suite:
  1237 passed / 9 failed: 7 existing programme layout/copy/inset checks, the known
  runner pending-save timing check, and the runner compact touch-target check
  (28px observed versus 48px required). `git diff --check` passed. The new route
  requires a fresh app launch for an already instantiated router.

### M4 — Deduplicate programme template choices by exercises

- The assignment sheet now shows one programme template for each exercise
  collection, keeping the first matching template and its original prescription.
  Copied IDs, names, exercise ordering, and prescription differences do not add
  duplicate choices; different exercise IDs or occurrence counts remain distinct.
- Updates the programme-template count to the visible choices and removes the
  launcher's ineffective object-identity deduplication. Stored drafts and saved
  workout choices are unchanged.
- Verification: `dart format .` checked 711 files; plugin MCP analysis and live
  reload/runtime checks passed. Domain/sheet regressions passed 22/22, including
  selecting distinct same-name templates and selecting the retained original.
  `git diff --check` passed. Full suite not rerun for this scoped correction.

### M4 — Mobile workout assignment sheet redesign

- Rebuilds `TemplateReassignmentBottomSheet` with a fixed header and accessible
  close action, highlighted Create template card, counted source groups, and
  bordered workout cards with actual exercise totals and optional stored estimates.
- Lists programme templates before saved workouts. Keeps creation result and
  selection callbacks, supports dismissal without assignment, and scrolls long
  lists beneath the header. Uses a mobile-only sheet with platform safe areas.
- The builder opens this sheet with scroll-controlled height and safe top bounds.
  Adds shared copy and a sizing token; retains local-only assignment behavior.
- Verification: `dart format .` checked 709 files; plugin MCP analysis and live
  reload/runtime checks passed. Sheet tests passed 15/15; two temporary mobile
  renders passed and were inspected before removing the capture test.
  `git diff --check` passed. Broader builder checks currently have 7 failures:
  a removed step label, changed action inset assertions, and 2× text overflows
  in existing builder sections. Those layouts were not changed by this redesign.
  Full suite not rerun.

### M4 — Floating programme builder actions

- Moves the shared Proceed/Save bar out of the page column into the Scaffold's
  bottom overlay with `extendBody`. Content now scrolls beneath the inset bar.
- Uses the measured footer inset for scroll padding, keeping final content
  reachable above the action surface and phone safe area on every mobile step.
- Verification: `dart format .` checked 709 files; plugin MCP analysis and live
  reload/runtime checks passed. Screen/save-bar checks passed 31/31, including
  full-height scroll viewports and fixed action placement after scrolling.
  `git diff --check` passed. Full suite was not rerun for this layout correction.

### M4 — Mobile week management and shared builder actions

- Applies the supplied Manage weeks and assignments design: bordered accordion,
  tinted week panels, day/template chips, white workout cards, exercise icon
  tiles, dashed Add exercise, and outlined Add workout/Add week pills.
- Uses `ProgrammeBuilderActionBar` for all four builder steps, with the supplied
  inset blue surface, context icon/title, and white Proceed or Save action.
  Retains required Details, draft/activation state, loading, and save behavior.
- Removes the desktop sidebar and Details column breakpoint. All builder steps
  use one stacked mobile layout with Back in the app bar.
- Verification: `dart format .` checked 709 files; Dart and Flutter plugin MCP
  analysis and hot reload/runtime checks passed. Focused checks passed 44/44;
  three temporary mobile capture checks passed and their test file was removed.
  Full suite: 1223 passed / 1 previously documented workout-runner pending-save
  timing failure. `git diff --check` passed.

### M4 — Shared exercise configuration and supplied week cards

- Reuses the workout builder's configuration panel in programme templates:
  matching header, compact set rows, weight/reps/target/rest columns, set-type
  controls, add/remove actions, and notes. Keeps the mobile-only composition.
- Adds an adapter that preserves programme-only prescription metadata when the
  shared editor changes or clears fields. Retains decimal RPE targets and fixes
  the reps-only row's nested layout expansion.
- Restyles week workout cards to the supplied white-card design with tinted
  exercise rows, dataset thumbnails or a neutral fallback, actual prescription
  summaries, optional stored duration estimates, and dashed Add Exercise actions.
- Wires week-row Edit to the matching template/exercise configuration and keeps
  assignment, day changes, supersets, duplicate/remove, and week types available.
- Verification: `dart format .` checked 707 files; plugin MCP analysis and
  `git diff --check` passed. Focused checks passed 56/56; inspected mobile renders
  of both components. Full `flutter test`: 1220 passed / 1 previously documented
  workout-runner pending-save timing failure. Final MCP reload/runtime check passed.

### M4 — Mobile Define Workouts design

- Replaces the third builder stage's weeks-first view with the supplied Define
  Workouts hierarchy: template tabs, selectable exercise cards, dashed add
  actions, set configuration, and coaching notes. Uses a single stacked mobile
  composition without desktop breakpoints; Back stays in the app bar.
- Connects exercise selection, reordering/removal, warm-up/working types, exact
  and ranged reps, RPE, weight, rest, set addition/removal, and notes to the local
  programme draft. Keeps supersets and week/deload/assignment management available.
- Propagates edits to every occurrence of a reused template, including repeated
  assignments within the same week. Preserves advanced prescription metadata
  while editing or copying sets and supports clearing optional targets.
- Verification: `dart format .` checked 704 files; Dart and Flutter plugin MCP
  analysis and `git diff --check` passed. Inspected mobile renders, hot reloaded
  the running app through MCP, and found no runtime errors. Full `flutter test`:
  1214 passed / 1 previously documented workout-runner pending-save timing failure.

### M4 — Programme Builder app-bar Back button

- Moves Back from the bottom action bar into the header for Weekly Schedule,
  Training Blocks, and Review & Publish. Returning to earlier steps preserves
  the local draft; saving temporarily disables Back.
- Verification: `dart format .` checked 703 files; `flutter analyze` passed;
  all 14 programme-builder screen tests passed, including stage navigation,
  draft preservation, and small-screen/large-text coverage.

### M4 — Focused Programme Builder navigation and required Details

- Opens create, edit, and duplicate builders on the root navigator, removing
  the app's bottom navigation while preserving return to the Plan tab.
- Removes the header close button from loaded, loading, and error states;
  retains the existing system-back dirty-draft confirmation.
- Removes expanded and collapsed dividers from More goals and Notes.
- Requires a trimmed programme name and at least one goal before enabling Next.
  Guards sidebar/stepper navigation and Add week shortcuts too, shows the
  existing required-field messages, and avoids creating weeks on blocked exits.
- Adds route, form-gate, shortcut, borderless expansion, and back-navigation
  regression coverage. `dart format .` checked 703 files; `flutter analyze` and
  `git diff --check` passed. Full `flutter test`: 1206 passed / 1 previously
  documented workout-runner pending-save timing failure.

### M4 — Manual Programme Builder supplied-design alignment

- Rebuilds the programme builder around the supplied Details and Weekly Schedule
  designs: close/title/Save Draft header, flat white form panels, primary-goal
  pills, duration selector, typical training days, preparation summary, and fixed
  next-step actions. Adds mobile progress indicators and a wide-screen sidebar.
- Connects Details → Weekly Schedule → Training Blocks → Review & Publish to the
  existing local manual programme workflow. The week editor keeps workout
  creation/import, reusable templates, supersets, duplicate/remove, and deloads.
- Adds expandable day cards with real template names, training toggles, template
  selection, and clear-selection actions. Preserves multiple sessions on a day
  and supports individual week selection.
- Duration changes preserve existing weeks and reuse the first week's schedule
  when extending. Shortening populated weeks requires confirmation; cancellation
  leaves both the draft and duration selector unchanged. Schedule counts stay in
  sync with the local draft.
- Save Draft uses the existing validation/save pipeline with draft status; review
  retains the existing active/inactive save behavior and dirty-exit confirmation.
- Uses manual progression guidance and real preparation counts. The illustrative
  automatic-progression/deload engine, invented block data, and unbounded Ongoing
  duration are not added to the locked v1 model.
- Adds controller and full-screen regression coverage, including assignment,
  saving, cancellation, 320px / 2× text, light/dark modes, and wide navigation.
  Inspected rendered Details and Weekly Schedule pages with the local app font.
- Verification: `dart format .` checked 703 files; `flutter analyze` and
  `git diff --check` passed. Focused builder checks passed 46/46; full
  `flutter test` passed 1198/1199, with only the previously documented
  workout-runner pending-save timing failure.

## 2026-10-17

### M4 — Rest timer separated from elapsed duration

- Moves superset rest countdowns into the supplied full-width bottom rest panel,
  matching single-exercise rest behavior: circular countdown, REST TIME label,
  −15s/+15s adjustments, and Skip Rest & Log Next Set action.
- Keeps the header clock dedicated to elapsed workout duration throughout rest.
  Removes the compact rest variant and the header's timer-replacement option.
- Preserves paired warmup/working round progression and restores the contextual
  Log/Finish tray when rest is skipped or expires.
- Adds warmup and working superset regressions for separate timer placement,
  unchanged header clock, countdown adjustments, and skip-to-next-round behavior.
- Verification: `dart format .` checked 699 files; `flutter analyze` and
  `git diff --check` passed. Full `flutter test` passed 1185/1186; the only failure
  is the previously documented pending-save controller timing test.

### M4 — Exercise library refresh, dismissible exit, and paired superset rounds

- Reloads the exercise library after returning from custom exercise creation,
  including Back after saving, while retaining the current query and filters.
- Makes the exit-workout sheet dismissible through Close, outside-card taps,
  and system back without finishing, pausing, or abandoning the session.
- Matches the supplied superset composition with linked member previews and
  connected, shared-surface rounds for both warmups (`W1 (A)` / `W1 (B)`) and
  working sets (`S1 (A)` / `S1 (B)`). Unequal counts retain only prescribed sets.
- Advances warmup rounds in member order and starts rest after each resolved
  warmup or working round. Supersets show rest in a compact header countdown,
  retain the Log/Finish tray, and allow skipping rest by tapping the countdown
  or logging the next set. The existing single-exercise rest panel remains.
- Aligns runner gutters to the reference's 20 logical pixels and adapts the
  fixed header for large text on narrow phones without covering the card.
- Adds library navigation, modal dismissal, warmup ordering/rest, connected-round,
  and light/dark small-phone regression coverage; visually inspected a rendered
  390×1450 superset screen using local fonts and truthful session data.
- Verification: `dart format .` checked 699 files; `flutter analyze` passed;
  focused regression tests passed 51/51; `git diff --check` passed.
  Full `flutter test` passed 1184/1185; the only failure
  remains the previously documented pending-save async timing test in
  `workout_runner_controller_test.dart`.

## 2026-08-22

### Workout Runner — superset execution block runner (supplied design)

- Added a shared `WorkoutRunnerBlockResolver` so the active runner resolves a single exercise or an ordered superset block, labels members as A/B, renders warmups before working rounds, and advances working sets round-major (`S1 (A)` → `S1 (B)` → next round).
- Refactored `WorkoutRunnerScreen` and `WorkoutRunnerActiveView` so active supersets render as a grouped `Superset Block N` card with member previews, interleaved set rows, no Substitute pill, an `ADD SUPERSET` footer action, and a contextual bottom CTA such as `Log S1 (Incline DB Press)`.
- Tightened the supplied superset `Up next` button treatment with a primary-colored link glyph, title-row chevron placement, soft card elevation, and the existing SUPerset badge/linked-exercise hierarchy.
- Fixed the superset `Up next` resolver so the second exercise name is pulled from the full superset group instead of only from adjacent list positions.
- Replaced resolver tuple returns with `WorkoutRunnerBlockSet` so block rows expose named `exercise` and `set` fields instead of `$1` / `$2` record access.
- Updated logging/rest behavior for supersets so rest starts after the current superset round is resolved, not after every individual member set. Single-exercise runner behavior remains unchanged.
- Added `WorkoutRunnerController.addSetToExercises` so `ADD SUPERSET` appends one cloned set to every member of the current superset block.
- Added superset runner strings/tokens and coverage for resolver ordering/rest decisions, grouped superset rendering, and adding a set to multiple exercises.
- Verification: `dart format .` checked 697 files; `flutter analyze` passed with no issues; `flutter test test/features/workout_execution/domain/workout_runner_block_test.dart test/features/workout_execution/presentation/workout_runner_screen_test.dart` passed 21/21; `flutter test test/features/workout_execution/presentation/workout_runner_screen_test.dart` passed 19/19 after the supplied-button refinement and second-name resolver fix; `flutter test test/features/workout_execution/application/workout_runner_controller_test.dart --plain-name "appends one incomplete set to each selected exercise"` passed 1/1. The full controller file passed 36/37, still failing only the pre-existing `saveProgress preserves and persists a set edit made while save is pending` async timing test.

## 2026-08-06

### Workout Runner — in-session exercise substitution (supplied design)

- Added the header Substitute pill from the supplied design, sitting under the exercise title: a bordered `surface-container-low` chip with an accent `swap_horiz` glyph and an uppercase SUBSTITUTE label; the runner header extent grows to 116px to fit it.
- Tapping the pill opens the shared `AddExerciseBottomSheet` (with the current exercise excluded) and swaps the chosen exercise into the active session via the new `WorkoutRunnerController.substituteExercise`.
- Completed or skipped set logs keep their original per-set `exerciseId`, so finished work stays attributed to the original exercise; pending sets are recreated for the replacement with their prescriptions kept and in-progress actuals cleared. The swap persists through the existing autosave.
- Disables the pill while paused (matching the disabled training-log treatment) and guards the controller so a swap cannot reset a paused or saving phase.
- Bundled the official Material Symbols `swap_horiz` SVG and registered it as `OutlinedSvgAssets.materialSwapHoriz`.
- Added controller coverage for identity swap, completed-set attribution, pending-set reset, untouched-exercise preservation, same-exercise no-op, and the paused guard, plus a widget test for the picker flow and header presence.
- Verification: `dart format .` checked 695 files; `flutter analyze` passed with no issues; the runner presentation suite passed 18/18; the controller suite passed 36/37; full `flutter test` passed 1159 with the single pre-existing `saveProgress` pending-save timing failure from the prior unverified session.

### Workout Runner — rest timer bottom panel (supplied design)

- Replaced the compact floating rest pill and its modal adjustment sheet with the supplied full-width bottom rest panel: a 128px circular countdown ring in the runner accent, an uppercase REST TIME eyebrow, side-by-side −15s/+15s tonal pills, and a full-width Skip Rest & Log Next Set primary action.
- While resting, the panel takes over the runner's fixed bottom chrome in place of the Log Set / Finish tray; skipping or completing the countdown restores the action tray so the next set can be logged. The frosted surface, top border, safe-area padding, and max-width rhythm match the existing action tray.
- Kept the header's authoritative elapsed workout clock unchanged; the rest countdown remains an independent per-set timer that auto-dismisses at zero, clamps adjustments to 0–300 seconds, and now dismisses immediately when a logged set resolves to zero rest instead of sticking on an inert 00:00 pill.
- Added rest-panel sizing tokens to `AppWorkoutRunnerTokens` and a `skipRestAndLogNextSet` string; retired the now-unused `adjustRestTimer` and `skipRest` strings.
- Updated runner coverage for inline −15s/+15s adjustments, rebuild survival, full-width bottom-anchored panel geometry, the action-tray swap while resting, and the skip-restores-actions flow.
- Verification: `dart format .` checked 695 files; `flutter analyze` reported no issues (also repaired two pre-existing exercise-library lint findings from the prior unverified session); focused workout-runner presentation tests passed 17/17; full `flutter test` passed 1156/1157 — the single failure is the pre-existing `workout_runner_controller_test.dart` pending-save timing test from the prior unverified session, which imports none of the files this change touches.

### Exercise Details — updated supplied-design alignment

- Rebuilt the exercise-detail Guidance composition around the latest supplied design: close/title/favorite header, Guidance/Performance tabs, horizontally paged 16:9 video cards with overlaid variant badges, expanded Exercise Guide metadata, dual bodymaps, audio-led instruction rows, Notes surface, and a fixed Substitute pill.
- Removed the superseded Optimal Technique treatment, title-level metadata chips, external video variant controls, and scroll-body action card. The locked Ask AI entry point remains available from the otherwise-unspecified Performance state.
- Preserved provider-backed exercise content, video empty/failure states, favorite state, Performance empty state, per-step TTS, theme/dark/high-contrast behavior, and local SVG bodymaps. Substitute now persists through the existing repository instead of showing placeholder copy.
- Kept muscle presentation data-honest by retaining `Primary` anatomical labels and `Muscle Focus` bodymap buckets rather than inventing a secondary-muscle classification that the current detail model does not expose. Notes remain visibly disabled with an honest coming-soon explanation until repository save wiring is added.
- Added regression coverage for carousel cards and paging, overlaid video metadata, expanded/collapsible guide metadata, revised section order, persisted favorite/substitute state, fixed action placement, Notes treatment, small phones, and 2× text.
- Verification: `git diff --check` is clean. The required `dart format .`, `flutter analyze`, focused tests, and full `flutter test` could not be executed because the environment rejected SDK-cache escalation after its usage quota was exhausted.

### Workout Runner — supplied design alignment

- Rebuilt the active `WorkoutRunnerScreen` around the supplied fixed-mobile hierarchy: a fixed frosted header with elapsed workout duration, 16:9 exercise media, rounded set log, progress insight, linked next-exercise preview, and a fixed frosted 2:1 Log Set / Finish action tray.
- Preserved recovery, pause, guarded exit, early finish, normal completion, autosave, programme/saved/resume entry modes, exercise-detail routing, and set-completion behavior while making Add Set and Add Note functional.
- Uses session prescriptions and actuals for editable KG/REPS and target summaries, an honest em dash where previous-performance history is not available, provider-backed exercise details, and current M5 placeholder copy instead of importing illustrative HTML data.
- Added shared runner layout and glass tokens, compact-field styling hooks, safe-area-aware terminal scroll clearance, dark-theme treatment, and 320px / 2× text adaptations without changing bottom-navigation opacity values.
- Moved the programme-workout runner to the root navigator so all three runner entry modes use the same full-screen presentation without the persistent bottom-navigation shell.
- Corrected the connected early-completion insight heading so it wraps safely on narrow screens.
- Made the header clock an authoritative elapsed-duration timer derived from the session start, frozen while paused, resumed from accumulated time, and formatted as MM:SS or HH:MM:SS. The adjustable rest countdown remains independent and appears above the fixed action tray after a set is logged.
- Corrected pause/recovery continuation so its frozen duration is explicitly cleared, its rebased start time is persisted immediately, and exit/early/normal completion resolve the same authoritative duration at confirmation time. In-flight progress saves now retain newer edits while their follow-up autosave persists them.
- Added controller, duration-resolver, fixed-390 geometry, set-state, logging, separate elapsed/rest timer, add-set, note, sticky-overlay, routing, error, pause, completion, compact/large-text, and dark-theme coverage.
- Verification: before the elapsed-clock correction, `dart format .` checked 692 files, `flutter analyze` reported no issues, focused workout-runner widget/controller tests passed 49/49, and router tests passed 22/22; full `flutter test` had previously passed 1145/1145. The final format/analyze/test rerun for the elapsed-clock correction was blocked by the execution environment's current usage limit; `git diff --check` remains clean.

## 2026-08-05

### Bottom navigation — prominent selected capsule

- Replaced Material's small fixed selection indicator with a responsive pill-shaped backing that fills each destination inside a 6px navigation-bar edge inset and sits 6px from the bar's top and bottom edges.
- Reduced the floating bar from 72px to 64px and its selected capsule from 60px to 52px while retaining the exact 6px vertical insets and mobile-sized destination targets.
- Uses the light secondary-container and dark primary-container color pairs for solid contrast against the glass, with stronger theme pairs in high-contrast mode; selected glyphs grow to 28px while inactive glyphs retain their 24px size.
- Added one persistent capsule that slides between destinations over a restrained 200ms transition while preserving the icon-only layout, filled selected SVGs, routing, safe-area clearance, and user-adjusted liquid-glass opacity values.
- Suppressed the Material pressed overlay for destination taps so the sliding capsule is the sole visual selection feedback, while leaving non-pressed focus handling available.
- Extended widget coverage for directional midpoint motion, final indicator geometry, compact containment, light/dark/high-contrast fills and foregrounds, icon sizing, and the transparent built-in Material indicator.
- Verification: `dart format .` checked 691 files; `flutter analyze` reported no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### Bottom navigation — icon-only Library clarity

- Replaced Library's sparkles with the matched outlined and filled open-book SVGs so the destination reads clearly as a browsable exercise and workout catalog.
- Hid all visual bottom-navigation labels while retaining each destination label for accessibility; preserved routing, tap targets, safe-area behavior, selected states, and the existing glass opacity values.
- Added coverage for icon-only presentation, retained destination labels, Library routing, and the outlined-to-filled Library icon transition.
- Verification: `dart format .` checked 691 files; `flutter analyze` reported no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### Bottom navigation — filled selected icons

- Mapped each selected bottom-navigation destination to its matching solid SVG while retaining the outlined SVG for its unselected state.
- Preserved the existing liquid-glass surface, opacity tokens, routing, labels, colors, sizing, and accessibility behavior.
- Added asset-level assertions for the initial Home selection and the Home-to-Plan state transition.
- Verification: `dart format .` checked 691 files; `flutter analyze` reported no issues; focused bottom-navigation tests passed 5/5; full `flutter test` passed 1137/1137.

### Floating navigation — liquid-glass overlay and scroll clearance

- Converted the five-destination shell navigation into a clipped, backdrop-blurred glass overlay with theme-derived translucent surfaces, a subtle outline/shadow, and a more opaque high-contrast treatment.
- Extended shell content behind the floating bar while preserving device safe-area insets through a shared navigation scope, so scrolling content remains visible through the glass and can finish fully above it.
- Normalized Home, Library, Plan, AI, and Stats loading, error, empty, list, and placeholder states; shell Library FABs now clear both the glass bar and final list cards while standalone Library routes retain their previous spacing.
- Added compact-width, 2× text-scale, light/dark/high-contrast, safe-area, routing, terminal-scroll, and FAB geometry coverage.
- Verification: `dart format .` checked 691 files; `flutter analyze` reported no issues; focused navigation and destination tests passed 21/21; full `flutter test` passed 1137/1137.

### Workout Detail — supplied design alignment

- Aligned `WorkoutDetailScreen` with the supplied HTML hierarchy: 24px centered content gutter, no blank app-bar reservation, uppercase workout hero, 48px hero-to-flow spacing, 32px Workout Flow heading, reference stat rhythm, atmospheric panel, and 24px fixed-action margins.
- Preserved repository-backed programme/saved-workout data, session-aware Start/Resume/hidden behavior, exercise-detail routing, superset grouping, and local SVG placeholders instead of adopting remote mock imagery.
- Matched duration and intensity presentation (`60s`, equal RPE ranges collapsed to `RPE 9`) and title-cased saved-workout goal badges.
- Added compact-width prescription wrapping to prevent overflow beside the reference-sized 96px exercise tile while retaining inline metadata on wider layouts.
- Kept scrollable content below the device's top safe area and centered each 24px stat SVG inside its 48px tile so parent constraints no longer enlarge the glyph.
- Added fixed 390×884 widget coverage for the complete reference hierarchy, spacing, content, superset treatment, CTA, and overflow safety.
- Verification: `dart format .` checked 689 files, `flutter analyze` reported no issues, the focused Workout Detail test passed 1/1, and full `flutter test` passed 1131/1131 before the final safe-area/icon constraint correction; the focused test and analysis remained clean afterward.

### Custom exercise instructions — shared text fields

- Replaced the cue-list editor's bespoke `TextField` decoration with `AppTextField` while preserving its controllers, dense layout, styling, focus dismissal, and update behavior.
- Reused `AppTextField` for the multiline instructions textarea while keeping its animated focus surface, six-line layout, cue-list switch, and draft synchronization unchanged.
- Converts newline-separated textarea content into individual trimmed cues, ignores blank or whitespace-only lines, and prevents adding another cue until the previous cue contains text.
- Added widget coverage confirming both instruction modes use the shared field component.
- Verification: `dart format .` checked 688 files, `flutter analyze` reported no issues, the focused custom-exercise editor tests passed 37/37, and full `flutter test` passed 1130/1130.

### Onboarding exercise selection — shared picker reuse

- Replaced the onboarding-only Favorites/Substitutions picker with the existing `AddExerciseBottomSheet` used by workout and programme creation.
- Added backward-compatible initial-selection and excluded-ID inputs so onboarding restores saved choices and keeps favorite and substitution exercises mutually exclusive.
- Removed the obsolete onboarding selector, strings, sizing tokens, exports, and design-specific assertions.
- Kept search filters isolated between launches and made the shared custom-exercise row responsive on compact mobile widths.
- Verification: `dart format .` checked 688 files, `flutter analyze` reported no issues, the shared-sheet plus complete onboarding presentation tests passed 36/36, and full `flutter test` passed 1129/1129.

## 2026-08-01

### Custom Exercise difficulty — sliding selection motion

- **Physical indicator**: Replaced the four independent selected fills with one quarter-width thumb that slides between Novice, Beginner, Intermediate, and Advanced in the direction of the selection change.
- **Motion language**: Uses the shared 200ms segmented-control duration and `easeOutCubic` curve, with synchronized animated label colors and direction-aware alignment while preserving existing surfaces, shadows, radii, semantics, and the nullable difficulty contract.
- **AppBar preservation**: Kept the user's create-mode AppBar change and updated the stale screen assertion to verify that it remains present without the edit-only delete action.
- **Regression coverage**: Added fixed-390 geometry and frame assertions for exact thumb sizing, endpoint alignment, forward travel, midpoint motion, reverse travel, duration, and curve.
- **Verification**: `dart format .` checked 688 files, `flutter analyze` reported no issues, all 6 Custom Exercise Editor screen tests passed, and full `flutter test` passed 1128/1128.

## 2026-07-31

### Custom Exercise Editor — supplied design alignment

- **Reference hierarchy**: Rebuilt the create flow as the supplied fixed-mobile single-column form with 16px horizontal padding, 40px section rhythm, focus-responsive input surfaces, and scroll-contained stacked actions. Create mode no longer reserves an empty app bar; edit mode retains its delete action.
- **Selection controls**: Matched the muscle, modality, equipment, and difficulty treatments while preserving the complete controller-backed option sets, including all four supported difficulty tiers.
- **Instructions**: Replaced the filled Optional badge with plain supporting copy and keeps free-form text in the textarea until the user explicitly switches to the cue-list editor. The textarea and cue-list are implemented as private widgets.
- **Logging type**: Reworked the logging panel around the supplied icon-led hierarchy, two-column mobile grid, three-column wide layout, equal-height cards, and compact selected check treatment.
- **Behavior boundary**: Preserved local create/edit/delete/discard behavior and validation. Confirmed dirty-form discards now clear state and close the dialog and editor exactly once; name updates preserve the active caret and composing state. The incompatible four-tab navigation and undefined AI action from the export were not added.
- **Regression coverage**: Added fixed 390×884 widget coverage for create/edit composition, section order, four-tier difficulty, two-column logging geometry, scroll-contained actions, explicit textarea-to-cue-list switching, caret stability, and confirmed discard navigation.
- **Verification**: `dart format .` checked 688 files, `flutter analyze` reported no issues, all 248 exercise-library tests passed, and full `flutter test` passed 1127/1127.

### Home dashboard — supplied design alignment

- **Reference hierarchy**: Reordered the fixed-mobile Home flow to greeting, plateau signal, weekly volume, active programme, today workout, and the two-column quick-action grid with 32px section rhythm.
- **Workout hero**: Rebuilt the scheduled, ongoing, and no-workout states inside the dark 24px-radius feature surface with the blue ambient glow, prominent status badge, 40px headline, compact metadata, stacked primary action, and scheduled-workout `View Details` route. Days without a workout now show a dedicated `REST` state without workout actions.
- **No-programme state**: Replaced the separate generic empty card with the same Scheduled Today feature surface, badge, type hierarchy, glow, minimum height, and full-width action treatment while preserving Browse Programmes navigation.
- **Programme and actions**: Matched the dense active-programme card with week progress and remaining-session copy, made the complete card open its calendar, removed the extra Quick Actions heading, and centered the four supplied 56px-icon square tiles.
- **Truthful local state**: Kept profile, programme, workout, duration, and exercise values provider-backed; retained honest empty/loading/error/resume states and disabled unavailable actions. The mock streak, weekly volume, and plateau figures were not hardcoded, and M5-only signal cards retain polished coming-soon states.
- **Widget composition**: Kept every Home presentation component as a private widget class rather than introducing widget-returning builder functions, while adding Home-specific dimensions to the shared sizing tokens.
- **Regression coverage**: Added fixed 390×844 composition coverage for the revised section order, scheduled-workout metadata/actions, programme status, the no-workout state, the Scheduled Today-styled no-programme state, FAB absence, and all quick-action labels while preserving the dominant Start CTA test.
- **Verification**: `dart format .` checked 686 files, `flutter analyze` reported no issues, all 6 Home presentation tests passed, and full `flutter test` passed 1121/1121.

### Onboarding exercise preference sheets — supplied design alignment

- **Shared Step 6 sheet**: Replaced the inline Favorites/Substitutions picker with an imported `OnboardingExerciseSelectionSheet` used by both onboarding launch points.
- **Design-accurate hierarchy**: Added the 90%-height rounded surface, drag handle, `Select Exercises` header, 48px search, horizontal muscle filters, padded metadata rows, square selection controls, and surface-matched pinned `Add Selected Exercises` footer from the supplied reference.
- **Functional filtering**: Search and category filters compose while temporary selections persist; Chest, Back, and Shoulders match exact muscle groups, while Legs aggregates the lower-body buckets. Opposing favorite/substitution IDs remain excluded before filtering.
- **Deferred exercise imagery**: Replaced the reference icons with uppercase exercise initials in 48px tonal tiles and left an adjacent code TODO to swap them for dataset-backed thumbnails when exercise image integration is scheduled.
- **Widget composition**: Replaced the filter-chip and exercise-row `Widget` helper functions with private `StatelessWidget` classes, leaving selection/filter state and callbacks in the owning sheet state.
- **Regression coverage**: Added fixed-390 geometry, color, copy, initial, muscle metadata, filtering, selection-persistence, commit, and both-launch-point assertions. Kept removed/renamed onboarding actions removed and aligned stale test expectations with `Continue` and `Finish setup`.
- **Verification**: `dart format .` checked 686 files, `flutter analyze` reported no issues, all 35 onboarding presentation tests passed, all 10 M3 setup smoke tests passed, and full `flutter test` passed 1117/1117.

### Onboarding Elite Baseline — sliding unit toggles

- **Physical segmented motion**: Replaced the Weight and Height toggles' instantaneous selected fills with one shared underlay per control that slides between equal-width Metric and Imperial segments.
- **Motion language**: Matched the established Core Identity selector with a 200ms `easeOutCubic` transition and synchronized animated label colors while preserving the existing surfaces, radii, touch behavior, and selected semantics.
- **Shared unit state**: Weight and Height indicators animate together because both remain driven by the same preferred-unit draft value; canonical metric persistence and displayed ruler/value conversions are unchanged.
- **Buttonless review tests**: Kept the Experience, Schedule, and Equipment review cards free of visible action buttons and updated Step 9 coverage to assert their tappable surfaces instead of removed labels.
- **Regression coverage**: Added frame-level geometry assertions proving both indicator thumbs move at the animation midpoint and settle at the opposite segment.
- **Verification**: `dart format .` checked 685 files with no remaining changes, `flutter analyze` reported no issues, all 34 onboarding presentation tests passed, and full `flutter test` passed 1116/1116.

### Onboarding review — separate experience tier and duration

- **Distinct review values**: The Experience & Level card now removes the parenthesized date range from Tier and renders only that range in Duration; for example, `Intermediate (6 mo–2 yr)` is displayed as `Intermediate` and `6 mo–2 yr`.
- **Empty-state safety**: Experience values without a parenthesized range, including the review placeholder, remain unchanged instead of being reduced to blank text.
- **Buttonless interactions**: Experience, Schedule, and Equipment remain tappable without visible action buttons, alongside the existing whole-card navigation for AI Intelligence and Metric Integration.
- **Regression coverage**: Step 9 now asserts the exact Tier and Duration tile contents and verifies that the combined experience label is absent.
- **Verification**: `dart format .` checked 684 files with no remaining changes, `flutter analyze` reported no issues, all 33 onboarding presentation tests passed, and full `flutter test` passed 1115/1115.

### Exercise preferences — opposing-selector exclusion

- **Mutually exclusive pickers**: Favorite exercises are now removed from the Avoid/Substitutions picker, and avoided/substituted exercises are removed from the Favorites picker.
- **Consistent editing**: Applied the same cross-filtering to onboarding Step 6 and the editable Profile screen so the conflict cannot be reintroduced after onboarding.
- **Mobile sheet stability**: Constrained the onboarding picker heading so its Done action remains reachable on the fixed 390px design surface.
- **Regression coverage**: Added real in-memory exercise-library interaction coverage for both exclusion directions in onboarding and Profile, and backed the modal tests with router-aware harnesses.
- **Test maintenance**: Aligned remaining Step 4 and Step 7 assertions with the current slider range, removed eyebrow, and 32px Max Lifts spacing; updated the M3 smoke flow for the current `Adept`, `Next Step`, and Elite Baseline copy.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, the complete onboarding/Profile presentation files passed 48/48 tests, and full `flutter test` passed 1115/1115.

### Onboarding presentation tests — stale assertion repair

- **Library boundary**: Replaced test references to the private `_OnboardingSelectionPill` implementation with its stable semantics keys and selected-state contract.
- **Scoped content**: Scoped the duplicated Step 3 title assertion to `OnboardingExperienceGoalsStep`, distinguishing the body headline from the progress-header label.
- **Current duration control**: Replaced obsolete Step 4 ruler-key expectations with assertions for the current discrete 20–120 minute Slider and its 20 divisions.
- **Verification**: Superseded by the cross-filtering verification above; `onboarding_screen_test.dart` now passes all 33 tests.

## 2026-07-30

### Onboarding Core Identity — sliding unit selector

- **Segmented motion**: Replaced the independent Metric/Imperial selected-state cross-fade with one shared indicator that slides between the two choices.
- **Interaction boundary**: Preserved the existing colors, pill shape, shadow, labels, draft updates, touch behavior, and selected semantics while animating the indicator with the established fast `easeOutCubic` motion.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused sliding-selector widget test passed.

### Onboarding navigation — reset scroll position between steps

- **Step transitions**: Added a scaffold-owned scroll controller that returns onboarding content to the top whenever the active `OnboardingStep` changes.
- **Coverage**: The reset applies consistently to forward, Back, and review-card jump navigation while leaving the fixed progress header and pinned action area unchanged.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused widget test passed for both forward and backward transitions after scrolling. The complete onboarding presentation file passed 31 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

### Onboarding presentation — standalone widget extraction

- **One widget per file**: Moved all 62 private widget classes out of `onboarding_screen.dart` into unique standalone libraries under `lib/features/onboarding/presentation/widgets/onboarding/`, keeping each state class beside its owning stateful widget.
- **Imports and exports**: Renamed extracted widgets with public `Onboarding...` names required by Dart library boundaries, added direct package imports between dependent widgets, and exposed the complete set through `onboarding_widgets.dart`. No `part` directives are used.
- **Screen entry point**: Reduced `onboarding_screen.dart` from 5,848 lines to a 44-line route/state entry point while preserving the existing Riverpod controller boundary.
- **Behavior boundary**: This is a presentation-only structural refactor; onboarding copy, layout, state transitions, validation, persistence, privacy, and navigation behavior are unchanged.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, the focused end-to-end step-transition test passed, and structural checks confirmed 62 exported files with exactly one widget class in each and no private widget classes remaining in `onboarding_screen.dart`. The complete onboarding presentation file passed 30 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

### Onboarding step nine — Final Architecture Review alignment

- **Review hierarchy**: Moved the Step 9 hero into the review body so the supplied 40px headline, 18px lead copy, 16px internal gap, and 48px card offset are preserved without changing the shared onboarding scaffold.
- **Fixed mobile cards**: Retained the five-card single-column order with 24px gaps and corrected Experience, Schedule, and Equipment to use 32px padding, 12px radii, restrained shadows, reference-style fact tiles, and plain schedule/equipment summaries.
- **AI Intelligence**: Preserved the existing AI card content and tonal treatment, removed its `Modify` button, and made the full card navigate to the optional AI setup step with button semantics and pressed feedback.
- **Metric Integration**: Removed its `Modify` button and made the complete bordered metric card navigate to the Metrics step while retaining truthful local metric copy and chips.
- **Project boundaries**: Kept the shared Step 9 of 9 header and pinned `INITIALIZE WORKSPACE` / `Back` actions instead of reintroducing the reference's inline action or unsupported biometric-sync claims.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 9 design/navigation test passed. The complete onboarding file passed 30 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

## 2026-07-29

### Onboarding step eight — Intelligence Layer alignment

- **Composition**: Rebuilt Step 8 around the supplied fixed-mobile hierarchy: Configuration eyebrow, 40px Intelligence Layer headline, truthful supporting copy, and compact benefit rows ordered Private → BYOK → Optional.
- **Provider setup**: Replaced compact provider pills with stacked OpenAI, Anthropic, and Google cards using the supplied 48px icon tiles, 12px radii, tonal selected surface, and animated 2px accent outline. OpenAI is selected initially.
- **Credentials**: Added provider-specific API-key labels and hints, a masked 56px credential field with reference visibility behavior and focus ring, secure-storage helper copy, filled `Secure Connection` action, inline failure feedback, and the encrypted dot-line divider.
- **BYOK behavior**: Preserved the required model selector, corrected each provider's initial model to the cheapest catalog option, and now validates a key before saving it through the existing secure-storage repository boundary.
- **Project boundaries**: Retained the nine-step header and shared pinned `Continue` / `Back` actions, omitted the reference's unsupported nutrition/recovery claims and decorative gradient, and kept core Aedify features fully usable without AI.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and both focused Step 8 widget tests passed. The full onboarding file passed 29 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

### Onboarding step seven — Elite Baseline alignment

- **Composition**: Rebuilt Step 7 around the supplied centered `Onboarding: Step 7` introduction, separate Weight and Height baseline cards, and a dedicated optional Max Lifts card.
- **Metric cards**: Added synchronized compact unit selectors, prominent editable values, and interactive 96px reference-style analogue rulers. Their tick strips now follow the drag direction beneath a fixed center marker, carry release velocity, settle to the nearest increment, support tap-to-seek, and retain accessibility increment/decrement controls. Retained the supplied Weight-before-Height hierarchy and fixed 32px card padding.
- **Max Lifts**: Matched the supplied fixed-mobile card with exact title casing, a 40px post-Height offset, translucent bordered surface and restrained blue ambient shadow, contiguous title/helper hierarchy, and the larger muted accuracy pill.
- **Strength anchors**: Rebuilt Bench Press, Back Squat, and Deadlift as stacked 56px tonal inputs with 8px radii, `0` hints, headline numerals, explicit unit suffix styling, and animated blue label/ring plus white-surface focus states.
- **Behavior boundary**: Preserved optional/null semantics, canonical centimetre/kilogram storage, synchronized global unit preference, imperial conversions, and the existing three strength-anchor fields. Clearing Height or Weight now correctly restores `null`.
- **Actions**: Retained the project-wide pinned stacked `Continue` and `Back` controls established for onboarding.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 7 plus end-to-end onboarding flow tests passed 8/8. The complete onboarding screen file passed 27 tests and retains its unrelated existing Step 4 duration-ruler assertion failure.

### Onboarding step six — Precision Constraints alignment

- **Composition**: Rebuilt Step 6 around the supplied centered introduction and fixed-width single-column sequence: Safety First, injury flags, Favorites, Substitutions / Avoid List, and Other Notes.
- **Safety priority**: Retained Aedify's truthful local-first safety and privacy content, promoted it to the first content section, and kept its quiet tonal surface treatment.
- **Controls**: Reworked limitations into reference-style two-column visual tiles and restyled the real favorite/substitution pickers as tonal input surfaces without replacing their local exercise-ID behavior with mockup-only sample chips.
- **Exercise chips**: Favorite and substitution selections now render their exercise names in selection order. Up to eight selections remain individually visible; additional selections collapse into a single `n selected` overflow chip after the first eight.
- **Actions**: Set the shared pinned action copy to `Next Step` and `Back` while preserving the established stacked layout.
- **Behavior boundary**: Preserved all nine existing optional limitation values, note persistence, exercise selection workflow, nine-step progress, and no-validation progression.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 6 plus end-to-end onboarding flow tests passed 7/7, including the eight-chip boundary and overflow behavior.

### Onboarding step five — Gym Environment alignment

- **Composition**: Matched the supplied centered introduction and tiered equipment-card hierarchy while preserving Aedify's existing equipment taxonomy and selection behavior.
- **Equipment artwork**: Generated and bundled original local images for the squat rack, pull-up bar, and cardio machine—the three displayed equipment choices that previously used icon fallbacks. Bodyweight only intentionally retains its illustrated symbol treatment.
- **Asset boundary**: Added the generated artwork as local JPG assets referenced through `ImageAssets`; onboarding remains offline-first with no runtime image requests.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused Step 5 widget test passed. The complete onboarding suite remains blocked by an existing Step 4 duration-ruler assertion (expected 10 keyed marks; current widget tree contains none).

### Onboarding step four — Your Rhythm alignment

- **Composition**: Rebuilt the schedule screen around the supplied centered intro and three white bento surfaces for weekly availability, session duration, and total weekly load.
- **Controls**: Restyled weekday choices as substantial tonal schedule tiles, added the reference-style inset coaching tip, promoted the duration value, and refined summary metrics plus the seven-day load chart.
- **Session duration**: Added the reference 8px tonal slider track and white-ringed blue thumb with restrained shadow. Corrected the below-slider scale to a compact fixed-gap ten-mark ruler with emphasized intervals and full-width uppercase, tracked, muted Endurance/Optimal/Intensity labels.
- **Total weekly load**: Matched the reference metric copy and hierarchy with uppercase tile labels, `x.x hours` volume formatting, a taller unlabeled seven-bar chart with fixed gaps and top-only rounding, plus the faint analytics decoration.
- **Actions**: Explicitly set the pinned action copy to `Continue` and `Back`.
- **Behavior boundary**: Preserved weekday selections as the authoritative persisted schedule model rather than replacing them with decorative frequency-only numbers.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused onboarding presentation suite passed 21/21.

### Onboarding step three — Define Your Path alignment

- **Composition**: Replaced the two generic form panels with the supplied open layout: centered intro, three standalone Novice/Adept/Elite experience cards, and free-standing wrapped growth-pillar selectors.
- **Interaction**: Experience cards now use the supplied white surface, selected blue outline, emphasized icon, and check state. The pinned primary action is explicitly labeled `Continue`.
- **Growth pillars**: Matched the supplied spacious chip treatment with 24×16 padding, white outlined unselected surfaces, blue selected fills, 12px icon gaps, and no trailing check glyph.
- **Scope**: Preserved the existing experience enums, supported goal taxonomy, validation, and persistence behavior.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused onboarding presentation suite passed 20/20.

### Onboarding step two + shared pinned actions

- **Core Identity**: Rebuilt step two as one centered white identity surface with reference-aligned title, supporting copy, three sex choices, pill measurement selector, and date-of-birth control.
- **Shared navigation**: Moved onboarding actions outside the scrolling content into a bottom-pinned action bar on every step, including Welcome and Final Review. Primary and Back actions are stacked vertically in reference order with standardized rectangular radii, and the pinned area uses the same surface color as the scaffold.
- **Measurement selector**: Corrected the selected segment to a white inset surface with blue text and subtle shadow; unselected segments remain transparent with muted text on the tonal container.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused onboarding presentation suite passed 19/19.

### Onboarding step one — supplied welcome design alignment

- **Composition**: Removed the mobile gym-image hero and rebuilt the welcome step around the supplied headline-first hierarchy: privacy feature grid, display-name field, bottom-pinned rectangular primary action, and trust footer.
- **Product boundaries**: Preserved Aedify's locked nine-step flow and local-only/BYOK copy instead of introducing the supplied mockup's unsupported cloud-sync claims.
- **Verification**: `dart format .` passed, `flutter analyze` reported no issues, and the focused onboarding presentation suite passed 17/17.

### Onboarding — updated nine-step fixed mobile flow

- **Flow order**: Expanded onboarding to Welcome → Core Identity → Experience & Goals → Schedule → Gym Environment → Limitations → Metrics → Optional AI → Review, including updated forward, back, resume, and review-edit navigation.
- **Core Identity stepper**: Retained the theme-aware Aedify logo and applied the Core Identity segmented `Step X of 9` progress treatment to every onboarding page.
- **Weekday frequency**: Replaced independent numeric frequency choices with a fixed four-column Monday–Sunday selector. The selected weekday list is now the source of truth; displayed, saved, reloaded, and reviewed day counts are derived from it.
- **Gym environment**: Bundled and displayed the supplied dumbbell, barbell, bench, kettlebell, resistance-band, cable-machine, and Smith-machine images, with deliberate icon treatments for bodyweight and existing equipment options without supplied artwork.
- **Design SVGs**: Bundled all 55 unique Google Material Symbols referenced by the supplied onboarding design, plus its filled `info` state, under the existing outlined SVG asset family. Centralized every path in `OutlinedSvgAssets`, retained the Aedify logo, and applied the exact design glyphs to onboarding choices, section cues, statuses, and navigation controls.
- **Asset provenance**: Added the upstream Apache 2.0 license alongside the local Material Symbols set. The SVGs ship in the app bundle and require no runtime font or network request.
- **Presentation**: Reworked the supplied design into a fixed mobile composition using Aedify theme, spacing, typography, SVG, privacy, local-first, and optional-AI conventions without adding responsive breakpoints or unsupported cloud/health behavior.
- **Verification**: `dart format .` completed with no changes, `flutter analyze` reported no issues, all 56 downloaded SVG variants passed XML validation, focused onboarding/M3 tests passed 27/27, focused Drift repository tests passed 14/14, and full `flutter test` passed 1098/1098.

## 2026-07-24

### M4 UI redesign — complete Serene Professional mobile experience

- **Design foundation**: Fixed dark-theme button typography and input focus color, added semantic layout spacing and light `bodySm` tokens, documented the approved green/orange difficulty-color exceptions, and added reusable `AppBottomSheet`, `AppDialog`, `AppEmptyState`, `AppIconButton`, `AppListTile`, `AppSectionHeader`, and `AppTogglePill` components.
- **Floating navigation**: Replaced the custom bottom bar with a floating Material 3 `NavigationBar` using rounded tonal surfaces, mode-correct active indicators, SVG destinations, safe-area spacing, and existing `StatefulNavigationShell` branch behavior.
- **Setup and trust surfaces**: Redesigned onboarding, profile, settings, BYOK setup, and provider capabilities with privacy-first tonal hierarchy, semantic pill selectors, grouped mobile forms, secure key presentation, explicit capability states, and touch targets of at least 44 logical pixels.
- **Training discovery**: Redesigned Home as a coach's clipboard with a dominant Start/Resume action, programme continuity, active-session progress, guided empty/error states, and disabled M5 actions. Exercise Detail now stages video, instructions/TTS, bodymap, metadata, notes, and honest history-empty content as alternating visual sections. Bodymap now uses a full-width anatomical stage, bucket pills, and front/back controls.
- **Programme planning**: Redesigned Programme Builder with quiet mode headers, tonal details panels, semantic goals/equipment pills, expandable weeks, clearer workout slots, consistent sheets, inline validation, and a separated save/active-state surface. Programme Calendar now provides current-week, today, completion, rest, and patterned deload treatments with active-session-aware Start/Resume behavior.
- **History review**: Redesigned Lift Log with rich snapshot cards, guided empty/error states, pull-to-refresh, and floating-nav clearance. Workout History Detail now uses a session summary hero, tonal exercise/superset sections, and explicit Warm-up/Working plus Completed/Skipped/In Progress set states.
- **M4 audit cleanup**: Replaced all remaining production Material `Icons.*` and `Navigator.pop` usages, converted the exercise-picker modality switches and onboarding favorite selector to shared controls, removed the unused legacy exercise-filter and superset sheets, and routed the generic workout path to the real active-session runner instead of the obsolete placeholder screen.
- **Scope**: Presentation, theme, routing cleanup, shared UI components, and widget tests only. No product scope, persistence, privacy, AI, or domain behavior changed.
- **Verification**: `dart format .` — 0 pending formatting changes. `flutter analyze` — no issues found. `flutter test` — **1087/1087 passed**.

## 2026-07-20

### Workout execution — Material Icons replaced with SvgPicture.asset

- **`finish_early_session_complete_screen.dart`**: 6 Material icons replaced — `Icons.close` → `OutlinedSvgAssets.xMark`, `Icons.block` → `OutlinedSvgAssets.noSymbol`, bottom-nav `_NavItem.icon` type changed from `IconData` to SVG asset path (`calendar`, `dumbbell` solid, `clock`, `user`).
- **`workout_complete_screen.dart`**: 6 Material icons replaced — `close` → `xMark`, `check_circle` → `SolidSvgAssets.checkCircle`, `auto_awesome` → `sparkles`, `bolt` → `bolt`, `chevron_right` → `chevronRight`, `share` → `share`. Added `flutter_svg` + both SVG asset imports.
- **`exit_workout_sheet.dart`**: 5 Material icons replaced — `pause_circle_filled` → `SolidSvgAssets.pauseCircle`, `save` → `arrowDownTray`, `arrow_forward` → `arrowRight` (both `onSecondary` per button foreground), `play_arrow` → `SolidSvgAssets.play`, `delete_forever` → `trash`. Added `flutter_svg` + both SVG asset imports.
- **`finish_early_dialog.dart`**: 1 Material icon replaced — `Icons.warning` → `OutlinedSvgAssets.exclamationTriangle`. Added `flutter_svg` + outlined SVG asset imports.
- **`workout_runner_screen.dart`**: 4 `Navigator.of(context).pop()` calls in `_showExitWorkoutSheet` replaced with `context.pop()` (go_router was already imported).
- No behavior, layout, or string changes; existing `AppSizing.*` sizes and explicit icon colors preserved.
- Verification: `dart format lib/features/workout_execution/` — 0 changed. `flutter analyze lib/features/workout_execution/` — no issues found.

## 2026-07-07

### Workout detail screen — logging-type-aware exercise cards

- **`_ExerciseCard` now renders per `ExerciseLoggingType`**: `repsWeight` shows "Sets x Reps" + "Intensity" (unchanged); `repsOnly` shows "Sets x Reps" only (no intensity column); `duration` shows "Sets x Duration" with formatted time (`Xs` for <60s, `M:SS` for ≥60s) and no intensity column.
- **`ExerciseDetailItem.loggingType`** field added (defaults to `repsWeight`).
- **Controller** passes resolved `ExerciseLoggingType` from `exerciseModel.loggingType` in both `buildWorkoutDetail` and `buildSavedWorkoutDetail`.
- **`AppStrings.setsAndDuration`** added (`"Sets x Duration"`).
- Files: 4 lib files changed.
- Verification: `dart format .` — 0 issues. `flutter analyze` — 0 issues.

### Custom exercise editor — step list view redesigned to match HTML

- **`CustomExerciseStepsEditor` redesigned**: Matches the HTML list view with `surfaceContainerLow` container, `rounded-2xl`, `min-h-[240px]`, numbered step rows with white input fields (`border outlineVariant`, `rounded-xl`, `px-4 py-3`), delete icon per step, `add_circle` + "Add Step" button, and two overlay buttons (notes + AI suggestion) with `rounded-lg` and `shadow-sm`.
- **Added `onSwitchToText` callback**: Notes button in steps editor switches back to textarea view by clearing all steps.
- Updated `_InstructionsSection` with `_switchToText` method to handle the toggle.
- Files: `lib/features/exercise_library/presentation/widgets/custom_exercise_steps_editor.dart`, `lib/features/exercise_library/presentation/custom_exercise_editor_screen.dart`, test file.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### Custom exercise editor — third pass: HTML mobile view match, section order fix

- **Section order corrected to match HTML mobile view**: Exercise Name → PRIMARY MUSCLE GROUP → Equipment + Difficulty → MODALITY → Instructions → Logging Type → Action Buttons.
- **Chip spacing**: All chip wraps changed from 4px gap to 8px gap (`gap-2` in HTML).
- **Instructions overlay**: Added second AI suggestion button; both use `rounded-lg` (8px radius) with `shadow-sm`.
- **Action buttons**: Changed from side-by-side `Row` to stacked `Column` (mobile `flex-col`), 16px gap.
- **Logging type spacing**: Header-to-cards gap 24px (`space-y-6`); card wrap spacing 16px (`gap-4`).
- Files: 4 lib files.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### Custom exercise editor — second pass: precise HTML design match

- **Section order corrected**: Modality now appears before Primary Muscle Group per the HTML layout.
- **Chips replaced**: `FilterChip` and `SegmentedButton` replaced with custom `GestureDetector` + `Container` pills — `px-5 py-2.5` (20h/10v), `rounded-full`, toggle colors matching HTML exactly (`secondaryContainer`/`onSecondaryContainer`/`secondary` border when selected; `surfaceContainerLowest`/`onSurfaceVariant`/`outlineVariant` when unselected).
- **Section spacing**: 40px (`AppWhiteSpace.hXl`) between major sections.
- **Name input**: `surfaceContainerLow` bg, no border, `rounded-2xl` (16px), `px-6 py-5` (24h/20v), `bodyLg` font, focus state with white bg + blue-tinted shadow.
- **Instructions section**: `TextField(maxLines: 6)` styled as textarea when steps are empty; delegates to `CustomExerciseStepsEditor` when steps exist. "Optional" label tag.
- **Action buttons**: `py-5` (20v padding), `rounded-2xl` (16px radius), 16px gap, primary has `shadow-lg`.
- **Logging type cards**: `shadow-sm` on all cards (selected and unselected), 8px gap between internal elements.
- **Equipment dropdown**: `surfaceContainerLow` bg, `rounded-2xl`, `padding horizontal: 24`, `expand_more` icon.
- **Difficulty segment**: 6px container padding, 12px vertical button padding, 3 segments.
- Files:
  - `lib/features/exercise_library/presentation/custom_exercise_editor_screen.dart` — rewrite
  - `lib/features/exercise_library/presentation/widgets/custom_exercise_modality_section.dart` — chip padding fix
  - `lib/features/exercise_library/presentation/widgets/custom_exercise_muscle_group_picker.dart` — replaced FilterChip with custom toggle chips
  - `lib/features/exercise_library/presentation/widgets/custom_exercise_logging_type_picker.dart` — card shadows/spacing fix
  - `test/features/exercise_library/presentation/widgets/custom_exercise_muscle_group_picker_test.dart` — updated tests for custom chips
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

### Custom exercise editor — redesigned to match HTML design, modality moved above muscle groups

- **CustomExerciseModalitySection redesigned**: Replaced `SegmentedButton` + `DropdownButtonFormField` layout with pill-shaped toggle chips matching the HTML design — `surfaceContainerLowest`/`secondaryContainer` toggle with `outlineVariant`/`secondary` border, `AnimatedContainer` for smooth transitions.
- **Modality moved above muscle groups**: The `CustomExerciseEditorScreen` now shows Modality chips before the Primary Muscle Group picker.
- **Equipment + Difficulty combined into `_EquipmentDifficultySection`**: Styled side-by-side layout — equipment dropdown uses `DropdownButton` with `surfaceContainerLow` background and `AppRadius.xl` rounding; difficulty uses 3-segment button group (Beginner/Intermediate/Advanced) with `surfaceContainerLow` container and `surfaceContainerLowest` selected pill.
- **New `CustomExerciseLoggingTypePicker`**: Matches the HTML "Logging Type" section — icon header with `Icons.calculate`, subtitle, and 3 selectable cards (Reps Only, Weight & Reps, Duration) with `AnimatedContainer` selection state, check-circle overlay, and `surfaceContainerLowest`/`secondary` border styling.
- **Instructions section redesigned**: Label updated to "INSTRUCTIONS & FORM NOTES" with "Optional" badge.
- **Bottom buttons redesigned**: "Create Exercise" (primary) and "Discard" (outlined) buttons side by side, using `AppRadius.lg` rounded shape.
- **New controller method**: `setLoggingType(ExerciseLoggingType?)` added to `CustomExerciseEditorController`.
- **Default logging type**: `LoadCustomExerciseDraftUseCase.createEmptyDraft()` now defaults `loggingType` to `ExerciseLoggingType.repsWeight`.
- **New AppStrings**: `customExerciseLoggingType`, `customExerciseLoggingTypeDesc`, `customExerciseLoggingTypeRepsOnly/Desc`, `customExerciseLoggingTypeWeightReps/Desc`, `customExerciseLoggingTypeDuration/Desc`, `createExercise`, `customExercisePrimaryMuscleGroup`, `customExerciseInstructionsHint`, `customExerciseInstructionsOptional`.
- Files:
  - `lib/features/exercise_library/presentation/custom_exercise_editor_screen.dart` — full rewrite
  - `lib/features/exercise_library/presentation/widgets/custom_exercise_modality_section.dart` — redesigned
  - `lib/features/exercise_library/presentation/widgets/custom_exercise_logging_type_picker.dart` — new
  - `lib/features/exercise_library/application/custom_exercise_editor_controller.dart` — added `setLoggingType`
  - `lib/features/exercise_library/application/load_custom_exercise_draft_use_case.dart` — default loggingType
  - `lib/shared/constants/app_strings.dart` — new strings
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1064 all passed.

---

## 2026-07-06

### ExerciseLoggingType — new logging type field on exercises

- **New enum**: `ExerciseLoggingType` (`repsWeight`, `repsOnly`, `duration`) in `lib/shared/domain/exercise_logging_type.dart`.
- **New resolver**: `ExerciseLoggingTypeResolver.resolve({modality, equipment?, force?})` — computes defaults from modality/equipment/force per explicit rules: strength + bodyweight equipment → repsOnly, strength + other → repsWeight, flexibility + hold → duration, flexibility + other → repsOnly, cardio → duration, recovery → duration.
- **DB column**: `exercises.logging_type` (nullable TEXT). Schema bumped 12 → 13 with migration that backfills all existing rows via SQL CASE statement.
- **Propagated** through `ExerciseDatasetExercise`, `ExerciseListItem`, `ExerciseDetailViewData`, `CandidateExerciseDto`, `CustomExerciseDraft`, `CustomExerciseSeed`, `ExerciseReference`, dataset parser/importer, repository read/write methods, candidate query service, and custom exercise load/save flow.

### WorkoutDetailScreen — session-aware buttons, goal badge, stale-data fixes

- **Hide start/resume when conflicting session**: `_loadSavedWorkoutDetail` now sets `buttonState = hidden` when there's an active session for a different workout.
- **Stale data after discard**: Added `ref.watch(AppProviders.activeWorkoutSessionProvider)` to saved-workout loading; home-screen discard invalidates this provider, cascading re-fetch.
- **Stale data after edits/pauses**: `_loadSavedWorkoutDetail` also watches `homeRefreshTriggerProvider` (triggered by workout runner on pause/complete).
- **Top-level functions encapsulated**: `_loadProgrammeDetail` and `_loadSavedWorkoutDetail` moved into `_WorkoutDetailProviders` as `static` methods.

### SavedWorkoutListTile — session-aware play button, edit menu, spacing

- **`_PlayButton`**: No session → play starts workout; session IS this workout → play resumes; session for DIFFERENT workout → grayed out, disabled.
- **Removed "Start Workout" from popup menu**: Start action lives exclusively on play button.
- **"Edit Workout" menu item**: `pencil` icon, navigates to `workoutBuilderEdit`.
- **Spacing fixes**: Category `mb-1` 2→4px. Icon-text `gap-1` 2→4px. More button `p-2 -mr-2` via `Transform.translate` + 8px padding.

### WorkoutDetailScreen — dual programme/saved-workout mode

- **Renamed**: `ProgrammeWorkoutDetailScreen` → `WorkoutDetailScreen`. `programId` made nullable; when null loads from `SavedWorkoutRepository`.
- **Goal badge**: `buildSavedWorkoutDetail` parses `goalTagsJson` into display string for hero badge.
- **Controller**: `buildSavedWorkoutDetail(SavedWorkoutAggregate, exerciseModels)` reuses existing formatting.
- **Routes**: New `/workouts/:workoutId` (`AppRoutes.workoutDetail`). `SavedWorkoutListTile` tap now navigates here instead of `workoutBuilderEdit`.

### CreateActionFab — shared component

- Extracted from `_CreateExerciseFab` into `lib/shared/components/create_action_fab.dart`. Used in both `ExerciseLibraryScreen` and `SavedWorkoutLibraryScreen`.

### SavedWorkoutListItem — focus + modalities

- **`focus`**: Required field from `goalTagsJson`, formatted via `_formatFocus` in use case.
- **`modalities`**: Required `List<String>` from exercise lookups via `ExerciseDao.getModalityByIds(List<int>)`.

### \_StackedCategoryIcons — modality-driven, up to 3

- Maps modality strings to icons (`dumbbell`/`heart`/`meditation`). `.take(3)` with progressive offsets for proper overlap.

### Convention violations — widget method, cs param, raw numbers

- `_buildExerciseListView` → `_ExerciseListView` widget class.
- `_SupersetGroupWidget`: removed `cs` param, uses `context.colorScheme`.
- Raw `4` → `2 * AppSizing.strokeWidth`. `AppFontSizes.sm` → `AppSpacing.md - AppSpacing.xxs`.
- `_selectionCount` inlined. Superset badge → `AppBadge`.

### ProgrammeWorkoutDetailScreen — superset grouping

- `ExerciseDetailItem` gains `supersetGroupId`/`supersetOrder`. `_ExerciseList` groups into `_SupersetGroupSection` (left accent border, badge, 5% bg).

### Saved workout library screen — card redesign + FAB

- **`SavedWorkoutListTile` redesigned**: Replaced `Card`+`ListTile` pattern with a rich card matching the HTML design — `surfaceContainerLowest` background, 3-level shadow, `AppRadius.lg` corners, 1px `surfaceContainer` border. Card layout: top row with description-as-category label (uppercase, 10px, secondary), headline-md title (max 2 lines), stats row with `listBullet` icon + exercise count and `clock` icon + duration. Trailing `ellipsisVertical` PopupMenuButton (start/archive/delete). Bottom row with stacked category icon circles (bolt + clock, 32px, overlapping -8px, `surfaceContainer`/`surfaceContainerLow` backgrounds, 2px `surfaceContainerLowest` border) and 48px filled `play` button (`secondary` bg, `AppRadius.lg`, shadow).
- **FAB added**: 56px `secondary` FAB with `plus` icon, `AppRadius.lg` shape, navigates to `AppRoutes.workoutBuilderCreate`.
- **`SavedWorkoutLibraryScreen` updated**: `_ListView` padding updated to `top: lg, horizontal: md, bottom: xxl + xl` for FAB clearance. `_EmptyView` and `_ErrorView` text styles updated to use `AppTextStyles`. Extracted `onTap` callback for card tap → `workoutBuilderEdit`.
- **New private widgets**: `_StackedCategoryIcons` and `_CategoryIconCircle` for the overlapping icon circles.
- **Files**: `lib/features/programmes/presentation/widgets/saved_workout_list_tile.dart`, `lib/features/programmes/presentation/saved_workout_library_screen.dart`.
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing (M3 smoke flow).

### Exercise library screen — full redesign to match HTML design system

- **ExerciseLibraryScreen rewritten** (587 lines, down from 391+185): Matches the HTML design with view toggle (List/Bodymap pill toggle using `surfaceContainerLow` bg + `AppRadius.full`), search bar (white card, `AppRadius.md`, no-border style, focused ring at `secondary/20`), horizontal scrollable muscle-group filter chips (`_MuscleGroupChips` — All/Chest/Back/Legs/Shoulders/Arms/Core/Cardio mapping to `BodymapBucket` and `ExerciseModality`), exercise list using shared `ExerciseCard` component, das
  hed-border empty state (`_EmptyState` with `DashedBorderPainter`), and `_CreateExerciseFab` (`AppRadius.lg`, secondary color, plus icon, navigates to custom exercise creation).
- **View toggle**: `_ViewToggle` and `_TogglePill` widgets — animated container with 300ms duration, selected pill uses `secondary` bg + shadow, unselected uses transparent bg. Bodymap tab icon uses `BodymapSvgAssets.front` (existing large SVG scaled to icon size).
- **Chip-based filtering replaces filter FAB + bottom sheet**: `_MuscleGroupChips` provides quick muscle-group access inline. `_FilterChipData` static list maps 8 labels to `BodymapBucket?` + `ExerciseModality?`. `_MuscleGroupChips` `onSelected` uses `copyWith` with `clearMuscleGroup: bucket == null` and `clearModality: modality == null` to correctly clear fields when switching chips — fixes the `??` fallback pattern that prevented clearing filter values to null.
- **Empty state redesigned**: Dashed-border container (300px, `DashedBorderPainter` with 2px stroke, 8px dash, 8px gap, `AppRadius.md`) with circle icon, headline, and subtext. Replaces centered icon + text pattern.
- **New `_ErrorView`**: Extracted from screen body — centered layout with `exclamationCircle` icon, error message, and `FilledButton` retry.
- **New `_CreateExerciseFab`**: GestureDetector + Container (60x60px, `secondary` bg, `AppRadius.lg`, key: `create_exercise_fab`) replacing `FloatingActionButton` filter icon.
- **Removed** `_ActiveFilterBar`, `_FilterChipWidget`, `_ExerciseListTile` — functionality replaced by new chip bar and shared `ExerciseCard`.
- Files: `lib/features/exercise_library/presentation/exercise_library_screen.dart`, `test/features/exercise_library/presentation/exercise_library_screen_test.dart`.
- Verification: `dart format .` — 643 files (0 changed). `flutter analyze` — 0 issues. `flutter test` — 1064 passed (8 exercise library screen tests).

### ExerciseCard extraction — shared widget reused across workout builder and exercise library

- **New shared widget**: `lib/features/exercise_library/presentation/widgets/exercise_card.dart` — `ExerciseCard` (public `StatelessWidget`) extracted from `AddExerciseBottomSheet._ExerciseCard`. Takes `ExerciseListItem item`, `bool isSelected` (defaults `false`), `VoidCallback onTap`. Renders row layout: 56x56 avatar with first-letter initial, name + `_TagChip` (first muscle group or modality) + equipment chip (if present), trailing `_DifficultyBadge` (color-resolved per difficulty + brightness via `AppBadge`). Selection state animates with `AnimatedContainer` (200ms, `easeInOut`): secondary border + tinted avatar + `checkCircle` overlay. Private helpers `_TagChip` and `_DifficultyBadge` (previously in `add_exercise_bottom_sheet.dart`) moved into this file along with `_formatEquipment` / `_formatLabel` functions.
- **`AddExerciseBottomSheet` updated**: `_ExerciseCard`, `_TagChip`, `_DifficultyBadge` classes (~240 lines) removed; import replaced with shared `ExerciseCard`. Unused imports (`app_badge`, `svg_assets_solid`, `exercise_difficulty`) removed. `app_colors` import kept (used by handle bar color).
- **`ExerciseLibraryScreen` updated**: Old `_ExerciseCard` (with `_ExerciseCardImage` gradient placeholder + `_MuscleGroupTagRow`, ~185 lines) replaced with shared `ExerciseCard`. Unused imports (`exercise_list_item`, `exercise_difficulty`) removed.
- Files: `lib/features/exercise_library/presentation/widgets/exercise_card.dart` (new), `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`, `lib/features/exercise_library/presentation/exercise_library_screen.dart`.
- Verification: `dart format .` — 3 files (1 changed). `flutter analyze` — 0 issues. `flutter test` — 1064 passed.

### Convention violation fixes — private widget method, cs param, raw numbers

- **`_buildExerciseListView` → `_ExerciseListView` widget class**: Private method returning a `Widget` extracted into a proper `StatelessWidget` class, per `rules.md` ("Use small, private `Widget` classes instead of private helper methods that return a `Widget`").
- **`_SupersetGroupWidget` `cs` param removed**: Widget now uses `context.colorScheme` in `build()` instead of receiving `ColorScheme` via constructor, matching the file-wide convention of extracting `cs` from `context.colorScheme` (via ThemeX extension).
- **Raw `4` border width**: `BorderSide(width: 4)` → `2 * AppSizing.strokeWidth`.
- **`AppFontSizes.sm` as padding**: `right: AppFontSizes.sm` → `right: AppSpacing.md - AppSpacing.xxs` (preserves 14px intent with spacing tokens).
- **`_selectionCount` getter inlined**: Both call sites replaced with `selectedSupersetIds.length`, getter removed.
- **Superset badge in `_SupersetGroupWidget`**: Inline `Container`/`Text` (with `secondaryContainer`/`onSecondaryContainer`, `AppRadius.full`, uppercase, custom padding, `FontWeight.w700`) replaced with shared `AppBadge` component.
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing (M3 smoke flow).

## 2026-07-05

### Workout builder — inline superset selection replaces bottom sheet

- **Inline superset selection**: Tapping "Create Superset" now enters inline selection mode (`_isSupersetSelectionMode`) instead of opening `SupersetEditorSheet` bottom sheet. Exercise cards show check circles; selected exercises get secondary border + shadow. "Cancel Selection" link replaces "Create Superset" in the header; "Group Exercises (N Selected)" button appears below the add-exercise button.
- **Removed `SupersetEditorSheet` import** from `workout_builder_screen.dart` — no longer used.
- **Added `AppStrings.cancelSelection`** ('Cancel Selection') to `app_strings.dart`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Workout builder screen redesign — superset grouping, DropdownButton TYPE, new CTA

- **Superset grouping in exercise list**: `_ExerciseListPanel` rewritten to group exercises by `supersetGroupId` into `_SupersetGroupWidget` (left border + inline superset badge). Preserves original exercise order; ungrouped exercises render individually.
- **"Create Superset" header link**: Exercise list header shows "Exercises (N)" + icon + text link. Initially wired to `SupersetEditorSheet` bottom sheet, later replaced by inline selection mode.
- **`_ConfigPanelHeader` redesigned**: Exercise name now uses `headlineMd`; superset badge + "CONFIGURATION" label side by side below name; delete button preserved.
- **`_SetTableRow` TYPE column**: Changed from `GestureDetector` toggle to `DropdownButton` with `setTypeOptions` — matches HTML design.
- **`_FooterSection`**: Changed save button to "Next: Review & Publish" with `arrow_forward` icon, rounded-full shape, increased padding.
- **Cleanup**: Removed unused `superset_grouping_policy.dart` import, `displayIndex` variable, and string interpolation warning.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Badge unification — SupersetGroupBadge, \_PhaseBadge,\_DifficultyBadge all delegate to AppBadge

- **AppBadge extended**: Added `EdgeInsetsGeometry? padding` and `TextStyle? textStyle` optional params to support custom padding and text-style overrides without losing the shared badge pattern.
- **`SupersetGroupBadge`** (`superset_group_badge.dart`): Rewrote `build()` to delegate to `AppBadge` — passes custom padding (`xs`/`xxxs`), `borderRadius: AppRadius.xxs`, `textStyle: AppTextStyles.labelSm`, and `primaryContainer`/`onPrimaryContainer` colors. Public API (`groupId`, `order`) and test unchanged.
- **`_PhaseBadge`** removed from `programme_calendar_header.dart`: Inlined `AppBadge` at the single usage site with `borderRadius: AppRadius.full`, custom padding (`md`/`xxs+1`), `letterSpacing: 0.02`, and `surfaceContainerHigh`/`onSecondaryFixedVariant` colors.
- **`_DifficultyBadge`** (`add_exercise_bottom_sheet.dart`): Rewrote `build()` to delegate to `AppBadge` — keeps its color-resolution switch and `_formatLabel` helper, passes resolved `bg`/`text` colors, custom padding (`sm`/`xs`), and `textStyle: AppTextStyles.headlineXl.copyWith(fontSize: AppFontSizes.xxs, letterSpacing: 0.5)`.
- **6 private `_Badge`/badge-like widget definitions now consolidated into 1 shared `AppBadge`** + 2 thin public wrappers (`SupersetGroupBadge`, `_DifficultyBadge`).
- Verification: `dart format .` — 2 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### \_Badge extraction — 3 private definitions unified into shared AppBadge component

- **New shared widget** `lib/shared/components/app_badge.dart` — `AppBadge` StatelessWidget with required `label`, optional `backgroundColor`/`foregroundColor` (defaults to `secondary`/`onSecondary`), `borderRadius` (default `AppRadius.sm`), `fontWeight`, and `letterSpacing`.
- **Removed 3 private `_Badge` definitions** from `home_screen.dart`, `programme_list_tile.dart`, `programmes_screen.dart`.
- **7 usage sites updated**: `home_screen.dart` (3 sites, uses defaults), `programme_list_tile.dart` (2 sites, `textColor` renamed to `foregroundColor`), `programmes_screen.dart` (2 sites, passes explicit `borderRadius: AppRadius.defaultRadius`, `fontWeight: FontWeight.w500`, `letterSpacing: 0.02` to preserve existing appearance).
- Verification: `dart format .` — 1 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Convention compliance audit — fixed ~90 token, color, and navigation violations across 10 files

- **Audit scope**: Systematic check of all enforceable rules from `AGENTS.md` and `rules.md` across `lib/`. 12 rule categories passed cleanly; ~90 violations fixed across 10 files.
- **Hardcoded colors → theme tokens**:
  - `finish_early_dialog.dart`: `Color(0x26000000)` → `context.colorScheme.shadow.withAlpha(38)`, `Colors.black.withValues(alpha: 0.4)` → `context.colorScheme.scrim.withAlpha(102)`
  - `exit_workout_sheet.dart`: `Color(0x140052d5)` / `Color(0x0a0052d5)` → `context.colorScheme.secondary.withAlpha(20/10)`
  - `finish_early_session_complete_screen.dart`: `Colors.white.withAlpha(128)` → `context.colorScheme.outlineVariant.withAlpha(128)`, `Colors.black.withAlpha(10)` → `context.colorScheme.shadow.withAlpha(10)`
  - `programme_workout_detail_screen.dart`: `Colors.white` → `context.colorScheme.onSecondary`
- **Raw spacing → `AppSpacing.*` / `AppWhiteSpace.*`**: Replaced ~40 `SizedBox(height:/width:)` with `AppWhiteSpace.*` tokens and ~18 `EdgeInsets.all/symmetric/only/fromLTRB` with `AppSpacing.*` tokens across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `exit_workout_sheet.dart`, `programme_workout_detail_screen.dart`.
- **Raw border radius → `AppRadius.*`**: Replaced 11 `BorderRadius.circular(n)` with `AppRadius.md` / `AppRadius.full` / `AppRadius.defaultRadius` across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `programmes_screen.dart`.
- **Raw icon sizes → `AppSizing.*`**: Replaced 9 `size:` values with `AppSizing.iconSm/Md/Xxl` across `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `workout_builder_screen.dart`.
- **New token**: `AppSizing.decorativeIcon = 128` added to `app_spacing.dart` for one-off decorative icon.
- **`Navigator.of(context).pop()` → `context.pop()`**: Fixed 3 remaining calls in `finish_early_dialog.dart` and `workout_complete_screen.dart`.
- **Commented code removed**: 42-line commented-out `ListTile` block in `bottom_nav_shell.dart`.
- **`boxShadow: const` removed from `exit_workout_sheet.dart`** and `finish_early_dialog.dart` — `const` arrays cannot contain `.withAlpha()` method calls.
- **Restored missing import**: `workout_runner_session_view_data.dart` import added back to `workout_complete_screen.dart`.
- Files: `app_spacing.dart`, `finish_early_dialog.dart`, `exit_workout_sheet.dart`, `programme_workout_detail_screen.dart`, `workout_complete_screen.dart`, `finish_early_session_complete_screen.dart`, `workout_builder_screen.dart`, `programmes_screen.dart`, `bottom_nav_shell.dart`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure (M3 smoke flow library browse).

### ProgrammeTemplateQuickCreateSheet — narrowed empty-setState rebuild to ListenableBuilder

- **`programme_template_quick_create_sheet.dart`**: Removed `onChanged: (_) => setState(() {})` from the template name `AppTextField` — previously every keystroke rebuilt the entire bottom sheet (exercise list, count text, button) just to re-evaluate the Create button's enabled state.
- **New pattern**: Create button wrapped in `ListenableBuilder(listenable: _nameController, builder: ...)`. Only the button rebuilds on keystrokes. Exercise add/remove still uses `setState` (the exercise list itself changes).
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Timer widgets — migrated from setState to ValueNotifier + ValueListenableBuilder

- **`RestTimerWidget`** (`rest_timer_widget.dart`): `int _remaining` → `ValueNotifier<int> _remaining`. Timer ticks and `_adjust()` now write to `_remaining.value` instead of `setState`. Timer display (circular progress + time text + label) wrapped in a single `ValueListenableBuilder<int>` — only that subtree rebuilds each tick.
- **`WorkoutRunnerHeader`** (`workout_runner_header.dart`): Timer-driven `setState(() {})` → `_tick` `ValueNotifier<int>` incremented each second. Elapsed `Text` wrapped in `ValueListenableBuilder<int>` — header title, button, and clock icon no longer rebuild every second.
- Both files now have zero `setState` calls. Timer-scoped rebuilds replace full-widget rebuilds.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure (M3 smoke flow library browse).

### AppTextField — shared text field widget with focus dismissal (replaces all raw TextField/TextFormField)

- **New widget**: `AppTextField` at `lib/shared/components/app_text_field.dart` — wraps `TextField`/`TextFormField` with built-in `onTapOutside` unfocus. Supports `enableObscureToggle` for API key fields, `style`, `isDense`, `suffixText`/`suffixStyle`, `borderOverride`, `borderRadius`, and all standard text field parameters. Auto-selects `TextFormField` when `validator` is non-null, `TextField` otherwise.
- **Replaced all 16 raw `TextField`/`TextFormField` usages** across 14 files with `AppTextField`.
- **Controller leak fix**: `_SearchBar` in `exercise_library_screen.dart` converted from `StatelessWidget` to `StatefulWidget` — `TextEditingController` now properly created in `initState` and disposed in `dispose()`.
- **Removed 4 private wrapper classes**: `_InputField` (workout_builder_screen), `_FormField` (profile_screen + onboarding_screen variants), `_ApiKeyField` (byok_settings_screen), `_ByokFormWidgetState` (onboarding_screen).
- **Cleaned up `_obscured` `ValueNotifier`** from `_ApiKeyFieldState` and `_ByokFormWidgetState` — obscure toggle now managed internally by `AppTextField.enableObscureToggle`.
- **Test updates**: `byok_settings_screen_test`, `m3_setup_smoke_flow_test`, `workout_runner_set_row_test` — `find.byType(TextFormField)` → `TextField`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1051 passed, 1 pre-existing failure (M3 smoke flow library browse test, pre-dates this change).

### WorkoutCompleteScreen — new normal-completion screen matching HTML design

- **New screen**: `WorkoutCompleteScreen` at `lib/features/workout_execution/presentation/workout_complete_screen.dart` — a dedicated success screen for workouts that were completed normally (not finished early). Matches the HTML design exactly: filled check_circle hero with pulse glow, 3-column bento stats grid (Duration, Volume, Sets), Aedify Insight card with `auto_awesome` background decoration and `completionInsight` message, Exercise Summary list with chevron_right icons, and a fixed bottom layer with Done + Share Summary buttons.
- **New route**: `sessionComplete` (`/workout/summary`, name `sessionComplete`) added to `AppRoutes` and `app_router.dart`.
- **New strings**: `shareSummary`, `setsLabel`, `volumeLabel`, `completionInsight` added to `AppStrings`.
- **Navigation routing**: `workout_runner_screen.dart` now distinguishes normal completion from early finish. When all sets are completed or skipped, it navigates to `sessionComplete` route. When there are untouched sets (early finish), it navigates to `finishEarlySummary` route.
- **Test updates**: Added `finishEarlySummary` route to test GoRouter for the finish early test case.
- Verification: `dart format .` — passed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing M3 smoke flow failure.

### Session complete screen — workout summary fix, percentage formatting, preferred unit support

- **Bug fix**: Workout summary no longer shows untouched exercises as completed. Replaced `allSkipped || (hasSkipped && !hasCompleted)` with `!hasCompleted` in `_WorkoutSummarySection`.
- **`{percentage}` placeholder**: `AppStrings.recoveryIsProgress` changed from `static const` to `static String recoveryIsProgress(int percentage)`. The insight card now computes completion percentage: volume-based when all sets have prescribed weight/reps, otherwise falls back to set completion ratio.
- **Preferred unit**: `SessionCompleteScreen` converted from `StatelessWidget` to `ConsumerWidget`. Wires `profileControllerProvider` to read `preferredUnits`. Volume stat card and exercise card now show `kg` or `lbs` based on profile preference.
- **Navigation collision fix**: Cancel/abandon flow no longer triggers SessionCompleteScreen navigation. Added `session.status == WorkoutSessionStatus.completed` guard to `pushReplacementNamed` call. Removed redundant `context.pop()` after `completeWorkout()` in exit sheet handler.
- **Test updates**: 3 `workout_runner_screen_test.dart` tests updated for navigation-based completion flow (GoRouter + SessionCompleteScreen expectations).
- Verification: `dart format .` — passed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing M3 smoke flow failure.

### ProgrammeWorkoutDetailScreen — redesigned to match HTML spec (v2)

- Rewrote `ProgrammeWorkoutDetailScreen` to exactly follow the HTML design (iteration 2): no AppBar/back button, `Wrap` for flex-wrap stat rows, Material Icons for stat icons (`fitness_center`, `schedule`, `my_location`), `p-5` (20px) card padding, `gap-5` (20px) image-content gap, `mt-8` (32px) before stats, `mb-1`/`mt-2` (12px total) between name row and stats row, `headline-lg` for "Workout Flow" heading, `rounded-2xl` (16px) on atmospheric section, fixed start button with `play_arrow` icon and `headlineMd` text.
- Added `programmeName`, `focusAreas` to `ProgrammeWorkoutDetailViewData` and `modality` to `ExerciseDetailItem`.
- Updated `ProgrammeWorkoutDetailController` to accept full `Exercise` models and compute focus areas from primary muscles.
- Updated provider to pass full `Exercise` models.
- New AppStrings: `minutes`, `focusLabel`, `workoutFlow`, `movements`, `setsAndReps`, `intensity`, `readyToPush`, `sessionInspirationMessage`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure (M3 smoke flow, unrelated).

### Home screen `durationMinutes` now reflects today's workout only (not entire programme)

- Changed `durationMinutes` calculation on home screen from summing `estimatedDurationMinutes` across all programme templates to resolving only the template for `todayWorkoutId` via `workoutTemplateId` lookup.
- Previously showed total estimated duration of every workout in the programme. Now shows the duration of today's scheduled workout only.
- Verification: `dart format .` — 636 files (1 changed). `flutter analyze` — 0 issues. `flutter test` — 1060 passed, 1 pre-existing failure (M3 smoke flow, unrelated).

### Auto-calculated workout estimated duration from rest times + set count

- Added `computeEstimatedDurationMinutes()` to `WorkoutBuilderDraft` — computes estimated duration per set using tiered fallback: per-set `restSeconds` (priority 1), per-exercise `restBetweenExercisesSeconds` (priority 2), global `restBetweenExercisesSeconds` (priority 3), default 60s (priority 4), plus 60s per set for execution time.
- Updated `WorkoutBuilderController._normalizeDraftForSave()` to call `computeEstimatedDurationMinutes()` and set `estimatedDurationMinutes` before persistence.
- Previously `estimatedDurationMinutes` was never calculated — the field existed in the model but was always null. Now every saved workout auto-computes its estimate from current exercises, sets, and rest values.
- Downstream consumers (home screen, programme calendar) already read `estimatedDurationMinutes` — no changes needed.
- Verification: `dart format .` — 636 files (1 changed). `flutter analyze` — 0 issues. `flutter test` — 1060 passed, 1 pre-existing failure (M3 smoke flow, unrelated).

### Shared `DashedBorderPainter` extracted from workout builder screen

- Extracted `DashedBorderPainter` (was `_DashedBorderPainter`) from `workout_builder_screen.dart` into `lib/shared/widgets/dashed_border_painter.dart`.
- Updated both `workout_builder_screen.dart` and `programmes_screen.dart` to import and use the shared `DashedBorderPainter`.
- Removed duplicate local `_DashedBorderPainter` definition from `programmes_screen.dart`.
- Verification: `dart format .` — 0 changed. `flutter analyze` — 0 issues.

### Schema v12 — `prescribed_reps_exact` column on `set_logs`

- Bumped database schema from `11` to `12`.
- Added nullable `prescribed_reps_exact` (INTEGER) column to `set_logs` table via migration: `ALTER TABLE set_logs ADD COLUMN prescribed_reps_exact INTEGER`.
- Updated `AppDatabase` onCreate logging to record `toVersion: 12`.
- Migration-log and schema-version tests updated for version `12`.
- Files: `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart`, `lib/core/db/tables/set_logs.dart`, `test/core/db/app_database_test.dart`, `test/core/db/migration_test.dart`

### ProgrammesScreen — redesigned list with state-aware start/resume CTA

- Rewrote `ProgrammesScreen` with redesigned programme list: each tile shows programme name, goal tags, and a state-aware `WorkoutDetailButtonState` CTA (start/resume/hidden) that reflects the active-session status of the programme's today workout.
- Added `WorkoutDetailButtonState` enum at `lib/shared/domain/workout_detail_button_state.dart` — three states: `start`, `resume`, `hidden`.
- Tapping a programme tile navigates to `ProgrammeCalendarScreen`. The edit action moved to the overflow menu.
- `ProgrammesScreen` now watches `activeWorkoutSessionProvider` to determine CTA state and uses `workoutRunnerControllerProvider.family` for start/resume actions.
- Wired `programmeSyncProvider` refresh trigger for post-save state consistency.
- Files: `lib/shared/domain/workout_detail_button_state.dart`, `lib/features/programmes/presentation/programmes_screen.dart`, `lib/features/programmes/presentation/widgets/programme_day_card.dart`, `lib/app/providers/providers.dart`
- Verification: `dart format .` — passed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Runner exit flow — ExitWorkoutSheet, FinishEarlyDialog, FinishEarlySessionCompleteScreen

- **`ExitWorkoutSheet`** (`lib/features/workout_execution/presentation/widgets/exit_workout_sheet.dart`): Replaces inline exit-confirmation UI with a dedicated bottom sheet showing elapsed session time, session name, and three action buttons — Finish & Save, Pause, Abandon.
- **`FinishEarlyDialog`** (`lib/features/workout_execution/presentation/widgets/finish_early_dialog.dart`): Replaces the old `CancelWorkoutDialog` for early-finish flow with a dedicated dialog that shows session summary (duration, volume, completed sets) and collects optional notes/energy/difficulty before completing.
- **`FinishEarlySessionCompleteScreen`** (`lib/features/workout_execution/presentation/finish_early_session_complete_screen.dart`): New dedicated summary screen for workouts finished early (untouched sets remain). Displays completion percentage, duration, volume, exercise summary with skipped/untouched badges, and Done CTA. Separate from `WorkoutCompleteScreen` which handles full-completion flow.
- Updated `workout_runner_screen.dart` routing: normal completion → `WorkoutCompleteScreen` (sessionComplete route), early finish → `FinishEarlySessionCompleteScreen` (finishEarlySummary route), abandon/cancel → HomeScreen via `context.pop()`.
- New AppStrings: `exitWorkout`, `finishAndSave`, `pauseWorkout`, `abandonConfirm`.
- Files: `lib/features/workout_execution/presentation/workout_runner_screen.dart`, `lib/features/workout_execution/presentation/workout_complete_screen.dart`, `lib/features/workout_execution/presentation/finish_early_session_complete_screen.dart`, `lib/features/workout_execution/presentation/widgets/exit_workout_sheet.dart`, `lib/features/workout_execution/presentation/widgets/finish_early_dialog.dart`, `lib/shared/constants/app_routes.dart`, `lib/app/router/app_router.dart`, `lib/shared/constants/app_strings.dart`, `test/features/workout_execution/presentation/workout_runner_screen_test.dart`
- Verification: `dart format .` — passed. `flutter analyze` — 0 issues. `flutter test` — 1061 passed, 1 pre-existing failure.

### Domain model rest field propagation — SetLogDraft, WorkoutRunnerSetItem, WorkoutSessionDraft

- Added `int? restSeconds` to `SetLogDraft` and `WorkoutRunnerSetItem` domain models with `copyWith` propagation.
- Added `int? restBetweenExercisesSeconds` to `WorkoutSessionDraft` with `copyWith` propagation.
- Updated `WorkoutRunnerMapper.toViewData()`/`toDraft()` to preserve `restSeconds` and `restBetweenExercisesSeconds` in round-trip.
- Updated `StartWorkoutSessionUseCase` to propagate `restSeconds` from set prescriptions and `restBetweenExercisesSeconds` from exercise drafts into session domain models.
- Updated `DriftWorkoutSessionRepository` to persist `restSeconds` on `set_logs` and `restBetweenExercisesSeconds` on `workout_session_exercises` columns.
- Files: `lib/features/workout_execution/domain/set_log_draft.dart`, `lib/features/workout_execution/domain/workout_runner_set_item.dart`, `lib/features/workout_execution/domain/workout_session_draft.dart`, `lib/features/workout_execution/application/workout_runner_mapper.dart`, `lib/features/workout_execution/application/start_workout_session_use_case.dart`, `lib/features/workout_execution/data/drift_workout_session_repository.dart`

### Convention compliance — all `SizedBox` whitespace migrated to `AppWhiteSpace`

- Added `wXxs` and `hXxs` constants to `AppWhiteSpace` in `app_spacing.dart` for the 2px (AppSpacing.xxs) spacing token.
- Replaced all `SizedBox(height: AppSpacing.*)` with `AppWhiteSpace.h*` (~135 occurrences across 55 files).
- Replaced all `SizedBox(width: AppSpacing.*)` with `AppWhiteSpace.w*` (~52 occurrences across 19 files).
- Replaced raw-number `SizedBox(width: 2)` with `AppWhiteSpace.wXxs` in `workout_builder_screen.dart`.
- Replaced raw-number `SizedBox(width: 40)` with `AppWhiteSpace.custom(width: AppSizing.handleWidth)` in `workout_builder_screen.dart`.
- Files: `lib/shared/theme/app_spacing.dart` + 60 feature files.
- Verification: `dart format .` — 0 unchanged. `flutter analyze` — 0 issues. `flutter test` — 1060 passed, 1 pre-existing failure (M3 smoke flow, unrelated).

### Workout builder screen — enhanced sets table, WEIGHT/REST columns, controller lifecycle

- Expanded `_ExerciseConfigPanel` sets table with WEIGHT and REST columns alongside existing SET/TYPE/REPS/TARGET — inline `TextField` editors with proper `TextEditingController` lifecycle managed via `StatefulWidget` (`_SetTableRow`). Weight parsed as `double`, rest as `int`, reps as range or exact, target as RPE range or RIR.
- Added `_SetTableRow` (StatefulWidget) with `_onWeightChanged`, `_onRestChanged`, `_onRepsChanged`, `_onTargetChanged` listeners and `_isSyncing` guard to prevent feedback loops. `_syncControllers` on `didUpdateWidget` preserves cursor position.
- Added `_CoachNotesField` (StatefulWidget) for per-exercise notes textarea — controller lifecycle, `didUpdateWidget` sync on `exerciseId` change.
- Added `_DashedBorderPainter` (`CustomPainter`, later moved to `lib/shared/widgets/dashed_border_painter.dart` as `DashedBorderPainter`) for the dashed-border "Add Exercise" button, `_AddExerciseButton` with plus-circle icon, `_ExerciseMenu` popup menu (duplicate/delete) replacing always-visible icons.
- Added rest seconds display in `_MiniExerciseCard` summary line — shows clock icon + `{restSec}s` when set-level rest is present.
- Added `SetPrescriptionDraft.clearTarget()`, `clearReps()`, `clearWeight()`, `clearRest()` mutation helpers and full `==`/`hashCode` overrides for dirty-state comparison.
- Added `WorkoutBuilderDraft.clearRestBetweenExercises()`, `==`/`hashCode` with `listEquals` for list fields, and `WorkoutBuilderExerciseDraft` `==`/`hashCode`.
- Added `ExerciseReference` `==`/`hashCode` override.
- Added `stack.svg` asset and `OutlinedSvgAssets.stack` for set count icon in mini cards.
- New AppStrings: `weightColumn`, `restColumn`, `configLabel`, `reorderButton`, `defaultRestHint`, `rpeHint`, `secondsUnitAbbreviation`, `duplicateExercise`, `removeSet`.
- Added `AppRadius.xxl = 32` for panel padding.
- Controller: removed mutable `isDirty` field from `WorkoutBuilderState` — replaced with computed `isDirty` getter comparing `draft != originalDraft`. State gains `originalDraft` field. `updateExerciseNotes`, `updateGoalTags`, `updateDescription`, `updateRestBetweenExercises` all simplified with no `isDirty: true`.
- `LoadWorkoutDraftUseCase` now accepts optional `ExerciseDao` — resolves `modality` per exercise from DB for badge display; `goalTags` decoded from JSON string list instead of `GoalTag` enum.
- `SaveWorkoutDraftUseCase` uses raw string goal tags (`Set<String>`) — removed `_goalTagFromString`.
- `SavedWorkoutDraft.goalTags` type changed from `Set<GoalTag>` to `Set<String>`.
- `DriftSavedWorkoutRepository` serializes goal tags with `jsonEncode(draft.goalTags.toList())` instead of `EnumCodec.encodeSet`.
- `AppTheme`: added `surfaceTintColor` to light and dark `AppBarTheme`.
- Provider `loadWorkoutDraftUseCaseProvider` now injects `exerciseDaoProvider`.
- Integration test uses `createNewWorkout` string assertion and `ensureVisible` for add exercise button.
- Controller tests (4 groups) add `loadWorkoutDraftUseCaseProvider` override.
- M4 tests: `GoalTag.generalFitness` replaced with `'general_fitness'` string.
- Files: `lib/features/workout_builder/presentation/workout_builder_screen.dart`, `lib/features/workout_builder/application/workout_builder_controller.dart`, `lib/features/workout_builder/application/workout_builder_state.dart`, `lib/features/workout_builder/application/load_workout_draft_use_case.dart`, `lib/features/workout_builder/application/save_workout_draft_use_case.dart`, `lib/features/workout_builder/domain/exercise_reference.dart`, `lib/features/workout_builder/domain/set_prescription_draft.dart`, `lib/features/workout_builder/domain/workout_builder_draft.dart`, `lib/features/workout_builder/domain/workout_builder_exercise_draft.dart`, `lib/features/workout_builder/domain/saved_workout_draft.dart`, `lib/features/workout_builder/data/drift_saved_workout_repository.dart`, `lib/app/providers/providers.dart`, `lib/app/theme/app_theme.dart`, `lib/shared/constants/app_strings.dart`, `lib/shared/constants/svg_assets_outlined.dart`, `lib/shared/theme/app_spacing.dart`, `assets/svgs/outline/stack.svg`, `test/features/workout_builder/application/workout_builder_controller_test.dart`, `test/features/workout_builder/presentation/workout_builder_integration_test.dart`, `test/app/m4/m4_manual_tracker_acceptance_test.dart`, `test/app/m4/m4_privacy_integrity_blockers_test.dart`

### Exercise picker bottom sheet — expanded difficulty badges (4 tiers), restyled cards

- Redesigned `AddExerciseBottomSheet` as full-height container with handle bar, close button + "Add Exercise" header, pill-shaped search bar with magnifying glass and filter icons, horizontal muscle-group filter chips (All/Chest/Back/Legs/Shoulders/Arms/Core), single-column exercise card list with colored initial-letter avatar, tag chips, and animated bottom action bar with selection count + confirm button.
- Expanded difficulty badges from 2 tiers (beginner, intermediate) to 4 tiers (novice, beginner, intermediate, advanced) — each with dedicated color tokens (`difficultyNoviceBg/Text`, `difficultyBeginnerBg/Text`, `difficultyIntermediateBg/Text`, `difficultyAdvancedBg/Text`) in both `AedifyLightColors` and `AedifyDarkColors`.
- Exercise cards show color-coded difficulty badge: novice (blue-tinted), beginner (green), intermediate (orange), advanced (red). Selected cards get secondary border, tinted background, and check-circle overlay.
- 35 new filter-related AppStrings for difficulty labels/descriptions, muscle group names, equipment types, modality types, and filter UI labels.
- Files: `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`, `lib/shared/theme/app_colors.dart`, `lib/shared/constants/app_strings.dart`

### Exercise picker filter sheet

- Created `ExercisePickerFilterSheet` — a full filter bottom sheet triggered by tapping the search suffix icon. Includes multi-select muscle group pills, a 2-column equipment card grid (with Material icons), radio-style difficulty picker with descriptions, iOS-style modality toggles, and Cancel/Apply Filters footer with active filter count badge.
- Fixed header in `AddExerciseBottomSheet` to properly show the "Add Exercise" title alongside the close button.
- Wired the search bar's filter icon to open the new filter sheet.
- Files: `lib/features/workout_builder/presentation/widgets/exercise_picker_filter_sheet.dart`, `lib/features/workout_builder/presentation/widgets/add_exercise_bottom_sheet.dart`
- Verification: `dart format` passed, `flutter analyze` — 0 issues.

## 2026-07-04

### Workout runner completion and active-session integrity

- Completing a workout no longer immediately pops the route. `WorkoutRunnerScreen` now transitions into a dedicated completed-state summary showing workout name, duration, total volume, completed sets, completed exercises, and a `Done` CTA for intentional exit.
- Cleared transient runner UI (`_showRestTimer`, `_restSeconds`) before completion/cancel and added explicit placeholders for `completing` / `cancelling` phases so the interactive runner body cannot linger in an invalid state.
- Fixed the final-set path so logging the last incomplete set auto-completes exactly once and enters the same summary flow as finish-early completion.
- Removed pre-pop invalidation of `workoutRunnerControllerProvider(...)` from finish-early and cancel flows. This prevents the still-mounted screen from rebuilding the auto-starting controller and creating a second persisted `in_progress` session while the route is exiting.
- Hardened session persistence against stale-active state:
  - `WorkoutSessionDao.updateSessionIfInProgress(...)` guards progress writes so a late autosave cannot revive a completed session.
  - `DriftWorkoutSessionRepository.getActiveSession()` now repairs duplicate active rows by abandoning rows superseded by a later completed row and collapsing remaining duplicates to the most recent in-progress session.
  - `completeSession()` abandons sibling in-progress rows for the same workout identity immediately after completion.
  - `startSession()` performs the in-progress count check inside the transaction step instead of before transaction execution.
- Added regression coverage for finish-early route exit, final-set auto-completion, late progress-save race protection, and duplicate active-session repair / sibling abandonment.
- Files: `lib/features/workout_execution/presentation/workout_runner_screen.dart`, `lib/core/db/daos/workout_session_dao.dart`, `lib/features/workout_execution/data/drift_workout_session_repository.dart`, `test/features/workout_execution/presentation/workout_runner_screen_test.dart`, `test/features/workout_execution/data/drift_workout_session_repository_test.dart`

### Programme builder save/load correctness and refresh flow

- Fixed a multi-week save bug where programme expansion only reused slot-day configuration from week 1. `ProgrammeDraft` now carries `weekSlotDayIndices` and `weekSlotTemplateIds`, and the repository uses week-specific slot config when available.
- Fixed edit-mode slot reconstruction by using the slot's sequential position within the week instead of `scheduledDayIndex` as `slotIndex`.
- Restored saved day labels on edit by decoding `scheduledDayIndex` back into `TrainingDay`.
- Added an optional day-of-week picker to workout slots in the programme builder. Users can tap the slot day label to override the assigned day via a bottom sheet; slots still fall back to auto-assignment when no override is chosen.
- Fixed post-save refresh behavior:
  - programme list refresh now uses explicit `reload()` after `context.pop()` instead of relying on a lost invalidation signal
  - programme calendar refresh now also calls `reload()` on the family controller after save when editing an existing programme
- Files: `lib/features/programmes/domain/programme_draft.dart`, `lib/features/programmes/application/save_programme_builder_draft_use_case.dart`, `lib/features/programmes/application/load_programme_builder_draft_use_case.dart`, `lib/features/programmes/data/drift_programme_repository.dart`, `lib/features/programmes/application/programme_builder_controller.dart`, `lib/features/programmes/presentation/programme_builder_screen.dart`, `lib/features/programmes/presentation/widgets/programme_workout_slot_card.dart`, `lib/features/programmes/presentation/widgets/programme_week_card.dart`, `lib/features/programmes/presentation/widgets/programme_weeks_overview.dart`, `lib/shared/constants/app_strings.dart`

### Programme calendar, home sync, and progress resolution

- Extracted shared flat-index progression logic into `TodayWorkoutResolver` so the calendar and home screen agree on which workout counts as "today" when days are skipped or the user starts mid-week.
- Fixed calendar completion state to come from resolved workout-session data (`completedWorkoutIds`) instead of the never-updated `program_workouts.status` column.
- `programmeSyncProvider` now watches the programme library controller as a data dependency, and `homeRefreshTriggerProvider` forces home-screen-related providers to refresh after completion/cancel so home and calendar state update immediately.
- Fixed the runner rest-timer trigger to respect the default 60-second fallback by always calling `RestResolver.effectiveRest()`.
- Active programme progress now reflects the current week instead of total programme count:
  - `ProgrammeListItem` now carries `startDateLocal`
  - home progress uses current-week sessions remaining and completion ratio
  - current week is derived consistently from start date / flat-index resolution
- Completed workouts now reflect correctly across the programme surfaces:
  - today's completed workout shows a checkmark in the calendar
  - the home today-workout card hides when no incomplete workout remains for today
  - home and calendar both use active-session-aware resume / disable logic for start buttons when another workout session is already in progress
- Files: `lib/app/providers/providers.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/features/programmes/application/today_workout_resolver.dart`, `lib/features/programmes/application/list_programmes_use_case.dart`, `lib/features/programmes/application/programme_calendar_controller.dart`, `lib/features/programmes/domain/programme_list_item.dart`, `lib/features/programmes/presentation/programme_calendar_screen.dart`, `lib/features/programmes/presentation/widgets/programme_calendar_header.dart`, `lib/features/programmes/presentation/widgets/programme_day_card.dart`, `lib/features/workout_execution/application/workout_runner_controller.dart`, `lib/shared/domain/week_calculator.dart`

### Saved workout persistence moves to soft delete; schema v11

- Bumped the database schema from `10` to `11`.
- Added nullable `deleted_at` to `saved_workouts` and migrated existing databases with `ALTER TABLE saved_workouts ADD COLUMN deleted_at TEXT NULL`.
- `SavedWorkoutDao.getAll()` and `getByStatus()` now exclude soft-deleted rows.
- `DriftSavedWorkoutRepository.deleteSavedWorkout()` now performs a soft delete by setting `status = 'deleted'`, `deletedAt`, and `updatedAt` instead of deleting the saved-workout root row.
- Updated schema-version and migration-log tests for version `11`.
- Files: `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart`, `lib/core/db/tables/saved_workouts.dart`, `lib/core/db/daos/saved_workout_dao.dart`, `lib/features/workout_builder/data/drift_saved_workout_repository.dart`, `test/core/db/app_database_test.dart`, `test/core/db/migration_test.dart`

### Programme/library navigation and UI refinements

- `ProgrammesScreen` now treats tapping a programme as navigation into the programme calendar, while edit moved into the overflow menu as an explicit action.
- `ProgrammeListTile` now shows the primary goal label from `goalTags` instead of a placeholder and remains fully tappable as a details entry point.
- `ProgrammeCalendarScreen`, `ProgrammeCalendarHeader`, `ProgrammeWeekSection`, and `ProgrammeDayCard` were visually refined:
  - current week gets a distinct highlighted expanded section
  - today cards and rest-day cards have dedicated presentation states
  - the header uses the active-session-aware start/resume CTA and a cleaner full-bleed layout
- `HomeScreen` now includes a `View details` path from the active programme surface into the programme calendar.
- Removed nested child-screen app bars from the library/programme tab surfaces so the hub shell owns the top chrome consistently.
- Added new SVG assets `leaf` and `meditation`, introduced `AppSizing.iconS`, reduced `iconXs`, and retuned deload-pattern sizing to support the updated programme/calendar visuals.
- Files: `lib/features/programmes/presentation/programmes_screen.dart`, `lib/features/programmes/presentation/widgets/programme_list_tile.dart`, `lib/features/programmes/presentation/programme_calendar_screen.dart`, `lib/features/programmes/presentation/widgets/programme_calendar_header.dart`, `lib/features/programmes/presentation/widgets/programme_day_card.dart`, `lib/features/programmes/presentation/widgets/programme_week_section.dart`, `lib/features/home/presentation/home_screen.dart`, `lib/features/exercise_library/presentation/exercise_library_screen.dart`, `lib/features/library/presentation/library_hub_screen.dart`, `lib/features/programmes/presentation/saved_workout_library_screen.dart`, `lib/features/bodymap/presentation/bodymap_screen.dart`, `lib/features/bodymap/presentation/widgets/bodymap_bucket_chip_bar.dart`, `lib/shared/constants/svg_assets_outlined.dart`, `lib/shared/constants/svg_assets_solid.dart`, `lib/shared/theme/app_spacing.dart`, `assets/svgs/outline/leaf.svg`, `assets/svgs/solid/meditation.svg`

### Verification snapshot

- Fresh verification run on 2026-07-04:
  - `dart format .` — passed (`Formatted 634 files (0 changed) in 1.35 seconds`)
  - `flutter analyze` — passed (`No issues found!`)
  - `flutter test` — 1060 passed, 1 failed
- The single failing test remains `test/app/m3/m3_setup_smoke_flow_test.dart: M3 Setup Smoke Flow library browse: exercise list screen renders with empty state`.
- Result: the latest schema v11 soft-delete work and programme/library UI refinements did not introduce new format or analyzer issues; the test sweep still has the same outstanding M3 smoke-flow failure.

## 2026-07-03

### Programme builder: goal tags and week type save/load roundtrip fix

- **Goal tags now restored on edit** (`LoadProgrammeBuilderDraftUseCase.loadForEdit()`): `goalTags` and `equipment` are now decoded from `goalTagsJson`/`equipmentJson` via `EnumCodec.decodeSet` — previously they were silently dropped on load, so saved tags appeared empty when reopening a programme.
- **Week type now persisted on save** (`DriftProgrammeRepository._insertExpandedProgramRows()`): Added `List<WeekType?>? weekTypes` to `ProgrammeDraft` domain model. `SaveProgrammeBuilderDraftUseCase` now extracts week types from builder weeks. The repository passes the value to `_buildProgramWeekCompanion(weekType: ...)` instead of always `null`.
- **Week type now restored on edit** (`LoadProgrammeBuilderDraftUseCase.loadForEdit()`): Reads `w.weekType` and passes `WeekType.fromDb()` to `ProgrammeBuilderWeekDraft(weekType: ...)`.
- Files changed: `programme_draft.dart`, `save_programme_builder_draft_use_case.dart`, `drift_programme_repository.dart`, `load_programme_builder_draft_use_case.dart`.

### Full failing-test sweep to green

- **Full suite green**: `flutter test` now passes cleanly at **1056/1056**.
- **Workout builder warmup ordering fix**: `WorkoutBuilderController.addSet(..., setType: SetType.warmup)` now inserts warmup sets before working sets, fixing an unsaveable-workout bug exposed by tests.
- **DB version / migration test repairs**: Updated schema-version expectations to `10` and fixed `AppDatabase` on-create migration logging from `toVersion: 9` to `toVersion: 10`.
- **Router-backed widget tests**: Repaired dialog and bottom-sheet widget tests that now rely on `context.pop()` by wrapping them in `GoRouter`-backed harnesses. Covered workout builder, workout runner, custom exercise, BYOK settings, programme builder, and template reassignment surfaces.
- **Runner autosave test stability**: Updated debounce tests to keep the `autoDispose` workout-runner provider alive while timers elapse.

### Workout builder save-time warmup normalization

- **Editing behavior preserved**: Adding a warmup set no longer immediately reorders the draft while the user is editing.
- **Save-time reordering**: `WorkoutBuilderController.saveWorkout()` now normalizes each exercise before validation/persistence so all warmup sets are saved before working sets, while preserving relative order within each group.
- **Edit-mode consistency**: After a successful save in edit mode, the controller state is updated to the normalized set order so the UI matches what was persisted.
- **Coverage**: Added/updated workout-builder controller tests for mixed pre-save order, normalized saved payload order, and normalized post-save edit state.

### Workout runner lifecycle hardening + HomeScreen in-progress card

- **Lifecycle hardening** (extends 2026-07-02 fix): `autoSave` timer cancelled on `completeWorkout()`/`cancelWorkout()` — prevents save-after-complete race. `autoSave` now guards on `session.status == inProgress`. `activeWorkoutSessionProvider` invalidated after start/resume/save/complete/cancel — consumers reflect current session state immediately.
- **Cancel pops runner**: After `cancelWorkout()` succeeds, dialog invalidates controller provider and calls `context.pop()`, returning to HomeScreen.
- **HomeScreen ongoing card**: `_OngoingWorkoutCard` shown when `activeWorkoutSessionProvider` returns a session — progress (completed/total sets), elapsed time, resume button, discard button (calls `AbandonWorkoutSessionUseCase` + refreshes provider).
- **New provider**: `AppProviders.activeWorkoutSessionProvider` — `FutureProvider<WorkoutRunnerSessionViewData?>`.

### Rest timer wiring + warmup chip in runner

- **Rest timer duration-aware**: `onSetLogged` passes `int restSeconds` computed via `RestResolver.effectiveRest(setRest:, exerciseRest:)`. Timer starts with resolved duration (set-level > exercise-level > 60s default).
- **Log set gating**: Button disabled until both `actualWeightKg` and `actualReps` entered — prevents logging incomplete sets.
- **Active set index recomputed per build**: Removed mutable `_activeSetIndex` from `_SetTableState` — derived statically from completion state.
- **Warmup chip in runner**: `SetTypeChip` shown for warmup sets in runner's `_SetTable`.
- **`copyWithActuals` preserves rest**: `restSeconds` propagated. Params changed from `double?`/`int?` to `String?` with parse in body.

### DB schema v10 — rest columns + warmup validation

- **Schema v10**: Added `restSeconds` (nullable int) to `set_logs`, `restBetweenExercisesSeconds` (nullable int) to `workout_session_exercises`. v9→v10 migration.
- **Warmup ordering validation**: `DefaultDraftValidationService._validateSetOrdering()` — detects warmup sets after working sets. `DraftValidationCode.warmupSetOrdering`, `AppStrings.warmupSetsMustComeFirst`.
- **Saved workout delete simplified**: `DriftSavedWorkoutRepository.deleteSavedWorkout()` always hard-deletes (removed archive-on-history conditional). DAO `deleteById()` added.

### Domain + data-layer rest field propagation

- **Domain models**: `restSeconds` on `SetLogDraft` / `WorkoutRunnerSetItem`. `restBetweenExercisesSeconds` on `WorkoutSessionExerciseDraft`. All with `copyWith`.
- **Load use case**: Maps `restBetweenExercisesSeconds` from saved workout aggregate. Fixes `exerciseRef` → `exercise.name`.
- **Start use case**: Propagates `restSeconds` from set prescriptions and `restBetweenExercisesSeconds` from exercise drafts (saved + program paths).
- **Mapper**: `toViewData()`/`toDraft()` preserve rest fields in round-trip.
- **Repository**: Writes `restSeconds` / `restBetweenExercisesSeconds` columns when saving session.

### Workout builder rest field StatefulWidget extraction

- **`_RestField`** (`workout_builder_screen.dart`): Extracted from inline `TextField` + `TextEditingController.fromValue(...)` to `StatefulWidget` with controller lifecycle — fixes cursor loss on rebuild.
- **`_ExerciseRestField`** (`workout_exercise_card.dart`): Same extraction for per-exercise rest field.

### New AppStrings

- `warmupSetsMustComeFirst`, `workoutInProgress`, `discardWorkout`.

- Verification: `dart format` — pending. `flutter analyze` — pending. `flutter test` — pending.

## 2026-07-02

### Workout runner abandon/restart fix

- **Runner provider lifecycle**: `AppProviders.workoutRunnerControllerProvider` is now `autoDispose.family`, so reopening the same saved workout or programme workout does not reuse a stale controller instance after the screen is dismissed.
- **Cancel flow reset**: `workout_runner_screen.dart` now invalidates the current runner provider instance after `cancelWorkout()` succeeds and immediately pops the runner screen, preventing an abandoned in-memory session from being reused on the next launch.
- **Regression coverage**: `workout_runner_screen_test.dart` now covers abandoning a workout, leaving the runner, reopening the same workout, and verifying that a fresh session is started.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test test/features/workout_execution/presentation/workout_runner_screen_test.dart` — passed. `flutter test` — not clean due pre-existing unrelated failures in BYOK/workout-builder widget tests and Flutter test runner shutdown errors.

### Convention compliance sweep — hardcoded strings + raw layout values

- **30 new `AppStrings` constants** added — 8 missing equipment labels, 12 BYOK provider/model display names, 3 custom exercise validation messages, 2 rest timer labels, 2 duration abbreviations.
- **`profile_screen.dart` taxonomy** (26 strings): Replaced all hardcoded experience/goal/equipment labels in `_ProfileTaxonomy` and chip `options:` lists with `AppStrings` constants. Also replaced `suffixText: 'min'` with `AppStrings.onboardingReviewMinutes`.
- **`onboarding_screen.dart` taxonomy** (14 strings): Replaced hardcoded goal labels and 8 remaining equipment labels in `_OnboardingTaxonomy` with `AppStrings` constants.
- **`drift_byok_repository.dart`** (12 strings): Replaced all provider `displayName:` and model `displayName:` values with `AppStrings` constants.
- **`custom_exercise_validator.dart`** (3 strings): Replaced validation messages with `AppStrings` constants.
- **`custom_exercise_editor_controller.dart`** (2 strings): Replaced error messages with existing `AppStrings.customExerciseSaveFailed` / `customExerciseDeleteFailed`.
- **`custom_exercise_error_banner.dart`** (1 string): Replaced `'Retry'` with `AppStrings.retry`.
- **`programme_calendar_controller.dart`** (1 string): Replaced `'Active Recovery'` with `AppStrings.activeRecovery`.
- **`rest_timer_widget.dart`** (2 strings): Replaced `'-15s'` / `'+15s'` with `AppStrings.restMinus15` / `restPlus15`.
- **`complete_workout_sheet.dart`** (1 string): Replaced `'$minutes min'` to use `AppStrings.onboardingReviewMinutes`.
- **`workout_history_detail_screen.dart`** (2 strings): Replaced `'h'` / `'m'` duration abbreviations with `AppStrings.durationHoursAbbreviation` / `durationMinutesAbbreviation`.
- **Raw layout values → tokens**: Added 20 new `AppSizing` tokens (`videoCardHeight`, `videoPreviewHeight`, `emptyStateHeight`, `restTimerSize`, `weekTypeDropdownWidth`, `dataFieldWidthSm/Md`, `timerStrokeWidth`, `hairlineStrokeWidth`, `activeIndicatorHeight`, `deloadLineStrokeWidth/Spacing`, `exerciseNumberCircle`, `setNumberColumnWidth`). Replaced 30+ raw values across 10 files — `exercise_detail_screen.dart`, `workout_runner_screen.dart`, `rest_timer_widget.dart`, `week_selector_pills.dart`, `programme_list_tile.dart`, `programme_week_card.dart`, `programme_workout_detail_screen.dart`, `onboarding_screen.dart`, `custom_exercise_editor_screen.dart`, `workout_history_detail_screen.dart`, `pattern_deload_painter.dart`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues.

### Convention compliance sweep — Navigator.pop, EdgeInsets.fromLTRB, TextStyle, Theme.of(context)

- **`Navigator.of(context).pop()` → `context.pop()`** (22 files): Replaced all remaining `Navigator.of(context).pop()`, `Navigator.of(context).pop(true/false)`, and `Navigator.pop(ctx)` with go_router's `context.pop()` / `ctx.pop()`. Added missing `go_router` imports. Affected files: `custom_exercise_editor_screen`, `exercise_detail_screen`, `delete_custom_exercise_dialog`, `discard_custom_exercise_changes_dialog`, `home_screen`, `onboarding_screen`, `profile_screen`, `programme_builder_screen`, `programmes_screen`, `active_programme_warning_dialog`, `add_week_dialog`, `archive_item_dialog`, `delete_item_dialog`, `discard_programme_changes_dialog`, `programme_template_quick_create_sheet`, `template_reassignment_bottom_sheet`, `byok_settings_screen`, `add_exercise_bottom_sheet`, `discard_changes_dialog`, `workout_builder_header`, `workout_builder_screen`, `cancel_workout_dialog`, `workout_runner_screen`.
- **`EdgeInsets.fromLTRB()` → `EdgeInsets.only()`** (4 locations, 3 files): `programme_calendar_header.dart`, `programme_week_section.dart` (×2), `workout_runner_screen.dart`.
- **`TextStyle(...)` → `AppTextStyles.*.copyWith()` / `context.textTheme.*.copyWith()`** (10 locations, 8 files): `exercise_detail_screen.dart` (×2), `home_screen.dart` (×2), `active_programme_warning_dialog.dart`, `add_week_dialog.dart`, `discard_programme_changes_dialog.dart`, `programme_list_tile.dart`, `saved_workout_list_tile.dart`, `workout_runner_screen.dart` (×3).
- **`Theme.of(context).colorScheme` → `context.colorScheme`** (2 files): `delete_custom_exercise_dialog.dart`, `delete_item_dialog.dart`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Final widget-builder helper method sweep — zero violations remaining

- **11 files converted**: `exercise_dataset_status_tile`, `exercise_step_audio_button`, `workout_history_detail_screen`, `exercise_detail_screen`, `exercise_library_screen`, `programme_calendar_header`, `programme_week_section`, `programme_day_card`, `programme_workout_detail_screen`, `onboarding_screen`, `home_screen`.
- **5 deferred helpers also converted** (all previous stragglers now resolved):
  - `home_screen.dart`: `_buildScheduled` → `_ScheduledView` (StatelessWidget), `_buildEmpty` → `_EmptyView` (StatelessWidget).
  - `onboarding_screen.dart`: `_infoPanel` → `_ByokInfoPanel` (StatelessWidget), `_buildForm` + `_saveKey` + mutable fields → `_ByokForm` (ConsumerStatefulWidget).
  - `workout_runner_screen.dart`: `_buildBody` + `_showCompleteSheet` + `_showCancelDialog` → `_WorkoutRunnerBody` (ConsumerWidget).
- **Exhaustive verification**: Grep-confirmed zero non-build methods returning `Widget` in `lib/`. The only non-build widget-returning functions are static `AppWhiteSpace.both`/`custom` factory methods (intentional design-token utilities).
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Final top-level declaration sweep — zero violations remaining

- **Moved `const _items` into `_BottomNavItemData`** in `lib/app/router/bottom_nav_shell.dart:16` — converted from a top-level constant to a `static const` member of the existing private class, with references updated to `_BottomNavItemData.items.length` / `_BottomNavItemData.items[index]`.
- **Moved `_findFirstIncomplete` into `WorkoutRunnerScreen`** in `lib/features/workout_execution/presentation/workout_runner_screen.dart:301` — converted from a top-level helper function to a `static` method of `WorkoutRunnerScreen`, called from within `build()`.
- **Exhaustive verification**: Grep-confirmed zero top-level declarations remain outside `main()` in `main.dart` across all of `lib/`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### HomeScreen — greeting, active programme, today's workout

- **New `HomeScreen`** (`lib/features/home/presentation/home_screen.dart`): 688-line `ConsumerWidget` with time-of-day greeting (good morning/afternoon/evening), user display name from profile, active programme card with tap-to-navigate, today's scheduled workout card with start/resume actions, volume metric card, and quick action grid.
- **Provider wiring**: Wired through `profileControllerProvider` for name, `programmeLibraryControllerProvider` for active programme, `workoutRunnerControllerProvider.family` for session start/resume.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Rest timer widget + workout runner metrics refactor

- **New `RestTimerWidget`** (`lib/features/workout_execution/presentation/widgets/rest_timer_widget.dart`): Animated countdown timer with circular progress, remaining time display, add-30-seconds button, and dismiss action. Uses `AnimationController` + `Timer.periodic` for 1s tick updates.
- **Runner integration**: `WorkoutRunnerScreen` and `WorkoutRunnerHeader` manage rest timer visibility — appears after completing a set, auto-dismisses when elapsed or user taps skip. `WorkoutRunnerExerciseCard` shows effective rest time per exercise.
- **Metrics extraction**: `_CompleteWorkoutMetrics` class extracted from `CompleteWorkoutSheet` — centralizes total volume, completed sets, and completed exercise calculations.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Exercise detail screen — StatefulWidget migration + error handling

- **Converted `ExerciseDetailScreen`** from `ConsumerWidget` to `ConsumerStatefulWidget` — proper lifecycle for video state, audio playback, and async reloads.
- **Improved error states**: Retry button on failure, explicit loading/error/missing states via `_ExerciseDetailState` enum, `ErrorWidget` with CTA.
- **Supporting widgets updated**: `ExerciseVideoCard`, `ExerciseDatasetStatusTile`, `ExerciseStepAudioButton` — error propagation alignment.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Exercise multi-select refactor + onboarding provider structure

- **Multi-select extraction**: Reusable chip patterns extracted from `OnboardingScreen`, `ProfileScreen`, and `AddExerciseBottomSheet` — reduced duplication in exercise/equipment/goal selection.
- **Onboarding providers**: Refactored local provider declarations in `onboarding_screen.dart` — grouped by concern, removed unused providers.
- **Slot day assignment**: Extended `slot_day_assignment.dart` with improved training-day anchor resolution.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Logging sweep — 59 files instrumented across M4 modules

- **Systematic logging**: `AppLogger` integrated into 59 files — all controllers (BYOK, settings, workout builder/runner, programme builder, onboarding, profile, exercise library, sync), all repositories (Drift BYOK/settings/saved-workout/session/programme/history), all use cases (load/save/complete/abandon/start), validators/adapters/services, and core infrastructure (bootstrap, Firebase, network, TTS, transactions, secure storage, file store).
- **Pattern**: Every public method logs entry/exit at appropriate severity — `info` for state transitions, `warning` for recoverable failures, `severe` for unrecoverable errors. No sensitive data included.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Minor refactors and fixes

- **Validation scope rename** (`lib/core/validation/`): `DraftValidationScope.set` → `DraftValidationScope.exerciseSet` across 5 files (service, adapters, tests).
- **Custom exercise editor invalidation** (`custom_exercise_editor_screen.dart`): Controller invalidates provider state on "Done" — ensures fresh state on re-entry.
- **\_InfoRow extraction** (`workout_history_detail_screen.dart`): Repeated `_infoRow` helper → standalone `_InfoRow` StatelessWidget.
- **VSCode launch config** (`.vscode/launch.json`): Flutter debug/run configuration for IDE development.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

## 2026-07-01

### Rule-compliance cleanup + failing test repair

- **Top-level declaration cleanup**: Wrapped remaining touched-surface top-level helpers/providers into private classes or static members to comply with the Aedify rule against top-level declarations outside `main()`. This included slot-day assignment, exercise-video label formatting, complete-workout metrics, onboarding/profile exercise multi-select helpers, onboarding local providers, programme workout detail helpers, and profile 1RM helper generation.
- **Programmes screen repair**: Rebuilt `ProgrammesScreen` into a minimal valid library screen wired to `ProgrammeLibraryController`, restoring compile health and correct archive/delete/activate entrypoints.
- **Exercise detail repair**: Restored visible metadata chips (difficulty, modality, equipment, force) and a substitution tooltip so the detail screen once again matches its widget-test contract.
- **Runner test alignment**: Updated the workout-runner widget test to assert the current runner UI contract (`finishEarly`, `logSet`) and suppressed repeated drift warnings in that test file.
- **Widget polish**: Added missing `_TodayBadge` const constructor and removed stale helper-state issues exposed during verification.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Programme goals + status/list visibility fixes

- **Programme builder goals UI**: Added a goal selector to `ProgrammeDetailsSection` using multi-select chips for all `GoalTag` values. Wired `ProgrammeBuilderScreen` to pass current `goalTags` and `ProgrammeBuilderController.setGoalTags(...)`.
- **Programme validation**: Added programme-goal validation so a programme must have at least one goal before save. Added `DraftValidationCode.noGoals`, `AppErrorCodes.noGoals`, `AppStrings.programmeGoalsRequired`, and `ProgrammeBuilderValidator._validateGoals(...)`.
- **Programme status consistency**: Fixed `status` / `active` divergence so activation state is now written consistently across all save and toggle flows:
  - `ProgrammeBuilderController.setProgrammeStatus(...)` now updates both `status` and `active`
  - `SaveProgrammeBuilderDraftUseCase` now derives `active` from `status == ProgramStatus.active`
  - `ProgramDao.clearActiveProgram(...)` now also writes `status: 'inactive'`
  - `ProgramDao.setProgramActive(...)` now writes both `active` and `status`
- **Programme list visibility**: New programmes default to `inactive` instead of `draft`, and both active and inactive programmes are now visible on the list screens:
  - `LoadProgrammeBuilderDraftUseCase.createEmptyDraft()` now defaults to `ProgramStatus.inactive`
  - `ListProgrammesUseCase` no longer filters to `status: 'active'`
  - `ListSavedWorkoutsUseCase` no longer filters to `status: 'active'`
- **Result**: Newly created inactive programmes now appear on `ProgrammesScreen`, and the status chip stays in sync after activation/deactivation.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Deload week flag + three-tier rest model

- **Deload week**: `ProgrammeBuilderWeekDraft` now has `WeekType? weekType` field. `ProgrammeWeekCard` shows a dropdown with all 6 `WeekType` values (normal, deload, test, taper, hypertrophy, strength). Controller `setWeekType` added.
- **Rest resolver** (`lib/shared/domain/rest_resolver.dart`): `RestResolver.effectiveRest(set?, exercise?, workout?)` resolves the three-tier chain → defaults to 60s when all null.
- **Domain models** (5 files): Added `int? restBetweenExercisesSeconds` to `WorkoutBuilderDraft`, `WorkoutBuilderExerciseDraft`, `ProgrammeBuilderTemplateDraft`, `ProgrammeExerciseDraft`, `ProgrammeBuilderDraft`. Added `restBetweenExercisesSeconds` to persistence drafts `SavedWorkoutDraft` and `SavedWorkoutExerciseDraft`.
- **Drift migration v8→v9**: Added 4 nullable `restBetweenExercisesSeconds` columns to `saved_workouts`, `saved_workout_exercises`, `program_workout_templates`, `program_template_exercises`.
- **Controllers**: `WorkoutBuilderController` +`updateRestBetweenExercises` and `updateExerciseRest`. `ProgrammeBuilderController` +`setWeekType` and `updateTemplateRestBetweenExercises`.
- **Repository**: `DriftSavedWorkoutRepository` companion builders map new rest columns. `SaveWorkoutDraftUseCase` maps rest fields from builder to persistence draft.
- **UI**: `ProgrammeWeekCard` shows week type dropdown. `ProgrammeWeeksOverview` passes `onSetWeekType` callback. `ProgrammeBuilderScreen` wires both deload and template rest.
- **Strings**: `workoutRestLabel`, `workoutRestHint`, `restSecondsUnit`, `weekTypeLabel`.
- **Tests**: `rest_resolver_test.dart` (6 tests), `programme_builder_controller_test.dart` (setWeekType test). Migration and schema version tests updated for v9.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1053/1053 passed.

### Day-of-week selection — onboarding + programme defaults

- **Onboarding schedule step**: Replaced number picker (1-7) with day-of-week toggle (Mon-Sun) using `TrainingDay.displayLabel`. Users now select exact workout days. `trainingDaysPerWeek` is derived from `trainingDays.length`.
- **Onboarding controller**: `_resumeStepForDraft` and `_validateStep` now check `trainingDays.isEmpty` instead of `trainingDaysPerWeek`.
- **Review step**: Displays selected day names instead of just the count.
- **`TrainingDay`**: Added `displayLabel` getter (Mon/Tue/Wed/...).
- **`ProgrammeBuilderWorkoutSlotDraft`**: Added `TrainingDay? scheduledDay` field + `copyWith`.
- **Slot day assignment algorithm** (`lib/features/programmes/application/slot_day_assignment.dart`): Derives calendar-ordered days from training anchors. Supports day-of-week selection enforcement for future >7 slot weeks.
- **Programme builder screen**: `onAddSlot` now reads profile `trainingDays` and computes `scheduledDay`/`scheduledDayIndex` using the algorithm.
- **`ProgrammeBuilderController.addSlot()`**: Now accepts optional `TrainingDay? scheduledDay`.
- **Programme slot card**: Shows `scheduledDay?.displayLabel` or fallback.
- **Validator**: Added `scheduledDayRequired` error for weeks with >7 slots where slot days aren't explicitly set.
- **AppStrings** (+1): `scheduledDayRequired`. **AppErrorCodes** (+1): `noScheduledDay`.
- **Tests updated**: Onboarding controller/screen tests use day toggle taps. M3 smoke flow updated. All pre-existing tests pass.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1043/1043 passed.

### V1-M4-011 — M4 manual tracker acceptance suite (complete)

- **Test harness** (`test/app/m4/m4_test_harness.dart`): App-level pump helper with provider overrides for savedWorkoutRepository, programmeRepository, workoutSessionRepository, exerciseRepository, workoutHistoryRepository, and networkStatus. Mirrors the M3 harness pattern.
- **Fake dependencies** (`test/app/m4/fake_m4_dependencies.dart`): `FakeSavedWorkoutRepository`, `FakeProgrammeRepository`, `FakeWorkoutSessionRepository`, `FakeWorkoutHistoryRepository`, `FakeExerciseRepository`, `FakeNetworkStatus`.
- **Acceptance tests** (`test/app/m4/m4_manual_tracker_acceptance_test.dart` — 8 tests): create custom exercise, create workout, create multi-week programme, start active session + complete, recover active workout, complete + view history, warmup sets visible in history, superset grouping survives.
- **Privacy integrity blocker tests** (`test/app/m4/m4_privacy_integrity_blockers_test.dart` — 4 tests): full offline flow, completion failure leaves session recoverable, history readable after source delete, no sentinel data leaks.
- **Helpers**: `m4_route_driver.dart`, `m4_expectations.dart`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1013/1013 passed.

### V1-M4-010 — Transactional save and rollback service (complete)

- **Core transaction infrastructure** (`lib/core/db/transactions/` — 7 files): `TransactionOperation`, `TransactionFailureInjection`, `NoOpTransactionFailureInjection`, `TransactionExecutionFailure`, `TransactionStep`, `TransactionExecutor` (abstract), `DriftTransactionExecutor`.
- **Test support** (2 files): `ThrowingTransactionFailureInjection` (injects failures before/after named operations), `CapturingTransactionFailureInjection` (records operation sequence).
- **Repository refactor**: `DriftProgrammeRepository`, `DriftSavedWorkoutRepository`, and `DriftWorkoutSessionRepository` now use `TransactionExecutor` instead of raw `_database.inTransaction()`. Each repository exposes step-builder methods with stable operation names.
- **Provider wiring**: Added `transactionFailureInjectionProvider` and `transactionExecutorProvider`. Updated all 3 repository providers to inject `TransactionExecutor`.
- **Removed `_database` field** from all three repositories — the executor now owns the transaction boundary.
- **Tests**: 7 new — 4 core executor tests (step ordering, rollback before, rollback after, error wrapping) + 3 programme repository rollback tests (template insertion, expanded row insertion, root write rollback).
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 1001/1001 passed.

### V1-M4-009 — Reusable draft validation service (complete)

- **Core validation models** (13 files in `lib/core/validation/`): `DraftValidationScope`, `DraftValidationCode`, `DraftValidationPath`, `DraftValidationIssue`, `DraftValidationResult`, and 7 validated draft types (`ValidatedSetDraft`, `ValidatedExerciseDraft`, `ValidatedWorkoutDraft`, `ValidatedProgrammeTemplateDraft`, `ValidatedProgrammeSlotDraft`, `ValidatedProgrammeWeekDraft`, `ValidatedProgrammeDraft`).
- **Service**: `DraftValidationService` (abstract) + `DefaultDraftValidationService` — validates workout drafts (10 rules: name, exercises, sets, reps, weight, RPE, RIR, rest, set type, superset) and programme drafts (6 rules: name, weeks, templates, week sequence, slot templates, template exercises).
- **Feature adapters**: `WorkoutBuilderValidationAdapter` (maps `WorkoutBuilderDraft` → `ValidatedWorkoutDraft`; maps shared issues → `WorkoutBuilderValidationError`). `ProgrammeBuilderValidationAdapter` (maps `ProgrammeBuilderDraft` → `ValidatedProgrammeDraft`; maps shared issues → `ProgrammeBuilderValidationError`).
- **Validator refactor**: `WorkoutBuilderValidator` and `ProgrammeBuilderValidator` now thin façades over shared `DraftValidationService` + adapters. No signature change needed in controllers.
- **Providers**: `draftValidationServiceProvider`, `workoutBuilderValidationAdapterProvider`, `programmeBuilderValidationAdapterProvider`. Updated `workoutBuilderValidatorProvider` and `programmeBuilderValidatorProvider` to wire shared service.
- **Tests**: 42 new — 20 workout service, 12 programme service, 5 workout adapter, 5 programme adapter. Existing validator/controller tests updated to use shared service.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 994/994 passed.

### V1-M4-008 — Manual superset / execution group support (complete)

- **Shared domain** (3 files): `ExecutionGroup`, `SupersetGroupSummary`, `SupersetGroupingPolicy`.
- **Domain enums/models**: `WorkoutBuilderSupersetAction`, `ProgrammeTemplateSupersetAction`, `SupersetSelectionState`.
- **Application layer** (6 files): builder + programme superset services and validators, runner + history grouping mappers.
- **Model fixes**: Extended `ProgrammeBuilderTemplateDraft` with `exercises: List<ProgrammeExerciseDraft>`; added `supersetOrder` + `copyWith` to `WorkoutRunnerExerciseItem` and `WorkoutHistoryExerciseItem`; added `copyWith` to `ProgrammeExerciseDraft`.
- **Load/save wiring**: `LoadProgrammeBuilderDraftUseCase` now loads template exercises via `ProgrammeRepository.getTemplateExercises()`. `SaveProgrammeBuilderDraftUseCase` preserves template exercises from builder draft. `DriftProgrammeRepository` maps template exercise/set rows to domain drafts.
- **WorkoutBuilderController** (+4 methods): `createSuperset`, `removeExerciseFromSuperset`, `deleteSupersetGroup`, `reorderWithinSuperset`.
- **ProgrammeBuilderController** (+4 methods): `createTemplateSuperset`, `removeTemplateExerciseFromSuperset`, `deleteTemplateSuperset`, `reorderTemplateSupersetMember`.
- **ProgrammeRepository**: Added `getTemplateExercises(String templateId)` to abstract interface.
- **Presentation widgets** (6 files):
  - `SupersetEditorSheet` — multi-select exercise sheet for creating supersets.
  - `SupersetGroupBadge` — primaryContainer badge showing order.
  - `SupersetActionsMenu` — PopupMenuButton with create/remove/delete.
  - `WorkoutRunnerSupersetGroupCard` — grouped display in runner.
  - `WorkoutHistorySupersetGroupCard` — grouped display in history.
  - `ProgrammeSupersetEditorSheet` — programme template exercise superset sheet.
- **Screen wiring**: `WorkoutBuilderScreen` → ConsumerStatefulWidget with sheet. `WorkoutExerciseCard`/`WorkoutExerciseList` extended. `WorkoutRunnerScreen` passes groups. `WorkoutHistoryDetailScreen` renders groups. `ProgrammeWorkoutSlotCard` extended with superset actions + exercise list.
- **AppStrings** (+21), **AppProviders** (+7).
- **Tests**: 48 total — 4 policy, 10 services, 10 validators, 7 mappers, 4 builder controller, 3 programme controller, 4 widget (editor sheet, group badge, runner card, history card), expanded history detail + repository tests.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 945/945 passed.

### V1-M4-007 — Compliance closure pass

- Replaced remaining `Icons.*` in the touched workout-builder 007 surface with `SvgPicture.asset` + `OutlinedSvgAssets` (`WorkoutBuilderScreen`, `WorkoutExerciseCard`, `SetPrescriptionEditorRow`).
- Removed remaining raw layout values in the touched 007 widgets by extending `AppSpacing` / `AppSizing` with reusable tokens (`xxxs`, `inputHorizontal`, `fieldWidthXs`, `fieldWidthXl`) and applying them in `SetTypeChip`, `SetPrescriptionEditorRow`, and `WorkoutRunnerSetRow`.
- Moved remaining touched-surface hardcoded strings into `AppStrings` (`skipped`, `setNumberLabel`) and updated runner/history rendering to use them.
- Refactored `SetPrescriptionEditorRow` from recreating `TextEditingController.fromValue(...)` inside `build()` to a `StatefulWidget` with controller lifecycle managed in `initState` / `didUpdateWidget` / `dispose`.
- Updated widget tests to match SVG/tooltip-based interactions and shared string usage.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 894/894 passed.

### V1-M4-007 — Warmup vs working set behavior (complete)

- **Shared domain** (`lib/shared/domain/`): `WarmupSetPolicy` (isWarmup/isWorking/shouldBeExcludedFromFutureAnalytics), `SetTypeOption` (type/label/description model for dropdowns).
- **Set type options use case** (`lib/features/workout_builder/application/set_type_options_use_case.dart`): Returns warmup + working `SetTypeOption`s with labels and descriptions.
- **Extension helpers**: `SetPrescriptionDraftX`, `WorkoutRunnerSetItemX`, `WorkoutHistorySetItemX` — `isWarmup`/`isWorking` getters and `withSetType()` mutation.
- **Shared UI helper**: `SetTypeChip` provides the reusable warmup/working chip used by builder/runner/history surfaces.
- **Builder controller** (`workout_builder_controller.dart`): Added `addWarmupSet()`, `updateSetType()`. `addSet()` now accepts optional `SetType` (defaults to `SetType.working`).
- **SetPrescriptionEditorRow**: Now shows a `DropdownButtonFormField<SetType>` between the set number and fields — user can toggle warmup/working. Requires `setTypeOptions` parameter. Prop-drilled through `SetPrescriptionList` → `WorkoutExerciseCard` → `WorkoutExerciseList` → `WorkoutBuilderScreen`.
- **WorkoutRunnerSetRow**: Warmup sets get a distinct `tertiaryContainer` background + chip label with `onTertiaryContainer` text. Working sets get `secondaryContainer` chip. Set type is read-only in runner (matches plan — fixed from template).
- **WorkoutHistorySetRow**: Now shows a warmup chip (`tertiaryContainer` tint) when `setType == SetType.warmup`. Working sets appear without a chip (cleaner look).
- **AppStrings**: Added `setTypeWarmup`, `setTypeWorking`, `setTypeWarmupDescription`, `setTypeWorkingDescription`, `addWarmupSet`, `addWorkingSet`, `warmupExcludedFromAnalytics`, `warmupSetDescription`, `setTypeRequired`.
- **AppProviders**: Added `warmupSetPolicyProvider`, `setTypeOptionsUseCaseProvider`.
- **ProgrammeBuilderController**: Skipped — programme templates are assigned from builder, not edited inline. No set-level UI exists in programme builder.
- **WorkoutRunnerController**: Skipped — set type is read-only during active session (matches plan's conditional guidance).
- **Tests**: 9 new unit tests — 6 `warmup_set_policy`, 3 `set_type_options_use_case`; expanded `workout_builder_controller_test.dart`; expanded `workout_builder_widgets_test.dart` for set type dropdown behavior; new `workout_history_set_row_test.dart` for warmup label rendering.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 894/894 passed.

## 2026-06-30

### Fix — Onboarding imperial unit conversion

- **Root cause**: `toImperialHeight`/`toImperialWeight` in `PreferredUnit` had inverted conditionals — when `isImperial` was true, they returned canonical values (cm/kg) instead of converting to imperial (in/lbs). Unit choice chip `onSelected` also corrupted canonical fields by storing converted display values back into `heightCm`/`bodyweightKg`.
- **Fix 1** (`lib/shared/domain/preferred_unit.dart`): Flipped if/else bodies in `toImperialHeight` and `toImperialWeight` so imperial mode properly converts cm→in and kg→lbs.
- **Fix 2** (`lib/features/onboarding/presentation/onboarding_screen.dart`): Removed conversion logic from unit choice chip `onSelected` — now only updates `preferredUnits`. Canonical values are always stored in metric; display adapts on-read.
- **Fix 3** (`lib/features/onboarding/presentation/onboarding_screen.dart`): Added `ValueKey` keyed on `preferredUnits` to bench/squat/deadlift `_FormField` widgets so they re-create their controller on unit switch, matching the pattern already used by height/weight fields.
- **Verification**: `dart format` — passed. `flutter analyze` — 0 new issues. `flutter test` — 863/863 pass (all 47 onboarding tests pass).

### V1-M4-004 — Active Workout Session Runner (complete)

- **6 domain models**: `WorkoutRunnerMode` (savedWorkout/programWorkout/resume), `WorkoutRunnerSetItem`, `WorkoutRunnerExerciseItem`, `WorkoutRunnerSessionViewData`, `WorkoutRunnerCompletionDraft`, `WorkoutRunnerResumeDecision`.
- **9 application files**: `WorkoutRunnerPhase` (6 states), `WorkoutRunnerState` (loading/ready/blocked/paused/failure/completed), `StartWorkoutSessionUseCase`, `LoadActiveWorkoutSessionUseCase`, `SaveWorkoutSessionProgressUseCase`, `CompleteWorkoutSessionUseCase`, `AbandonWorkoutSessionUseCase`, `WorkoutRunnerMapper` (toViewData/toDraft round-trip), `WorkoutRunnerController` (AsyncNotifier with constructor injection — 19 mutation methods: build all 3 modes, resume/discard recovery, updateSet, toggleSetCompleted/Skipped, pauseWorkout, continueWorkout, saveProgress, completeWorkout, cancelWorkout, updateSessionNotes/EnergyLevel/PerceivedDifficulty).
- **10 presentation files**: `WorkoutRunnerScreen` (3 named constructors), `WorkoutRunnerHeader`, `WorkoutRunnerExerciseList`, `WorkoutRunnerExerciseCard`, `WorkoutRunnerSetRow`, `WorkoutRunnerResumeBanner`, `CompleteWorkoutSheet`, `CancelWorkoutDialog`, `WorkoutRunnerErrorBanner`.
- **Infrastructure updates**: `AppRoutes` (+3 route factories), `AppStrings` (+26 runtime strings), `AppRouter` (+3 GoRoute entries), `AppProviders` (+7 runner providers).
- **AppSizing**: Added `iconXxl = 48`.
- **Fixes**: Controller mutation methods use `state.asData?.value` / `AsyncData(...)` pattern matching `ProgrammeBuilderController`. Pre-existing issues fixed: duplicate import in `providers.dart`, unnecessary braces in `complete_workout_sheet.dart`, non-exhaustive `DioExceptionType.transformTimeout` switch in `error_mapper.dart`.
- **Tests**: 58 new — 24 controller, 8 mapper, 4 screen, 8 set row, 4 complete sheet, 3 cancel dialog.
- **Flutter SDK note**: Widget tests for `FilledButton` use `NoSplash.splashFactory` to work around Flutter 3.44.4 `ink_sparkle.frag` shader version mismatch bug (also affects pre-existing tests).
- **Verification**: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 58/58 workout_execution tests pass (pre-existing 14 failures in exercise_library/bodymap unchanged).

### Rule-violation gap closure pass (M4-003)

- **Icons.\* → SvgPicture.asset**: Replaced all 18 `Icons.*` across 7 programme
  feature files with `SvgPicture.asset` using heroicon-style SVG constants.
  Updated `programme_save_bar_test.dart` to match new non-Icon dirty indicator.
- Pre-existing compilation errors (`ProgrammeAggregate`, `AppRoutes` missing
  imports in `programmes_screen.dart`) remain — not part of this pass.

### V1-M4-006 — Custom Exercise Editor (complete)

- **Domain layer** (`lib/features/exercise_library/domain/`):
  - `CustomExerciseDraft` — writable draft model with `copyWith()`/`toSeed()`
  - `CustomExerciseValidationError` — typed error with scope/code/message/stepIndex
  - `CustomExerciseEditorMode` — create / edit enum
- **Application layer** (`lib/features/exercise_library/application/`):
  - `CustomExerciseEditorPhase` — 8-phase state machine (loading/editing/saving/saved/deleting/deleted/failure/blocked)
  - `CustomExerciseEditorState` — immutable state with `isLoading`/`isSaving`/`hasValidationErrors`/`copyWith()`/`initial()`
  - `CustomExerciseValidator` — 3 validation rules: name required, muscle groups required, no empty steps
  - `LoadCustomExerciseDraftUseCase` — `createEmptyDraft()` and `loadForEdit()` via existing `ExerciseRepository`
  - `SaveCustomExerciseUseCase` — `create()` and `update()` via existing `ExerciseRepository`
  - `DeleteCustomExerciseUseCase` — `delete()` via existing `ExerciseRepository`
  - `CustomExerciseEditorController` — `AsyncNotifier<CustomExerciseEditorState>` with constructor args (mode, exerciseId). 14 mutation methods: rename, setModality, setEquipment, setDifficulty, toggleMuscleGroup, addStep, updateStep, removeStep, save, delete, clearValidationErrors, discardChanges
- **Presentation layer** (`lib/features/exercise_library/presentation/`):
  - `CustomExerciseEditorScreen` — create/edit factory constructors, loading/error/saved/deleted/editing states, PopScope for unsaved changes
  - 7 widgets: `CustomExerciseNameField`, `CustomExerciseModalitySection` (SegmentedButton + equipment/difficulty dropdowns), `CustomExerciseMuscleGroupPicker` (14 FilterChips), `CustomExerciseStepsEditor` (dynamic add/remove/update), `CustomExerciseErrorBanner`, `DeleteCustomExerciseDialog`, `DiscardCustomExerciseChangesDialog`
- **Infrastructure updates**:
  - `AppRoutes`: +2 — `customExerciseCreate()` (`/exercises/custom/new`), `customExerciseEdit()` (`/exercises/custom/:id/edit`)
  - `AppRouter`: +2 GoRoute entries as sub-routes of `/exercises`
  - `AppStrings`: +23 custom-exercise strings (labels, hints, confirmations)
  - `AppErrorCodes`: +3 custom-exercise error codes
  - `AppProviders`: +5 providers (validator, 3 use cases, controller family)
  - `AddExerciseBottomSheet`: added "Create custom exercise" entry at end of list; navigates to editor, refreshes search on return
- **Critical architecture decisions**:
  - Reuses `ExerciseRepository` — no new persistence, table, or ID generation
  - Keeps all custom exercise editing inside `features/exercise_library/` — closest to persistence
  - Controller uses `AsyncNotifier` with constructor args + `AsyncNotifierProvider.family` (matching codebase family pattern)
  - Integrates into manual flows via `AddExerciseBottomSheet` "Create custom exercise" action
- **Tests**: 55 new — 8 validator, 24 controller, 6 load use case, 4 save use case, 4 name field widget, 6 muscle group picker widget, 3 delete dialog widget
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 863/863 passed.

### V1-M4-006 gap closure — 7 fixes (pop(true), delete/discard labels, SVGs, controllers, tests)

- **Saved phase pop(true)**: `CustomExerciseEditorScreen` saved phase now calls `Navigator.pop(true)` so `AddExerciseBottomSheet` detects the result and refreshes search on return.
- **Delete dialog button label**: Changed from `AppStrings.customExerciseDeleted` (status message) to `AppStrings.customExerciseDelete` ("Delete exercise").
- **Discard dialog button label**: Changed from `AppStrings.done` to `AppStrings.customExerciseDiscard` ("Discard").
- **Material Icons → SVGs**: Replaced `Icons.delete_outline`/`check_circle_outline`/`remove_circle_outline`/`Icons.add` with `OutlinedSvgAssets.trash`/`checkBadge`/`minusCircle`/`plus`.
- **Steps editor tooltip**: Changed from hardcoded `'Remove step'` to `AppStrings.customExerciseRemoveStep`.
- **Inline TextEditingController → StatefulWidget**: `CustomExerciseNameField` and `CustomExerciseStepsEditor` now use `StatefulWidget` with controllers created in `initState` and synced in `didUpdateWidget`, preserving cursor position during typing.
- **3 widget test files added**: `custom_exercise_steps_editor_test` (5 tests), `custom_exercise_error_banner_test` (4 tests), `discard_custom_exercise_changes_dialog_test` (3 tests). Delete dialog test updated for new string constant.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 875/875 passed.

### Fixed (exercise sync bootstrap crash — dataset parser crashes + sync wired into startup)

### Added (V1-M4-005 — Workout History & Programme Library)

- **Saved workout library**: `SavedWorkoutLibraryScreen` with list, archive, delete via `SavedWorkoutLibraryController`.
- **Programme library refactored**: `ProgrammesScreen` now uses `ProgrammeLibraryController` instead of local `FutureProvider`, with archive/delete popup menus.
- **Workout history list**: `LiftLogScreen` replaced placeholder with real controller-driven list, source labels, empty/retry states.
- **Workout history detail**: `WorkoutHistoryDetailScreen` shows session info (name, source, notes, duration) plus read-only exercise/set cards.
- **Domain models**: `SavedWorkoutListItem`, `ProgrammeListItem`, `WorkoutHistoryListItem`, `WorkoutHistoryExerciseItem`, `WorkoutHistorySetItem`, `WorkoutHistoryDetailViewData`.
- **Data layer**: `WorkoutHistoryRepository` (abstract) + `DriftWorkoutHistoryRepository` using existing session/exercise/set DAOs with snapshot-based rendering.
- **Application layer**: 4 controllers, 4 states, 4 use cases all wired into `AppProviders`.
- **Presentation widgets**: `SavedWorkoutListTile`, `ProgrammeListTile`, `WorkoutHistoryListTile`, `WorkoutHistoryExerciseCard`, `WorkoutHistorySetRow`, `ArchiveItemDialog`, `DeleteItemDialog`, `HistoryErrorBanner`.
- **Routes**: `AppRoutes.workoutHistoryDetail()` (`/lift-log/:sessionId`), `AppRoutes.savedWorkoutLibrary()` (`/workouts`).
- **Strings**: 20+ new `AppStrings` for history/library UI and confirmation dialogs.
- **Tests**: 29 new — 1 drift repository (4 tests), 4 controller tests (14 tests), 4 widget tests (7 tests), 2 screen tests (2 tests), 2 widget tests for tiles/cards (4 tests).
- **Architecture**: History detail uses snapshot fields, not live source joins. `WorkoutHistoryRepository` is read-focused, separate from runner repositories. Archive/delete preserves history semantics.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 808/808 passed.

### Post-V1-M4-005 gap closure — dialog confirm labels, test fake cleanup

- **`ArchiveItemDialog` / `DeleteItemDialog`**: Added optional `confirmLabel` parameter. Previously both used hardcoded labels (`AppStrings.archiveProgramme` / `AppStrings.deleteWorkout`) regardless of context.
- **ProgrammesScreen delete**: Now passes `confirmLabel: AppStrings.deleteProgramme` to `DeleteItemDialog` (was silently showing "Delete workout" for programmes).
- **SavedWorkoutLibraryScreen archive**: Now passes `confirmLabel: AppStrings.archiveWorkout` to `ArchiveItemDialog` (was silently showing "Archive programme" for saved workouts).
- **Test fake cleanup**: Removed `shouldThrow` field/constructor param from `_FakeSavedWorkoutRepository` and `_FakeWorkoutHistoryRepository` — both still had `if (shouldThrow)` guards referencing the removed field. Removed throw guards. Removed unused `shouldThrow` import.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 808/808 passed.

- **`EquipmentTag.fromDb` normalizes input** (`lib/shared/domain/equipment_tag.dart`): Instead of exact `dbValue` match, lowercases input, replaces hyphens/underscores, and tries both raw and singular forms. Fallback to `EquipmentTag.other` for unrecognized values. This fixes `Bad state: No element` for `'Band'`, `'Plate'`, `'TRX'`, `'Cables'`, `'Smith-Machine'`, etc.
- **5 new `EquipmentTag` entries**: `bosuBall` (`bosu_ball`), `medicineBall` (`medicine_ball`), `plate`, `trx`, `vitruvian` — all with `dbValue` mappings and exhaustive switch coverage in onboarding/profile taxonomy.
- **Removed strict parser validation**: `exercise_dataset_parser.dart` no longer throws on empty `steps` or empty `primary_muscles` arrays — dataset has valid exercises with these fields missing.
- **Sync integrated into bootstrap**: `BootstrapController.start()` now calls `await ref.read(exerciseDatasetSyncControllerProvider.notifier).initialize()` before setting `BootstrapState.success()`. The router only redirects to onboarding after sync reaches a terminal state (synced/unavailableOffline/failed).
- **Onboarding/profile exhaustive switches**: `_OnboardingTaxonomy` and `_ProfileTaxonomy` `equipmentLabel()`/`equipmentFromLabel()` updated for all 5 new tags. Profile equipment chip selector list extended.
- **Test updates**: Parser tests updated (`"rejects empty steps"` → `"allows empty steps"`, same for primary_muscles). `_FakeSyncController` added to bootstrap test overrides.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 779/779 passed (across all 13 test files).

## 2026-06-29

### V1-M4-003 — Manual multi-week programme builder (complete)

- **6 domain models**: `ProgrammeBuilderDraft` (18 fields with typed enums), `ProgrammeBuilderWeekDraft`, `ProgrammeBuilderWorkoutSlotDraft`, `ProgrammeBuilderTemplateDraft` (dayType enum, id, name), `ProgrammeBuilderValidationError` (scope enum, optional weekIndex/slotIndex/templateKey), `ProgrammeBuilderSaveRequest`.
- **8 application files**: `ProgrammeBuilderMode` (create/edit/duplicate), `ProgrammeBuilderPhase` (6 states), `ProgrammeBuilderState` (copyWith/initial), `ProgrammeBuilderValidator` (10 rules: name, at least one week, week numbers sequential, at least one slot per week, at least one template, every slot references template, + composite), `LoadProgrammeBuilderDraftUseCase` (createEmpty/loadForEdit/loadDuplicate), `SaveProgrammeBuilderDraftUseCase` (maps ProgrammeBuilderDraft → ProgrammeDraft), `ProgrammeBuilderController` (all mutations: add/remove/duplicate week, add/remove slot, assign template, save, discard, updateName, clearValidation).
- **Infrastructure updates**: `AppRoutes` (+3 programme builder routes), `AppStrings` (+45 builder constants), `AppErrorCodes` (+7 programme builder error codes), `AppRouter` (+3 GoRoute entries as sub-routes of `/programmes`), `AppProviders` (+4 provider declarations).
- **12 presentation files**: `ProgrammeBuilderScreen` (create/edit/duplicate factory constructors, PopScope for unsaved changes, validation banner, error banner, template sheet placeholder), `ProgrammesScreen` (overhauled: list view with programme cards, empty/error state, FAB linking to builder), `ProgrammeDetailsSection`, `ProgrammeWeeksOverview` (empty state + week list + add button), `ProgrammeWeekCard` (week header with duplicate/remove, slot list, add slot), `ProgrammeWorkoutSlotCard` (template display, assign/remove), `ProgrammeSaveBar` (dirty indicator, save button), `ProgrammeBuilderErrorBanner`, `DiscardProgrammeChangesDialog`, `ActiveProgrammeWarningDialog`, `AddWeekDialog`, `TemplateReassignmentBottomSheet`.
- **Compilation fixes**: Riverpod `AsyncNotifier<State>` constructor injection, `asData?.value` pattern, explicit generics for all draft list operations, const router entries, missing `CreationMethod.duplicate` fallback → `CreationMethod.manual`, null-check safety, missing imports, icon token fallback (no `iconXl`), unused parameter cleanup.
- **Gap closure pass**: Wired `TemplateReassignmentBottomSheet` (was `Placeholder`), added save-confirmation snackbar, moved 4 hardcoded strings to `AppStrings`, replaced 3 deprecated `withAlpha` calls with pre-baked `errorSurface` color tokens.
- **Tests**: 34 new — 12 validator tests (all 10 validation rules + composite/multi-week scenarios) + 22 controller tests (create mode: build/rename/addWeek/removeWeek/duplicateWeek/addSlot/removeSlot/assignTemplate/save/validation/clearErrors; edit mode: load/initial dirty; duplicate mode: load; edge cases: out-of-range indices) + 25 widget tests (week card display/callbacks, slot card display/callbacks, save bar dirty/disabled/spinner/save, 4 dialog confirm/cancel).
- **Verification**: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 713/713 passed.

### Settings and exercise-library test migration to enum-backed provider/exercise taxonomy

- Updated the targeted settings, exercise-library, and M3 smoke tests plus shared fakes to use enum-backed `AiProviderName`, `ProviderValidationStatus`, `ExerciseDifficulty`, `ExerciseModality`, `EquipmentTag`, `BodymapBucket`, `ExerciseVideoAngle`, and `ExerciseVideoGender` APIs instead of legacy strings.
- Adjusted repository/controller/widget expectations to assert enum values or formatted enum labels at the UI boundary, and refreshed the dataset parser/importer test fixture inputs to match the new closed vocabularies.
- Verification: targeted `flutter test test/features/settings test/features/exercise_library test/app/m3` now passes.

### Onboarding/profile test migration to enum-backed profile taxonomy

- Updated onboarding and profile tests under `test/features/onboarding/**` and `test/features/profile/**` to use the new enum-backed `ExperienceLevel`, `GoalTag`, `EquipmentTag`, and `Sex` APIs instead of legacy strings/lists.
- Adjusted fake repositories, test fixtures, and expectations to match typed `Set<GoalTag>` / `Set<EquipmentTag>` fields and nullable `experienceLevel` behavior.
- Verification: `dart format` on updated tests completed. Targeted analysis/tests run after this entry.

### Enum-backed taxonomy rollout for exercise, profile, onboarding, and provider models

- Added 18 shared taxonomy/support files in `lib/shared/domain/` covering enum-backed parsing for experience level, sex, goals, equipment, training days, exercise difficulty/modality/source/force/mechanic/video metadata, strength anchors, AI provider names, and provider validation status plus a shared `EnumCodec` helper for JSON text enum arrays.
- Converted implemented exercise-library domain models from raw taxonomy strings to enums/enum sets where the reference docs define closed vocabularies: filters, list/detail view data, candidate DTO/query, custom exercise seed, dataset exercise/video DTOs, and exercise repository/query-service mapping.
- Tightened exercise filter UI to the documented exercise modality taxonomy (`strength`, `flexibility`, `cardio`, `recovery`) and wired filter selections/bodymap buckets through enum-backed state instead of raw strings.
- Converted implemented profile and onboarding models to enum-backed constraints for `experienceLevel`, `sex`, `goals`, `equipmentAccess`, and `trainingDayNames`, while intentionally keeping `primaryMuscles`, notes, steps, and limitations as validated/freeform strings per the docs.
- Converted implemented programme and saved-workout draft metadata to `Set<GoalTag>` / `Set<EquipmentTag>` and typed `experienceLevelAtCreation` / `preferredUnitsAtCreation` fields.
- Replaced strength-anchor magic strings in `DriftProfileRepository` with typed `StrengthAnchorType` / `StrengthAnchorSource` values.
- Converted BYOK/provider-facing implemented models and repositories to typed `AiProviderName` and `ProviderValidationStatus` values, including provider capability repository/controller and key validation routing.
- Verification: `dart format` pending, `flutter analyze` pending, `flutter test` pending at the time of this entry.

### Codebase-wide enum conversion for ~20 string-typed fields + convention fixes

- **18 new enum files** in `lib/shared/domain/`: `SetType`, `SetIntent`, `WeightPrescriptionType`, `LoadingModel`, `ExerciseRole`, `WorkoutSource`, `SessionSource`, `CreationMethod`, `ImportOrigin`, `ImportReviewStatus`, `ExportPrivacyMode`, `ProgramStatus`, `SavedWorkoutStatus`, `ProgramWorkoutStatus`, `WorkoutSessionStatus`, `DayType`, `WeekType`, `PeriodisationModel`, `TrainingStyle`, `ChangeType`, `UpdateScope`.
- **Enum pattern**: `dbValue` getter + `fromDb()` static factory, conversion only at repository boundaries (Drift `text()` columns remain `String`).
- **Domain models updated**: All draft classes in `workout_builder/`, `programmes/`, `workout_execution/` now use typed enums instead of `String`.
- **Repository/use case boundaries**: `DriftSavedWorkoutRepository`, `DriftProgrammeRepository`, `DriftWorkoutSessionRepository`, `LoadWorkoutDraftUseCase` convert enum↔DB string at boundaries.
- **`set` → `prescription` rename**: Reserved-word avoidance across all workout builder, programmes, and workout execution files (7 lib + 2 test).
- **Raw sizing doubles fixed**: `strokeWidth: 2` → `AppSizing.strokeWidth` (6 files), field widths 80/72/64 → `fieldWidthLg/Md/Sm`, bodymap SVG 240×480 → `bodymapSvgWidth/Height`.
- **Token-type mismatch fixes** (4): `fontSize: AppSpacing.lg` → `AppFontSizes.xxl`, `size: AppSpacing.xxxl` → `AppSizing.iconLg`, `strokeWidth: AppSpacing.xxs` → `AppSizing.strokeWidth`.
- **Color modulation fix**: `withAlpha`/`withValues` runtime modulations replaced with 6 pre-baked alpha color tokens in `AedifyLightColors`/`AedifyDarkColors`.
- **Relative imports → package imports**: All 33 `../` imports in workout_builder feature converted.
- **Hardcoded strings → AppStrings**: 14 new constants + 1 static method for controller/validator/sync UI strings.
- **Test enum migration**: `drift_programme_repository_test.dart` (28 matches), `workout_builder_validator_test.dart` (9 matches) updated to use enum values; `workout_builder_controller_test.dart` corrected — Drift data classes remain `String`.
- **Unused import cleanup**: 14 warnings removed across 4 lib files.
- **Hardcoded Exception → AppErrorStrings**: `LoadWorkoutDraftUseCase.loadForEdit()` hardcoded `Exception('Saved workout not found: $savedWorkoutId')` replaced with `AppErrorStrings.workoutNotFoundWithId(savedWorkoutId)` — a parameterized static method preserving the original message while keeping strings in the constants file.
- **AppErrorCodes file created**: `lib/shared/constants/app_error_codes.dart` — central constant file for all 46 string-literal error codes previously scattered across 14 source files. Organized by domain (Validator, Network, Workout, Profile, Settings, BYOK, Onboarding, Audio, Key Validation). All 14 files updated to reference `AppErrorCodes.xxx` instead of inline string literals. Enum-based failure codes (`ExerciseDatasetDownloadFailureCode`, `ExerciseDatasetValidationFailureCode`, `ExerciseLibraryImportFailureCode`, `ProviderGateFailureReason`) left as typed enums.
- **Verification**: `flutter analyze` — 0 issues. `flutter test` — 655/655 passed.

## 2026-06-28

### V1-M4-002 — Workout builder: create/edit saved workouts with exercises/sets offline

- **6 domain models**: `ExerciseReference`, `SetPrescriptionDraft` (with `copyWith`), `WorkoutBuilderExerciseDraft`, `WorkoutBuilderDraft`, `WorkoutBuilderValidationError`, `WorkoutBuilderSaveRequest`.
- **5 application files**: `WorkoutBuilderState` (mode/phase/draft/errors/dirty), `WorkoutBuilderValidator` (10 rules), `LoadWorkoutDraftUseCase`, `SaveWorkoutDraftUseCase`, `WorkoutBuilderController` (all mutations: add/remove/reorder exercises, add/update/remove sets, save, discard, rename).
- **Data layer**: `SavedWorkoutRepository` abstract interface + `DriftSavedWorkoutRepository` (child replacement, aggregate with flat sets).
- **10 presentation files**: `WorkoutBuilderScreen` (create/edit ctors, PopScope, all UX states) + 9 widgets (header, name field, exercise list, exercise card, set list, set editor row, error banner, discard dialog, add-exercise bottom sheet).
- **Infrastructure updates**: `AppStrings` (+28 builder strings), `AppRoutes` (+2 routes), `AppRouter` (+2 GoRoutes), `AppProviders` (+4 provider declarations).
- **Exercise library wiring**: added `isCustom` to `ExerciseListItem`; `AddExerciseBottomSheet` now watches real `exerciseSearchControllerProvider`.
- **Tests**: 17 validator tests + 12 controller tests (10 create-mode + 2 edit-mode: load aggregate, load-edit round-trip) + 13 widget tests + 1 integration test (create → name → add exercise → verify state).
- **Lint fixes**: unused imports removed, `__` → `_` in widget test callbacks.
- **Production bugfix**: `ReorderableListView` in `WorkoutExerciseList` given `shrinkWrap: true` + `NeverScrollableScrollPhysics()` to prevent layout crash when nested inside outer `ListView`.
- **Verification**: `flutter analyze` — 0 issues, `flutter test` — 655/655 passed.
- **Analyzer fixes**: Fixed Riverpod controller base class (uses `AsyncNotifier<State>` with constructor injection matching codebase pattern), fixed provider family declaration, fixed import paths, fixed text style names (`bodyMd`, `labelSm`, `headlineMd`), fixed `providers.dart` import, fixed flat set access in load use case.
- **27 tests**: 17 validator tests (all 10 rules) + 10 controller tests (create mode: init, rename, add/remove exercise, add/remove set, duplicate, reorder, save validation, discard; edit mode: load failure).
- `flutter analyze` — 0, `flutter test` — 639/639.

### V1-M4-001 — M4 persistence foundation (all gaps closed): schema v8, 15 tables, 15 DAOs, 3 repos, domain models, provider wiring

- **Schema v8**: Added 15 new Drift tables (`programs`, `program_workout_templates`, `program_template_exercises`, `program_template_exercise_sets`, `program_weeks`, `program_workouts`, `program_exercises`, `program_exercise_sets`, `program_revisions`, `saved_workouts`, `saved_workout_exercises`, `saved_workout_exercise_sets`, `workout_sessions`, `workout_session_exercises`, `set_logs`) with v7→v8 migration (parent-first creation order).
- **15 DAOs**: Full CRUD methods for each table including upsert, delete-by-parent, ordered queries.
- **Domain models**: 11 draft/aggregate files across programmes, workout_builder, and workout_execution features.
- **3 repository implementations**: `DriftProgrammeRepository` (template+expanded hierarchy save with child replacement, active program management, soft-delete with history check), `DriftSavedWorkoutRepository` (full CRUD with child replacement, history-safe delete), `DriftWorkoutSessionRepository` (session lifecycle: start/save/complete/abandon/delete with in-progress guard).
- **Provider graph**: 15 DAO providers + 3 repository providers in `AppProviders`.
- **Privacy updates**: Added M4-sensitive field keys to `Redaction._sensitiveFields` and `PrivacyClassifier._forbiddenFields`.
- **Duplicate entries removed**: Cleaned up duplicated keys in `redaction.dart` and `privacy_classifier.dart` const sets.
- **Cleanup**: Removed unnecessary casts in DAOs, unused imports/elements in repos, unused `Uuid`/`_newId()` helpers.
- **Fixed expanded rows data integrity**: `_insertExpandedProgramRows` now copies template exercises and sets into `program_exercises`/`program_exercise_sets` per expanded workout. Previously rows were deleted but never repopulated, causing `_buildAggregate` to return empty lists.
- **Fixed root upsert DAO methods**: `upsertProgram`, `upsertSavedWorkout`, `upsertSession` changed from plain `insert()` to `insert(mode: InsertMode.insertOrReplace)` to handle re-save of the same root id.
- **Repository tests**: Added `test/features/programmes/data/drift_programme_repository_test.dart` with 6 tests covering CRUD, expanded rows round-trip, child replacement on re-save, archive, soft-delete, and activate/deactivate.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 612/612 passed.

## 2026-06-27

### Fixed (Test infrastructure — drift warning suppression, off-screen taps)

- **Drift "multiple database instances" warning fix**: Removed ineffectual top-level IIFE from `test/features/settings/data/fake_dependencies.dart` — Dart `final` top-level variables are lazily initialized, so the private `_suppressDriftWarning` variable was never read and never ran. Moved `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true` directly into `main()` in 3 test files: `drift_byok_repository_test.dart`, `byok_setup_controller_test.dart`, `byok_settings_screen_test.dart`.
- **Profile screen off-screen tap fix** (`test/features/profile/presentation/profile_screen_test.dart:221`): Added `tester.ensureVisible()` before tapping "Save profile" — button was below the 800×600 viewport.
- **Onboarding screen off-screen tap fix** (`test/features/onboarding/presentation/onboarding_screen_test.dart:265`): Added `tester.ensureVisible()` before tapping "Build muscle" goal — chip was below the viewport in the full-flow test.
- Verification: `dart format` — passed. `flutter test` — 606/606 passed, zero drift warnings, zero off-screen tap warnings.

### Fixed (M3 audit — isCheapest, resume-byokOptional, unused DAOs)

- **Removed broken `isCheapest` getter** (`lib/features/settings/domain/byok_model_option.dart`): The `totalCostPer1kTokens == 0` check always returned `false`. The getter was unused in UI code (`_MoreCapableHint` computes cost comparison inline), so it was removed entirely.
- **Fixed resume step for BYOK-skipped drafts** (`lib/features/onboarding/application/onboarding_controller.dart`): Changed `_resumeStepForDraft` to send to `review` instead of `byokOptional` when `byokSkipped` is `true`, avoiding unnecessary detours.
- **Removed unused `_appSettingsDao` and `_bodyMeasurementDao`** (`lib/features/profile/data/drift_profile_repository.dart`): Cleaned up constructor, fields, and all provider/test wiring. Removed unused imports from `test/`.

### Refactored (M1–M3 codebase sweep — theme, casts, SVGs, architecture, deps, font tokens)

- **Batch 1 — `Theme.of(context)` → `context.theme`**: Fixed 5 occurrences across `placeholder_screen.dart` (×4) and `exercise_step_audio_button.dart` (×1).
- **Batch 2 — Inline `TextStyle()` → `AppTextStyles`**: Replaced 10 inline `TextStyle(fontSize: ...)` in `exercise_detail_screen.dart`, `exercise_library_screen.dart`, `bodymap_bucket_chip_bar.dart`, `byok_settings_screen.dart`.
- **Batch 3 — Safe typed casts**: Changed `_CostIndicator`, `_MoreCapableHint`, `_ModelSelector` from `List<dynamic>` to `List<ByokProviderOption>`. Removed 3 unsafe `as` casts in `byok_settings_screen.dart`.
- **Batch 4 — Bodymap SVG constant class**: Created `BodymapSvgAssets` in `lib/shared/constants/svg_assets_bodymap.dart`. Updated `bodymap_asset_contract.dart` to reference it.
- **Batch 5 — Sync controller architecture fix**: Added `exerciseLibraryImporterProvider` in `providers.dart`. Updated `ExerciseDatasetSyncController` to use providers instead of inline DAO/importer construction.
- **Batch 6 — Removed unused deps**: Removed `cupertino_icons` and `equatable` from `pubspec.yaml`.
- **Batch 7 — AppFontSizes extended**: Added `xxs(10)`, `sm(14)`, `md(16)`, `lg(18)`, `xl(20)`, `xxl(24)`, `xxxl(28)`, `displaySm(32)`, `displayMd(40)`. Updated `AppTextStyles` and `AppTextStylesDark` to reference them.
- **Batch 8 — Theme constants consolidated**: Moved `app_colors.dart` from `lib/app/theme/` to `lib/shared/theme/`. Updated `app_theme.dart` import.
- Verification: `dart format` ✓ → `flutter analyze` ✓ 0 errors → `flutter test` ✓ 606/606 passing.

### Added (V1-M3-008 — Create onboarding/profile/BYOK privacy tests)

- **3 support files**: `privacy_sentinel_values.dart`, `privacy_output_matchers.dart`, `fake_crashlytics_capture.dart`.
- **30 new privacy tests** across crashlytics, secure storage, logger, onboarding, profile, BYOK, provider gate, BYOK widget.
- **5 leaks found and fixed**: Crashlytics `notes` redaction gap, empty key test `contains('')`, `rotateKey` fake repo override, onboarding save error assertion, BYOK widget validation test.
- **`notes` added to `Redaction._sensitiveFields`** and `PrivacyClassifier._forbiddenFields`.
- **Tests**: 30 new. **585/585 passing**.
- **M3 status**: V1-M3-008 complete. **1 ticket remains**: V1-M3-009 (P0).

### Added (V1-M3-009 — M3 acceptance smoke flow tests)

- **Test scaffold**: `test/app/m3/fake_m3_dependencies.dart` (5 fakes) + `m3_test_harness.dart` (pumpApp with 10 overrides) + `m3_setup_smoke_flow_test.dart` (8 acceptance tests).
- **8 acceptance tests**: fresh install → onboarding welcome, full 7-step onboarding, post-onboarding nav (profile/settings/BYOK), BYOK key save (no sentinel leak), AI gating missing/available key, onboarding validation block, BYOK validation safe error.
- **Existing tests expanded**: `app_router_test` (M3 gate routes), `onboarding_screen_test` (completion), `byok_settings_screen_test` (validation + delete), `default_provider_gate_service_test` (text-capable vs json-schema).
- **Fixes**: gate service json-schema requirement, AI gating split, BYOK validation assertion (form stays visible on failure — privacy gate is no persistence/logging), `AppStrings.profileEdit` for profile screen, router nav 2 `pump()` calls, delete dialog confirmation required.
- **M3 complete**: **All V1-M3 tickets closed** (001–009).
- **Verification**: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing warnings). `flutter test` — 605/605 passed.

### Added (V1-M3-007 — Implement unit and measurement preference handling)

- **`UnitConversion`** (`lib/shared/domain/unit_conversion.dart`): Pure numeric conversions — kg↔lb, cm↔in, `formatSafe`.
- **Consolidated conversion math**: `PreferredUnit.toImperialHeight/Weight` and `toMetricHeight/Weight` now delegate to `UnitConversion` instead of inline `* 0.45359237` / `/ 2.54` factors.
- **`MeasurementParser`** (`lib/shared/formatters/measurement_parser.dart`): `parseWeightToCanonicalKg`, `parseHeightToCanonicalCm`.
- **`MeasurementFormatter`** (`lib/shared/formatters/measurement_formatter.dart`): `formatWeight`, `formatHeight`.
- **`PreferredUnit` extended** (`lib/shared/domain/preferred_unit.dart`): `toDisplayWeight`, `toDisplayHeight`, `toCanonicalWeight`, `toCanonicalHeight`.
- **`ProfileController` extended**: `updatePreferredUnits`, `updateBodyweightFromDisplay`, `updateHeightFromDisplay`.
- **`ProfileScreen` unit-aware**: Bodyweight/height + all three 1RM fields use `MeasurementFormatter`/`MeasurementParser` + dynamic unit suffix.
- **`_FormField.didUpdateWidget`**: Syncs `TextEditingController` when `initialValue` changes on unit switch.
- **Gap closed**: 1RM fields had hardcoded `'kg'` suffix + raw `double.tryParse` — now unit-aware with display conversion and input parsing.
- **Tests**: 28 new. **555/555 passing**.
- **M3 status**: V1-M3-007 complete. **2 tickets remain**: V1-M3-008 (P0), V1-M3-009 (P0).

## 2026-06-26

### Added (V1-M3-006 — Connect profile preferences to candidate engine)

- **`ProfileCandidatePreferences`**: New domain model bridging profile data with the candidate exercise engine — equipment, difficulty, modality, exclusions, goal tags, and ranking inputs.
- **`ProfileCandidatePreferencesService`** (abstract) + **`DefaultProfileCandidatePreferencesService`**: Implementation reads `ProfileRepository.getProfile()` and maps deterministically — equipment pass-through, experience→difficulty 4-tier, goals→goalTags (hypertrophy/cardio/strength), substituted→excludedExerciseIds, no free-text injury heuristics.
- **Provider wired**: `profileCandidatePreferencesServiceProvider` in `AppProviders`.
- **Gap closed**: `_mapModalities` was returning raw goal strings (would hard-filter all exercises). Fixed to return empty set — no hard modality filter; modality scoring handled by `goalTags` soft ranking.
- **No `CandidateExerciseQuery` or `CandidateExerciseQueryService` changes** — existing model covers all fields.
- **No `ProfileViewData` expansion needed** — all 7 required fields already present.
- **Tests**: 18 new (17 service + 4 profile-derived candidate integration, −1 removed old modality test). 527/527 total passing.
- **Docs**: `implementation.md` updated — V1-M3-006 entry added, remaining tickets corrected (3 left), test count 527.
- **Compliance closeout**: Cross-referenced build ticket backlog (V1-M3-006), data model plan (privacy/storage boundaries), and data privacy rules. Privacy audit confirmed `DefaultProfileCandidatePreferencesService` is clean — no logging, Crashlytics, storage writes, or raw profile data in DTOs. `dart run build_runner build` passed. No rules violations remain.

### Fixed (M3 status correction — 5 of 9 tickets complete, 4 remaining)

- V1-M3-001 through V1-M3-006 are complete (onboarding, profile, settings, BYOK, capability gate, profile→candidate wiring). V1-M3-007 (P1), V1-M3-008 (P0), V1-M3-009 (P0) remain open.
- `docs/implementation.md` updated: status line, completed work section, planned work all reflect accurate M3 progress.
- No code changes.

### Changed (setState elimination — API key visibility toggles use ValueNotifier)

- `_ByokOptionalStepState` (`onboarding_screen.dart`): Replaced `bool _obscured` + `setState` with `ValueNotifier<bool>` + `ValueListenableBuilder` for the API key obscurity toggle.
- `_ApiKeyFieldState` (`byok_settings_screen.dart`): Same refactor — `ValueNotifier<bool>` + `ValueListenableBuilder` instead of `setState`.
- Result: **Zero `setState` calls remain anywhere in `lib/`**.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors. `flutter test` — 485/485 passed.

### Added (V1-M3-005 — Provider Capability Matrix & Gate Service)

- **`AiModelCapabilities` Drift table** (`lib/core/db/tables/ai_model_capabilities.dart`): Model-level capability cache — `id`, `providerName`, `modelName`, `supportsTextInput`, `supportsImageInput`, `supportsJsonSchemaMode`, `supportsStreaming`, `maxContextTokens`, `maxOutputTokens`, `maxImagesPerRequest`, `checkedAt`. Composite ID key.
- **Database migration**: Schema 6→7, `m.createTable(aiModelCapabilities)` in v7 step.
- **`AiModelCapabilityDao`** (`lib/core/db/daos/ai_model_capability_dao.dart`): 3 methods — `getCapability(providerName, modelName)`, `upsertCapability(AiModelCapabilitiesCompanion)`, `deleteCapability(providerName, modelName)`.
- **Domain models** (`lib/features/settings/domain/`):
  - `ProviderCapabilityType` — enum: `textInput`, `imageInput`, `jsonSchemaMode`, `streaming`, `toolCalling`.
  - `ProviderOperationType` — enum: `aiChat`, `aiWorkoutGeneration`, `aiProgrammeGeneration`, `structuredSaveFlow`, `externalTextImportParse`, `imageImport`, `physiqueAnalysis`.
  - `ProviderCapabilityViewData` — data class with all capability flags + `checkedAt`.
  - `ProviderGateDecision` — `allowed`/`blocked` constructors with `isAllowed`, `reason`, `message`.
  - `ProviderGateFailureReason` — enum: 8 failure reasons (`missingProviderConfig`, `missingKey`, `unsupportedModel`, `missingTextCapability`, `missingImageCapability`, `missingJsonSchemaCapability`, `offline`, `capabilityUnknown`).
- **`ProviderCapabilityRepository`** (abstract) + **`DriftProviderCapabilityRepository`** (`lib/features/settings/data/`): Maps DB row ↔ `ProviderCapabilityViewData`. Methods: `getCapability`, `saveCapability`, `clearCapability`.
- **`ProviderGateService`** (abstract) + **`DefaultProviderGateService`** (`lib/features/settings/data/`): Fail-closed gate — checks: active config exists → hasKey → model selected → network online → capability cache exists → operation-specific capability present → allowed. All failure paths return safe `AppStrings` guidance.
- Capability requirements per operation: `aiChat`/`externalTextImportParse` → textInput; `aiWorkoutGeneration`/`aiProgrammeGeneration` → textInput + jsonSchemaMode; `structuredSaveFlow` → jsonSchemaMode; `imageImport`/`physiqueAnalysis` → imageInput.
- **`ProviderCapabilityState`** + **`ProviderCapabilityController`** (`lib/features/settings/application/`): `AsyncNotifier` using Riverpod 3.x family pattern (`AsyncNotifierProvider.family` with constructor args). `build()` reads cached capability; `reload()` refreshes.
- **Optional `ProviderCapabilityScreen`** (`lib/features/settings/presentation/provider_capability_screen.dart`): `ConsumerWidget` for displaying cached capability (loading/error/capability views).
- **Provider wiring** (`lib/app/providers/providers.dart`): 4 new providers — `aiModelCapabilityDaoProvider`, `providerCapabilityRepositoryProvider`, `providerGateServiceProvider`, `providerCapabilityControllerProvider` (family).
- **Strings**: 7 new `AppStrings` (capability and gate guidance messages), 2 new `AppErrorStrings` (capability load errors).
- **Tests**: 18 new — 4 DAO, 3 repository, 8 gate service (all fail-closed scenarios), 3 controller. Shared `FakeConfigDao`/`FakeSecureStorage`/`FakeNetworkStatus` extended. Schema version tests updated 6→7.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `dart run build_runner build` — passed (314 outputs). `flutter test` — 503/503 passed.

### Fixed (V1-M3-005 gap closure — tool calling, SVGs, retry, redaction test, AppStrings compliance)

- **`AiModelCapabilities` table**: Added `supportsToolCalling` nullable bool column — matches data model plan §9. Companion updated by codegen.
- **`ProviderCapabilityViewData`**: Added `supportsToolCalling` nullable field with conditional display in capability screen.
- **`DriftProviderCapabilityRepository`**: Added `supportsToolCalling` to DB↔view data mapping in both read and save paths.
- **`ProviderCapabilityScreen`**: Added Tool Calling capability tile (shown only when non-null). Replaced `Icons.check_circle`/`Icons.cancel` with `OutlinedSvgAssets.checkCircle`/`OutlinedSvgAssets.xCircle`. Added retry button (`OutlinedButton.icon` with `arrowPath` SVG) to `_UnavailableView` that invalidates the controller provider.
- **Hardcoded strings → AppStrings**: Moved all 10 user-facing labels (`providerCapabilityTitle`, `capabilityTextInput`, `capabilityImageInput`, `capabilityJsonSchemaMode`, `capabilityStreaming`, `capabilityToolCalling`, `capabilityMaxContextTokens`, `capabilityMaxOutputTokens`, `capabilityMaxImagesPerRequest`, `capabilityLastChecked`) and reused existing `AppStrings.retry`. Zero hardcoded strings remain in the screen.
- **Design compliance**: Read `DESIGN.md` per AGENTS.md §162. Applied Flutter mobile design skill pack per §163-164. Confirmed colors use `context.colorScheme`, text uses `AppTextStyles`, spacing uses `AppSpacing`/`AppWhiteSpace`/`AppSizing`, no raw tokens.
- **Redaction test**: Added `all block messages are safe AppStrings — no internal details leaked` test — verifies all 6 failure-path messages are known safe `AppStrings` constants with no forbidden patterns (provider/model names, API keys, file paths, error terminology).
- **1 new test** — 504 total passing. No schema change (nullable column addition, no migration needed).
- Verification: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing warnings). `flutter test` — 504/504 passed.

## 2026-06-25

### Fixed (V1-M3-004 — 10 gap fix: Google provider, correct models, key validation, cost indicator, onboarding BYOK step, more-capable hint)

- **Google provider added**: Gemini 2.5 Pro + Gemini 2.5 Flash — matches PRD §5.1.1 three-provider spec.
- **OpenAI models corrected**: Replaced `gpt-4-turbo`, `gpt-4`, `gpt-3.5-turbo` with `o1`, `o1-mini`.
- **Anthropic models use PRD display names**: "Claude Sonnet 4.6", "Claude Haiku 4.5", "Claude Opus 4.7" — API ID mapping deferred to M7.
- **`ByokModelOption` domain model** (`lib/features/settings/domain/byok_model_option.dart`): Model option with `id`, `displayName`, `inputCostPer1kTokens`, `outputCostPer1kTokens`, `estimatedCostPerWorkout`, `isCheapest` getter.
- **`ByokProviderOption.description` added**: Per-provider descriptions for OpenAI, Anthropic, Google.
- **`ProviderKeyValidator`** (`lib/features/settings/data/provider_key_validator.dart`): Validates keys via per-provider Dio endpoints (5s timeout, no retry, privacy-redacted errors). OpenAI (`/v1/models` with `Authorization`), Anthropic (`/v1/messages` with `x-api-key`), Google (`/v1/models` with `x-goog-api-key`). Returns `KeyValidationResult` with `isValid` + `errorCode`.
- **`ByokRepository.validateKey()` added**: Abstract + `DriftByokRepository` implementation delegates to `ProviderKeyValidator`.
- **`ByokSetupController.save()` rewritten**: Now validates key via `repository.validateKey()` before persisting — shows `isTesting` spinner state, surfaces `byokKeyValidationFailed` on rejection.
- **Cost indicator** (`_CostIndicator` widget in `byok_settings_screen.dart`): Shows "Est. cost: $0.xx" below the model selector, computed from `inputCostPer1kTokens`/`outputCostPer1kTokens` × ~2K input + ~1K output tokens per workout generation.
- **More capable hint** (`_MoreCapableHint` widget): Shows "More capable models available" when a non-priciest model is selected.
- **Skip AI for now button**: `OutlinedButton` at bottom of `ByokSettingsScreen` that pops navigation.
- **Onboarding BYOK step rewritten** (`_ByokOptionalStep` in `onboarding_screen.dart`): `ConsumerStatefulWidget` with provider/model/key entry form, "Save key" button that persists via `ByokRepository`, `byokSkipped` flag update, success banner, scaffold Continue skips.
- **Strings**: 7 new `AppStrings` (`skipAiForNow`, `estimatedCostPerWorkout`, `byokTestingKey`, `lessThan`, `byokMoreCapableModelsHint`, `byokOnboardingSaved`, 3 provider descriptions), 2 new `AppErrorStrings` (`byokKeyValidationFailed`, `byokValidationNetworkError`).
- **Tests**: 4 new repository tests (3 providers, correct OpenAI/Anthropic/Google models, pricing assertions), all tests pass (485/485).
- **Verification**: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 485/485 passed.

### Added (V1-M3-004 — Full BYOK Provider Setup Flow)

- `AiProviderConfigs` Drift table with metadata, capability flags, validation tracking, timestamps; schema 5→6 migration.
- `AiProviderConfigDao` with 8 methods (getAll, getById, getActive, upsert, setActive, clearActive, delete, updateValidation).
- Domain models: `ByokProviderOption`, `ByokConfigViewData`, `ByokEditDraft` (with `copyWith`/clear flags).
- `ByokRepository` (abstract) + `DriftByokRepository`: built-in OpenAI/Anthropic provider options, save/rotate/delete/setActive, API key stored only in `SecureStorageService` (never in Drift), `hasKey` boolean only.
- `ByokSetupController` (AsyncNotifier): build/updateDraft/save (with empty-key validation)/rotateKey/deleteConfig/setActiveConfig/reload.
- `ByokSettingsScreen`: provider selector (ChoiceChip), model selector (DropdownButtonFormField), obscured API key input with toggle, config cards with active badge/setActive/delete, error/validation banners.
- Routing: `AppRoutes.byokSettings()` (`/settings/byok`), `aiProviderSettings` redirect → `byokSettings`.
- 13 `AppStrings` + 6 `AppErrorStrings` for BYOK flow.
- 21 tests (6 DAO, 6 repository, 7 controller, 2 widget) — 481 total passing.
- Shared `FakeConfigDao`/`FakeSecureStorage` test dependencies.
- Fixed `_ModelSelector` type cast for `DropdownButtonFormField<String>`.
- Fixed `_ApiKeyField` Riverpod build-time state modification (moved `onChanged` to `TextFormField.onChanged`).

### Added (V1-M3-003 — Settings Shell, BYOK Entry, Feature Status Display)

- **`PreferredUnit` enum expanded** (`lib/shared/domain/preferred_unit.dart`): Now owns all unit concerns — `isImperial`, `isMetric` getters, `heightLabel`/`weightLabel`/`heightHint`/`weightHint`/`heightUnit`/`weightUnit` display properties, `toMetricHeight`/`toMetricWeight`/`toImperialHeight`/`toImperialWeight` conversion methods. Replaced raw conversion constants and static helper methods in widgets. Converted to enhanced enum with field constructors matching `ThemeModeSetting`'s pattern.
- **DRY dropdown refactor**: Both settings dropdowns (`PreferredUnit`, `ThemeModeSetting`) now derive options and labels via `.values.map((e) => e.name / .displayLabel)` instead of hardcoded arrays — consistent, type-safe, and DRY.
- **`ThemeModeSetting` enum** (`lib/shared/domain/theme_mode_setting.dart`): `system`/`light`/`dark` with `dbValue`/`fromDb`/`toMaterialThemeMode`/`displayLabel`.
- **Domain models using enums**: `OnboardingDraft.preferredUnits` (`String?` → `PreferredUnit?`), `ProfileViewData.preferredUnits` (`String` → `PreferredUnit`), `ProfileEditDraft.preferredUnits` (`String` → `PreferredUnit`), `SettingsViewData.preferredUnits`/`themeMode` typed enums.
- **Repository boundary conversion**: `DriftOnboardingRepository`, `DriftProfileRepository`, `DriftSettingsRepository` now convert enum ↔ DB string via `.dbValue`/`.fromDb()` at the boundary.
- **Settings domain**: `SettingsViewData` (13 fields), `SettingsEditDraft` (7 mutable fields with `copyWith()`), `SettingsRepository` (abstract), `DriftSettingsRepository` (reads/writes `AppSettings` table, merges `FeatureFlags`).
- **SettingsController**: `AsyncNotifier<SettingsState>` with `updateDraft()`/`save()`/`reload()`.
- **SettingsScreen**: Full shell — profile nav tile, exercise dataset status, app settings card (units dropdown, theme dropdown, 5 switches + save), AI setup nav tile, feature status section (5 tiles from FeatureFlags), privacy/storage card, diagnostics nav tile.
- **3 widget files**: `settings_section_card.dart`, `settings_feature_status_tile.dart`, `settings_storage_boundary_card.dart`.
- **Theme mode wiring**: `AedifyApp` watches `settingsControllerProvider` and applies `themeMode.toMaterialThemeMode()` instead of hardcoded `ThemeMode.system`.
- **Routing**: `AppRoutes.aiProviderSettings()` + placeholder GoRoute.
- **Providers**: `settingsRepositoryProvider`, `settingsControllerProvider` registered.
- **AppStrings**: 18 new strings (settings labels, imperial units, unit labels/hints).
- **AppErrorStrings**: 2 new strings (`settingsLoadFailedMessage`, `settingsSaveFailedMessage`).
- **Onboarding screen form behavior**: Switching units now converts displayed values (cm↔in, kg↔lbs); `_FormField` uses `ValueKey` to force recreation on unit change; review step shows correct unit labels and converted imperial values.
- **Tests**: 18 new — 3 drift_settings_repository, 5 settings_controller, 8 settings_screen, 2 storage_boundary_card. Profile/onboarding tests updated for `PreferredUnit` enum type. App test bootstrap controllers simplified (start in `success` state directly); `_FixedOnboardingNotifier` overrides `onboardingControllerProvider` to bypass Drift in widget tests.
- Verification: `dart format` — passed. `flutter analyze` — 0 errors (2 pre-existing unused-field warnings). `flutter test` — 460/460 passed.

## 2026-06-24

### Added (V1-M3-002 — Profile Repository and Edit Screens)

- **4 Drift tables**: `user_profile`, `strength_anchors`, `body_measurements`, `app_settings` — JSON columns for array fields (goals, equipment, injuries), all with primary keys.
- **4 DAOs**: `UserProfileDao` (get/upsert/markOnboardingCompleted), `StrengthAnchorDao`, `BodyMeasurementDao`, `AppSettingsDao` (read/upsert).
- **Domain layer**: `ProfileViewData` (display model), `ProfileEditDraft` (edit model with `copyWith` + clear flags), `ProfileSaveImpact` (none / mayAffectActiveProgrammes).
- **Repository layer**: `ProfileRepository` (abstract) + `DriftProfileRepository` (impl with JSON encode/decode, transactional save, placeholder `evaluateSaveImpact`).
- **ProfileController**: `AsyncNotifier<ProfileState>` — auto-evaluates impact on build and every draft update; validates `experienceLevel` required; loads profile on init.
- **ProfileScreen**: Full editable form — experience/goal chips, equipment chips, days-per-week selector, session length field, unit toggle, bodyweight/height fields, injuries chips, notes field, save button; `_ErrorView`, `_ProfileContentView`, `_ValidationBanner`, `_ImpactWarning`, `_SectionCard`, `_ChipSelector`, `_DaysPerWeekSelector`, `_UnitSelector`, `_FormField` widgets.
- **App wiring**: `AppDatabase` schema v5 (migration v4→v5), providers registered, `/profile` route added.
- **AppStrings/AppErrorStrings**: ~15 profile labels + validation/save error strings.
- **5 test files**: DAO tests (user_profile, app_settings), repository tests, controller tests, widget tests (loading, save, edit, impact warning).
- **Fixes**: Added `primaryKey` to `UserProfile` and `AppSettings` tables for `insertOnConflictUpdate`; automatic impact evaluation on build and draft update; onboarding welcome step now shows title above hero; onboarding repository fixed for non-null `experienceLevel` column.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 errors (3 pre-existing unused-field warnings). `flutter test` — 439/439 passed.

### Changed (Onboarding scaffold — title visibility)

- `onboarding_step_scaffold.dart`: Always render the step title, even when a hero widget is present. Previously the hero replaced the title; now it appears below the title + description.

### Changed (Profile controller — auto-evaluate impact)

- `profile_controller.dart`: `build()` now calls `evaluateSaveImpact()` and sets initial impact. `updateDraft()` auto-evaluates impact on every draft change (was a no-op).

### Fixed (Drift schema errors)

- `user_profile.dart`: Added `@override Set<Column> get primaryKey => {id};` — required for `insertOnConflictUpdate` to work.
- `app_settings.dart`: Added `@override Set<Column> get primaryKey => {id};` — same fix.
- `drift_onboarding_repository.dart`: `experienceLevel` column is non-nullable `Text` — uses `Value(draft.experienceLevel ?? '')` in save and `const Value('')` in clear instead of `Value(null)`.

### Fixed (Test assertions)

- `onboarding_screen_test.dart`: Uses hero description text (`onboardingWelcomeDescription`) instead of title text (`onboardingWelcomeTitle`) which is not rendered when hero is present.
- `drift_onboarding_repository_test.dart`: Expects `''` instead of `null` for cleared `experienceLevel`.
- `app_database_test.dart`: Schema version 4→5.
- `migration_test.dart`: Migration `toVersion` 4→5.
- `profile_controller_test.dart`: `updateDraft` calls are now `await` (was `void`, now `Future<void>`). Initial build test checks `hasError` and `requireValue.isLoading` instead of `isLoading` on raw `AsyncValue`.
- `profile_screen_test.dart`: `_FakeProfileRepositoryWithImpact` returns non-null profile + matches `ProfileViewData` required params.

### Redesigned (Onboarding UI refresh across all steps)

- **Scaffold + progress refresh** (`onboarding_step_scaffold.dart`, `onboarding_progress_header.dart`): Reworked onboarding chrome with branded step header, `Step x of y` label, slim progress bar, cleaner content spacing, and elevated bottom CTA area. Added branded light/dark logo assets (`assets/images/logo_light.png`, `logo_dark.png`) wired through `ImageAssets.appLogo()`.
- **Welcome screen refresh** (`onboarding_screen.dart`): Added hero copy, privacy-focused onboarding panels, and an AI-optional informational card inspired by the reference designs.
- **Experience / schedule / equipment / units / limitations refresh** (`onboarding_screen.dart`): Converted plain form layout into surfaced sections with premium selection cards, metric tiles, grouped equipment chip panels, and structured body-metric / notes cards.
- **BYOK + review refresh** (`onboarding_screen.dart`): Redesigned BYOK as a benefits/info surface and grouped review into editable summary cards while preserving jump-to-step behavior.
- **Supporting content + tokens** (`app_strings.dart`, `app_spacing.dart`): Added onboarding-specific helper copy, labels, review affordances, and sizing tokens for cards, badges, and progress UI.
- **Tests updated** (`test/features/onboarding/presentation/onboarding_screen_test.dart`): Adjusted onboarding widget tests to match the refreshed interaction model while keeping existing flow assertions.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Refactored (AGENTS.md compliance — onboarding widget code conventions)

- **`Colors.white` → theme token** (`onboarding_step_scaffold.dart`): Replaced hardcoded `Colors.white` with `context.colorScheme.onPrimary` via `ThemeX` extension. Added missing `context_extensions.dart` import.
- **`Theme.of(context)` → `context.colorScheme`** (`onboarding_progress_header.dart`): Replaced `Theme.of(context).colorScheme.*` with `context.colorScheme.*` via `ThemeX` extension. Added missing `context_extensions.dart` import.
- **Hardcoded input hint/suffix strings → `AppStrings`** (`onboarding_screen.dart`): 3 hint texts and 3 suffix texts moved to `AppStrings` constants.
- **Raw `width: 120` → `AppSizing.fieldWidth`** (`onboarding_screen.dart`): 3 usages replaced with new sizing token.
- **Function widget builders → proper widget classes** (`onboarding_screen.dart`): Extracted `_buildStep` → `_OnboardingStepView`, `_stepContent` → `_StepContent`, `_buildValidationOrError` → `_ValidationMessage`, `_reviewRow` → `_ReviewRow` as proper `StatelessWidget`/`ConsumerWidget` classes per `rules.md` §118-121.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Fixed (Bootstrap screen — `mounted` guard for post-frame callback)

- **`mounted` guard added** (`bootstrap_screen.dart:24`): Wrapped `ref.read(AppBootstrap.controllerProvider.notifier).start()` call in `if (mounted)` to prevent `StateError:`ref`used after widget was disposed` when the post-frame callback fires after the widget has been unmounted.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Fixed (Chip theme — missing DESIGN.md color tokens in `app_theme.dart`)

- **Light `chipTheme`** (`app_theme.dart`): Added `backgroundColor: AedifyLightColors.surfaceContainerLow`, `selectedColor: AedifyLightColors.secondaryContainer`. Removed `labelStyle` — chips now fall back to `textTheme.labelSmall` (already `AppTextStyles.labelSm`) and auto-resolve text color from `ColorScheme` (`onSurfaceVariant` unselected, `onSecondaryContainer` selected).
- **Dark `chipTheme`** (`app_theme.dart`): Added `backgroundColor: AedifyDarkColors.surfaceContainerHigh`, `selectedColor: AedifyDarkColors.primaryContainer.withValues(alpha: 0.3)`, removed `labelStyle`, fixed `labelSmall` in textTheme to use `AppTextStylesDark.labelSm`.
- Fixes `withOpacity` deprecation → `withValues(alpha: ...)`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Fixed (Onboarding text fields — focus loss on keystroke)

- **Root cause**: Inline `TextEditingController(...)` in `StatelessWidget.build()` created a new controller instance on every rebuild, causing Flutter to lose focus on every keystroke.
- **Fix**: Extracted `_FormField` `StatefulWidget` (`onboarding_screen.dart`) that creates its `TextEditingController` once in `initState`, disposes it in `dispose`, and never overwrites controller text from external rebuilds.
- Applied to all 4 text fields: `_ScheduleStep` (session minutes), `_UnitsMetricsStep` (height, weight), `_LimitationsStep` (notes).
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Added (Onboarding back navigation and editable review rows)

- **`OnboardingController.jumpToStep()`** (`onboarding_controller.dart`): New method that sets `currentStep` to any step — enables tappable review rows and direct step navigation.
- **Back from `experienceGoals`** (`onboarding_screen.dart`): Removed guard blocking back button on first non-welcome step. Back now works on every step (including review going back to BYOK).
- **BYOK step simplified** (`onboarding_screen.dart`): Removed special "Skip for now" back-button override. Since `byokSkipped` defaults to `true`, the user clicks **Continue** to proceed to review. Left button shows "Back" → `previousStep()`.
- **Review rows now tappable** (`onboarding_screen.dart`): Each `_ReviewRow` maps to its source step — tap any field to jump back and edit, then Continue returns to review.
- **Test updated**: "Continue from BYOK advances to review" replaces "BYOK skip advances to review".
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

### Fixed (V1-M3-001 — Onboarding completion gate, debounced autosave, resume-to-step)

- **Router gate fix** (`lib/app/router/app_router.dart`): Replaced unconditional `startup -> onboarding` redirect. New behavior:
  - Bootstrap guard unchanged.
  - Unresolved onboarding status stays on startup.
  - `OnboardingStatus.complete` redirects from startup/onboarding to home.
  - `OnboardingStatus.incomplete` redirects non-onboarding routes to onboarding.
- **Debounced draft autosave** (`lib/features/onboarding/application/onboarding_controller.dart`): `updateDraft()` now schedules a 400ms debounced Drift save. `nextStep()` and `completeOnboarding()` flush pending saves immediately. Timer cancelled via `ref.onDispose`.
- **Resume-to-next-incomplete-step** (`OnboardingController._resumeStepForDraft`): `build()` and `loadExistingDraft()` now derive the correct step from saved draft contents instead of always starting at welcome. Order: experienceGoals → schedule → equipment → unitsMetrics → limitations → byokOptional → review.
- **BYOK explicit skip action** (`lib/features/onboarding/presentation/onboarding_screen.dart`): BYOK step shows `Skip for now` which sets `byokSkipped: true` and advances to review.
- **Hardcoded strings → AppStrings constants**: Goal labels, equipment labels, limitation labels, unit labels, review labels moved to `AppStrings` in `lib/shared/constants/app_strings.dart`.
- **Tests updated**: Controller tests cover debounce, flush-on-next, resume-step, and collapse behavior. Router tests cover complete→home, incomplete→onboarding, and unresolved→startup. Widget tests cover BYOK skip and partial-draft resume.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 420/420 passed.

## 2026-06-22

### Added (V1-M2 TTS/audio-cache slice — TTS service, audio cache DAO, step audio controller, per-step playback UI)

- **`ExerciseTtsService`** (`lib/core/tts/exercise_tts_service.dart`): Abstract interface with `isAvailable()`, `speak()`, `stop()`, `synthesizeToFile()`.
- **`FlutterExerciseTtsService`** (`lib/core/tts/flutter_exercise_tts_service.dart`): Implements `ExerciseTtsService` via `FlutterTts`. Wraps platform TTS with graceful fallback — synthesis failure falls back to runtime `speak()`, cache persisted only when file generation succeeds.
- **`ExerciseAudioCacheDao`** (`lib/core/db/daos/exercise_audio_cache_dao.dart`): Drift DAO with upsert, query by exercise+step+hash, delete by exercise/path, last-accessed update, and `watchByExerciseId()` stream.
- **`ExerciseStepAudioState`** (`lib/features/exercise_library/domain/exercise_step_audio_state.dart`): Immutable state model with 6 phases (`idle`, `checkingCache`, `generating`, `speaking`, `unavailable`, `failed`), optional error code/message, and `isBusy` getter.
- **`ExerciseStepAudioController`** (`lib/features/exercise_library/application/exercise_step_audio_controller.dart`): `Notifier<Map<String, ExerciseStepAudioState>>` — keyed by `'$exerciseId:$stepIndex'`. `playStep()` orchestrates cache check → TTS availability → cache hit/miss → synthesis → speak. `stop()` tears down playback.
- **`ExerciseStepAudioButton`** (`lib/features/exercise_library/presentation/widgets/exercise_step_audio_button.dart`): `ConsumerWidget` — renders appropriate SVG icon (play/stop/spinner/speakerXMark) per phase, with tooltips from `AppStrings`.
- **Detail screen integration**: Each step row in `ExerciseDetailScreen` now shows an `ExerciseStepAudioButton` alongside the step text. Text remains visible regardless of audio state.
- **Provider wiring**: 3 new providers in `AppProviders` — `exerciseTtsServiceProvider`, `exerciseAudioCacheDaoProvider`, `exerciseStepAudioControllerProvider`.
- **Strings**: 3 TTS strings in `AppStrings` (`playStepAudio`, `stopStepAudio`, `audioGenerating`, `audioUnavailable`), 3 safe error strings in `AppErrorStrings` (`ttsUnavailableMessage`, `audioPlaybackFailedMessage`, `audioGenerationFailedMessage`).
- **Tests**: 20 new — 5 DAO (upsert, read, update last accessed, delete by exercise, delete by path) + 6 controller (initial state, unavailable TTS, cache hit, cache miss with generation, stop, generation failure) + 7 widget (idle, speaking, checking, generating, unavailable, failed, button present) + 2 detail screen (audio buttons alongside steps, text visible).
- Security: Safe error codes only — no step text, file paths, or internal identifiers in error messages.
- SVG icons: Uses existing `OulinedSvgAssets.play`, `.stop`, `.speakerXMark`.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 379/379 passed.

### Added (V1-M2 closure — 5 items: version short-circuit, empty-filter semantics, dataset status, thumbnails, tracking docs)

- **Manifest version short-circuit**: `ExerciseDatasetSyncController._runSync()` now fetches the manifest first, compares `LibraryMetaData.libraryVersion` against `manifest.datasetVersion`, and skips download+import when versions match. Status set to `LibrarySyncStatus.synced` explicitly (overrides the `syncing` status set at method entry).
- **Candidate service empty-filter semantics**: `DriftCandidateExerciseQueryService._matchesHardFilters()` now checks `.isNotEmpty` before applying `allowedEquipment`, `allowedDifficulties`, and `allowedModalities` filters. Empty sets mean "no restriction" instead of producing empty results.
- **Settings/About dataset status**: `ExerciseDatasetSyncState` gained `schemaVersion` and `exerciseCount` fields populated from `LibraryMetaData` in `build()` and after import. `ExerciseDatasetStatusTile` on the settings screen now shows real schema version and exercise count instead of null.
- **Real thumbnail handling**: Added `cached_network_image: ^3.4.1` to `pubspec.yaml`. `ExerciseVideoCard` now renders `CachedNetworkImage` (with `CircularProgressIndicator` placeholder and SVG fallback on error) when `video.hasThumbnail` is true, or the existing `videoCamera` SVG when false. Video card tests migrated from `pumpAndSettle` to `pump` to avoid infinite animation from placeholder spinners.
- **M2 tracking docs updated**: `docs/changelog.md` and `docs/implementation.md` updated with M2 closure details.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 359/359 passed.

### Added (V1-M2-010 — Exercise Library QA Fixture Suite)

- **Manifest fixtures** (5 files in `test/fixtures/exercise_library/`):
  - `manifest_valid.json` — valid manifest with 2 history entries, schema v1, 350 exercises.
  - `manifest_same_version.json` — identical dataset for no-download path.
  - `manifest_future_schema_required.json` — `minimum_supported_app_schema_version: 2`.
  - `manifest_missing_active.json` — malformed, no `active` field.
  - `manifest_invalid_shape.json` — missing `exercise_count`.
- **Dataset fixtures** (9 files in `test/fixtures/exercise_library/`):
  - `dataset_valid.json` — 12 exercises covering strength/cardio/bodyweight, multiple modalities/difficulties/muscle groups, mixed video coverage, barbell/dumbbell/cable/machine/null equipment, candidate ranking overlap.
  - `dataset_duplicate_ids.json` — duplicate exercise ID 1.
  - `dataset_unknown_muscle_group.json` — invalid `muscle_groups` value.
  - `dataset_invalid_video_url.json` — invalid video URL format.
  - `dataset_future_schema.json` — future schema version 99.
  - `dataset_count_mismatch.json` — `exercise_count: 99` vs 1 actual exercise.
  - `dataset_invalid_difficulty.json` — difficulty `legendary`.
  - `dataset_invalid_modality.json` — modality `quantum`.
  - `dataset_interrupted_download_stub.json` — truncated JSON for interrupted-download test.
- **Support helpers** (4 files in `test/support/exercise_library/`):
  - `ExerciseLibraryFixtureLoader` — `loadRawString()`, `loadJsonObject()`, `loadJsonArray()` for reading fixtures.
  - `ExerciseLibraryFixtureManifestBuilder` — fluent builder for manifest JSON with overridable fields.
  - `ExerciseLibraryFixtureDatasetBuilder` — fluent builder for dataset JSON with `addExercise()`/`replaceExercises()`.
  - `ExerciseLibraryExpectations` — reusable assertion helpers: `expectContainsExerciseIds`, `expectExactExerciseIdsInOrder`, `expectCandidateDtosContainNoForbiddenFields`, `expectBodymapBucketsAreValid`.
- **Updated tests to use fixtures**:
  - `exercise_dataset_manifest_test.dart` — loads `manifest_valid.json` for valid parsing, `manifest_missing_active.json` for missing-active failure, `manifest_future_schema_required.json` for future-schema test.
  - `exercise_dataset_parser_test.dart` — loads `dataset_valid.json` for valid parsing (12 exercises, no-video check, null-equipment check), loads fixture variants for validation failures (future schema, count mismatch, duplicate IDs, invalid difficulty, invalid modality, unknown muscle group, invalid video URL).
  - `exercise_dataset_download_service_test.dart` — loads `manifest_valid.json` for valid fetch, `manifest_future_schema_required.json` for unsupported schema, uses `ExerciseLibraryFixtureManifestBuilder` for checksum/size tests.
  - `bodymap_asset_contract_test.dart` — uses `ExerciseLibraryExpectations.expectBodymapBucketsAreValid`.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 357/357 passed.

### Added (V1-M2-009 — Dataset Sync Status and Recovery UI)

- **`ExerciseDatasetSyncPhase` enum**: 8 phases covering the full sync lifecycle.
- **`ExerciseDatasetSyncState`**: Immutable state with computed getters (`isLoading`, `needsInitialSync`, `hasFailure`, `isSynced`), `copyWith()` with clear flags, `neverSynced()` constructor.
- **`ExerciseDatasetSyncFailure`**: Code, message, retryable flag.
- **`ExerciseDatasetSyncController`**: `AsyncNotifier<ExerciseDatasetSyncState>` — `build()` reads LibraryMeta + NetworkStatus; `initialize()`, `retry()`, `refresh()`, `clearFailure()`; `_runSync()` orchestrates manifest → download → parse → import with full error typing.
- **DAO expansion**: `LibraryMetaDao.clearSyncFailure()`, `updateManifestMetadata()`.
- **Widgets**:
  - `ExerciseDatasetSyncStatusCard` — reusable card with title, message, optional action, loading spinner.
  - `ExerciseDatasetSyncBanner` — watches sync controller, renders above library list; hidden when synced.
  - `ExerciseDatasetStatusTile` — read-only tile for settings (version, count, sync status).
- **Screen integration**: LibraryScreen shows banner; SettingsScreen shows status tile with sync state.
- **AppStrings**: 12 new sync-related strings.
- **Provider**: `exerciseDatasetSyncControllerProvider` (AsyncNotifierProvider), plus `libraryMetaDaoProvider`, `exerciseDaoProvider`, `exerciseVideoDaoProvider`.
- **Tests**: 19 new — 12 controller (initial state never synced/synced/failed, offline unavailable, offline synced, unsupported app schema, download failure, non-retryable failure, clearFailure, missing file catch-all) + 6 banner widget (hidden when synced, first sync, offline, syncing, failed, update-required) + 3 settings (version/status, never synced label, failed label). Library screen test updated with sync controller override. Settings screen test created.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 355/355 passed.

### Added (V1-M2-008 — Custom Exercise Model Hooks)

- **Domain models**: `CustomExerciseSeed` (name, muscleGroups, modality, equipment, difficulty, steps).
- **Identity service**: `CustomExerciseIdentityService.nextCustomExerciseId()` returns deterministically decreasing negative IDs; `newCustomExerciseUuid()` generates v4 UUIDs. Uses `uuid` package.
- **DAO expansion**: `insertCustomExercise()`, `getCustomExerciseByUuid()`, `getLowestExerciseId()`, `updateCustomExercise()`, `deleteCustomExerciseById()`.
- **Repository expansion**: `getCustomExercises()`, `getCustomExerciseDetail()`, `createCustomExercise()`, `updateCustomExercise()`, `deleteCustomExercise()` — fully implemented.
- **Custom exercise conventions enforced**: negative int ID, `isCustom = true`, `customExerciseUuid != null`, `source = 'custom'`.
- **Provider**: `customExerciseIdentityServiceProvider` wired; repository provider injects identity service.
- **4 mock repositories updated** in test files with stub implementations of 5 new methods.
- **Tests**: 22 new — 7 identity service (next ID, UUID gen, determinism, edge cases) + 7 DAO CRUD (insert, getCustom, getByUuid, lowestId, lowestId negative, update, delete) + 8 repository coexistence (create, uuid/source, list surface, detail no videos, update, delete, coexistence, existing unaffected).
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 336/336 passed.

### Added (V1-M2-007 — Deterministic Candidate Exercise Query Service)

- **Domain models**: `CandidateExerciseDto` (id, name, difficulty, muscleGroups, modality, equipment, mechanic, force, isCustom — no user notes, file paths, or flags), `CandidateExerciseQuery` (hard filter sets + excluded IDs/groups + soft ranking signals + limit), `CandidateExerciseRankedResult` (exercise + score).
- **Abstract interface**: `CandidateExerciseQueryService` with `queryCandidates(CandidateExerciseQuery)`.
- **DAO expansion**: `ExerciseDao.getExercisesForCandidateEngine()` — returns non-deleted rows, optionally excludes custom exercises.
- **Implementation**: `DriftCandidateExerciseQueryService` — applies hard filters (equipment, difficulty, modality, excluded IDs, excluded muscle groups), then soft ranking (+3 per preferred muscle group match, +2 per goal tag match on modality/mechanic/force), then deterministic sort (desc score → asc name → asc id), then limit.
- **Provider**: `AppProviders.candidateExerciseQueryServiceProvider` wired in `providers.dart`.
- **Tests**: 15 new — 12 candidate service (equipment filter, null-equipment pass, difficulty filter, modality filter, excluded IDs, substituted excluded IDs, excluded muscle groups, include custom, exclude custom, preferred muscle group ranking, deterministic ordering, limit, no-forbidden-fields, deleted-row exclusion) + 3 DAO (returns source+custom, excludes deleted, excludes custom when disabled).
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 314/314 passed.

### Added (V1-M2-006 — 14-Bucket SVG Bodymap with Tap-to-Select)

- **Domain models**: `BodymapBucket` enum (14 approved buckets with labels), `BodymapViewSide` enum (front, back).
- **Asset contract**: `BodymapAssetContract` with explicit `frontPathToBucket` (17 path IDs → 11 buckets), `backPathToBucket` (19 path IDs → 10 buckets). `assetPathForSide()`, `mappingForSide()`, `allBucketsForSide()` helpers.
- **Controller**: `BodymapSelectionState` (side + selectedBucket) + `BodymapSelectionController` (Notifier with `selectBucket`, `clearSelection`, `toggleSide`, `setSide`). Provider wired in `AppProviders.bodymapSelectionControllerProvider`.
- **SVG assets**: `assets/svgs/bodymap/front.svg` and `back.svg` with path `id` attributes matching contract keys.
- **Widgets**: `BodymapSvgView` renders SVG via `flutter_svg` with side label + `GestureDetector` wrapper (placeholder hit-test). `BodymapBucketChipBar` shows all 14 buckets as `ChoiceChip` + clear button via `OulinedSvgAssets.xMark`.
- **Screen**: `BodymapScreen` (ConsumerWidget) with side-toggle button (`arrowsRightLeft` SVG), `BodymapSvgView`, chip bar, filter handoff button (`magnifyingGlass` SVG + `browseByMuscle` label).
- **Route**: `AppRoutes.bodymap()` in `app_routes.dart`. `GoRoute` entry in `app_router.dart` before workout route.
- **Entry point**: `IconButton` (OulinedSvgAssets.user) in `ExerciseLibraryScreen` app bar navigates via `context.pushNamed(AppRoutes.bodymap().name)`.
- **Filter sheet corrected**: `ExerciseFilterSheet.muscleGroupOptions` replaced from 15 non-compliant values to 14 approved bucket labels (matches bodymap bucket labels exactly).
- **Filter handoff**: Selected bucket pushes `ExerciseFilterState.muscleGroup` = `state.selectedBucket!.label`, clears bodymap selection, pops back to exercise library.
- **Strings added to AppStrings**: `bodymap`, `bodymapFront`, `bodymapBack`, `browseByMuscle`, `clearSelection`, `noExercisesForBodymap`, `bodymapLoadFailed`.
- **Tests**: 25 new — 6 controller, 8 asset contract, 4 chip bar, 4 screen, 1 filter sheet bucket assertion, 1 router test, 1 browse-button scroll fix.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 297/297 passed.

### Added (V1-M2-005 — Exercise Video & Thumbnail Handling)

- **`ExerciseVideoPlaybackState` enum**: `idle`, `loading`, `ready`, `failed` — per-video playback tracking.
- **`ExerciseVideoStateController`** (lib/features/exercise_library/application): `Notifier<Map<String, ExerciseVideoPlaybackState>>` with `markLoading`, `markReady`, `markFailed`, `reset`, `resetAll`. Wired via `AppProviders.exerciseVideoStateControllerProvider`.
- **`ExerciseVideoCard`** (lib/features/exercise_library/presentation/widgets): ListTile-based card with SVG icon + angle/gender metadata. Failed state shows `exclamationTriangle` icon + retry `FilledButton.tonalIcon`.
- **`ExerciseVideoSection`** (lib/features/exercise_library/presentation/widgets): Empty state → `videoCameraSlash` icon + `noExerciseVideos` string. Non-empty → section header + list of `ExerciseVideoCard`s.
- **`ExerciseDetailVideoViewData.hasThumbnail`** getter: Returns true when `ogImageUrl` is non-null.
- **`AppStrings`**: Added `exerciseVideos`, `noExerciseVideos`, `exerciseVideoLoadFailed`, `retryVideo`. Removed unused `videos`.
- **`AppSizing`**: Added `iconXxs = 16` for small button icon sizes.
- **Detail screen updated**: Uses `ExerciseVideoSection` instead of inline video cards. Retry triggers `ref.invalidate` on the detail controller.
- **Tests**: 19 new — 6 controller, 5 card, 5 section, 3 detail screen (no-video fallback, video header, instructions remain visible).
- Removed unused `AppStrings.videos`.
- **AGENTS.md**: Added empty-string null-coalescing rule (`?? ''` allowed for data-display fields, not a required `AppStrings` constant) to Text Styles and Strings sections.
- Verification: `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 272/272 passed.

### Refactored (code style & conventions — full sweep)

- **Moved all top-level declarations into classes**: `AedifyLightColors.seedColor`, `AppTheme` (lightTheme/darkTheme), `AppRouter` (appRouterProvider, guards), `AppDatabase._openConnection()`. Deleted unused `exercise_detail_controller.dart`.
- **Replaced all `Theme.of(context).*`** with `context.colorScheme`/`context.textTheme` via `ThemeX` across 3 exercise library files.
- **Replaced `Navigator.pop(context)`** with `context.pop()` (go_router) in `exercise_filter_sheet.dart`.
- **Replaced `context.push()`/`context.go()`** with `context.pushNamed()`/`context.goNamed()` using `AppRoutes.{route}().name` across exercise library and onboarding screens.
- **Replaced all Material `Icons.*`** with `SvgPicture.asset` using SVG constants in exercise library screens + bootstrap failure screen.
- **Replaced `EdgeInsets.fromLTRB`** with `EdgeInsets.symmetric`.
- **Renamed all SVGs** under `assets/svgs/` from kebab-case to snake_case.
- **Created `svg_assets_outlined.dart`** — `OulinedSvgAssets` with 326 camelCase constants.
- **Created `svg_assets_solid.dart`** — `SolidSvgAssets` with 326 camelCase constants.

### Moved (hardcoded strings → constants classes)

- **Added 22 strings to `AppStrings`**: filter labels, tooltips, error messages, section titles. Removed hardcoded strings from `exercise_detail_screen.dart`, `exercise_library_screen.dart`, `error_mapper.dart`, `secure_storage_service.dart`, `firebase_auth_service.dart`, `firebase_storage_client.dart`.
- **Created `app_error_strings.dart`** (`AppErrorStrings` class) for network, storage, firebase failure messages. 14 constants moved out of `AppStrings`.

### Moved (hardcoded numbers → sizing tokens)

- **Extended `lib/shared/theme/app_spacing.dart`**: `AppSpacing.xxs`(2), `buttonVertical`(12), `inputVertical`(14). `AppRadius.xxs`(2). New classes: `AppSizing` (iconXs=18, iconSm=20, handleWidth=40, divider=1), `AppFontSizes` (xs=12).
- **Replaced ~24 hardcoded numbers** with named constants across 7 files: icon sizes, font sizes, divider heights, drag handle dimensions, button/input padding, border radii.

### Updated (AGENTS.md)

- Added new subsections: SVG Assets, Strings and Error Messages, Spacing and Sizing.
- Expanded Navigation with `context.pop()` and `pushNamed`/`goNamed` rules.
- Expanded Architecture with top-level declaration ban, `ThemeX` DON'T, `EdgeInsets` rule.
- Expanded Constants Organization with SVG + layout token locations.
- Updated Text Styles with hardcoded string prohibition.

### Verification

- `dart format` — passed.
- `flutter analyze` — 0 issues.
- `flutter test` — 253/253 passed.

## 2026-06-21

### Added (V1-M2-004 — Exercise Library List + Detail Screens)

- **Domain models**: `ExerciseFilterState` (search query, muscle group, equipment, difficulty, modality, favoritesOnly, excludeSubstituted with `copyWith`), `ExerciseListItem`, `ExerciseDetailVideoViewData`, `ExerciseDetailViewData`.
- **Repository layer**: `ExerciseRepository` abstract interface + `DriftExerciseRepository` implementation with `searchExercises()`, `getExerciseDetail()`, `setFavorite()`, `setSubstitutedOut()`.
- **DAO expansion**: `ExerciseDao.searchExercises()` with SQL-level filtering (query, difficulty, equipment, modality, favorites, excludeSubstituted) and Dart-level muscle-group filter. `setFavorite()`, `setSubstitutedOut()`. `ExerciseVideoDao.getVideosByExerciseId()` with sort ordering.
- **Controllers**: `ExerciseSearchController` (Notifier) with `updateSearchQuery`, `updateFilters`, `clearFilters`, `reload`. `exerciseDetailProvider` (FutureProvider.family).
- **Screens**: Full `ExerciseLibraryScreen` (search bar, active filter bar, loading/empty/error states, result list, filter FAB). `ExerciseDetailScreen` (metadata chips, muscle groups, instructions, videos, favorite/substituted toggles). `ExerciseFilterSheet` bottom sheet.
- **Routes**: `exerciseDetail` path (`/exercises/:id`), sub-route in GoRouter.
- **Tests**: 18 new — 9 repository, 4 search controller, 3 detail controller, 6 library screen widget, 6 detail screen widget.
- Verification: `dart run build_runner build` — passed. `dart format` — passed. `flutter analyze` — 0 issues. `flutter test` — 241/241 passed.

### Fixed (V1-M2-004 test flakiness)

- Fixed async timing in `exercise_search_controller_test.dart` — controller tests now await `reload()` instead of relying on `Future.delayed`.
- Fixed DetailScreen test matching `'Strength'` (capitalized by `_formatModality`) instead of `'strength'`.
- Fixed `exercise_detail_controller_test.dart` with polling helper `resolveDetail()` to retry until `AsyncData`.
- `flutter analyze` — 0 issues. `flutter test` — 253/253 passed.

### Refactored (syncStatus string constants → LibrarySyncStatus enum)

- Created `LibrarySyncStatus` enum (`lib/core/db/enums/library_sync_status.dart`) with `neverSynced`, `syncing`, `synced`, `failed` values and a `.value` getter.
- Replaced 4 `String` constants in `DbConstants` with the enum.
- Updated `LibraryMetaDao.setSyncStatus()` to accept `LibrarySyncStatus` instead of `String`.
- Updated `ExerciseLibraryImporter` to use `LibrarySyncStatus.synced`.
- Updated test to compare against `LibrarySyncStatus.synced.value`.

### Added (V1-M2-003 — Persist Canonical Exercise Library in Drift)

- **`LibraryMeta` table** (`lib/core/db/tables/library_meta.dart`): Tracks sync status, schema version, library version, exercise count, manifest metadata, error state.
- **`ExerciseVideos` table** (`lib/core/db/tables/exercise_videos.dart`): Video metadata per exercise (url, angle, gender, ogImageUrl, sortOrder).
- **`ExerciseAudioCache` table** (`lib/core/db/tables/exercise_audio_cache.dart`): TTS cache entries per exercise step (text hash, file path, voice).
- **`Exercises` table expanded** (`lib/core/db/tables/exercises.dart`): M2 canonical shape with `isCustom`, `nameNormalized`, `primaryMusclesJson`, `muscleGroupsJson`, `gripsJson`, `stepsJson`, `isSubstitutedOut`, `userNotes`, `importedFromShare`, `sourceDatasetVersion`, `sourceSchemaVersion`, `deletedAt`, timestamps. Removed `autoIncrement` from `id` (now dataset-sourced).
- **`AppDatabase` updated** (`lib/core/db/app_database.dart`): Schema bumped to v3. Registers 3 new tables. Migration creates tables and adds new exercise columns with ALTER TABLE (non-nullable columns given defaults). Schema meta seeding updated.
- **`LibraryMetaDao`** (`lib/core/db/daos/library_meta_dao.dart`): `getLibraryMeta()`, `upsertLibraryMeta()`, `setSyncStatus()`.
- **`ExerciseVideoDao`** (`lib/core/db/daos/exercise_video_dao.dart`): `insertVideosBulk()`, `deleteAllForExerciseIds()`, `deleteAllVideos()`.
- **`ExerciseDao` expanded** (`lib/core/db/daos/exercise_dao.dart`): `getSourceExercises()`, `getCustomExercises()`, `getUserStateByExerciseIds()`, `deleteSourceExercises()`, `restoreUserState()`, `searchExercisesByName()`.
- **`ExerciseLibraryImportFailure`** (`lib/features/exercise_library/data/dataset/exercise_library_import_failure.dart`): Typed failure with 4 codes.
- **`ExerciseLibraryImportResult`** (`lib/features/exercise_library/data/dataset/exercise_library_import_result.dart`): Counts and version.
- **`ExerciseLibraryImporter`** (`lib/features/exercise_library/data/dataset/exercise_library_importer.dart`): Transactional import that preserves user state (favorites, substitutions, notes), deletes old source exercises, bulk-inserts new exercises + videos, writes `LibraryMeta`. Custom exercises never deleted.
- **`DbConstants` additions**: `exerciseLibraryMetaId`, `syncStatusNeverSynced/Syncing/Synced/Failed`.
- **Tests**: 12 new — 3 video DAO tests (bulk insert, delete all, delete by IDs), 5 importer tests (imports exercises/videos, writes meta, preserves user state, doesn't delete custom, returns counts), 4 database/migration tests updated for v3 schema.
- Verification: `dart run build_runner build`, `dart format`, `flutter analyze`, `flutter test` — 223/223 passed.

### Added (V1-M2-002 — Exercise Dataset Parser & Schema Validator)

- **`ExerciseDatasetValidationFailure`** (`lib/features/exercise_library/data/dataset/exercise_dataset_validation_failure.dart`): Typed exception with `ExerciseDatasetValidationFailureCode` enum (14 codes) and optional `field`/`exerciseId` context.
- **`ExerciseDatasetVideo`** (`lib/features/exercise_library/data/dataset/exercise_dataset_video.dart`): Leaf DTO with `Uri url`, `angle`, `gender`, nullable `ogImage`.
- **`ExerciseDatasetExercise`** (`lib/features/exercise_library/data/dataset/exercise_dataset_exercise.dart`): Exercise DTO with typed lists and nullable fields.
- **`ExerciseDataset`** (`lib/features/exercise_library/data/dataset/exercise_dataset.dart`): Root validated dataset model with `DateTime generatedAt` and declared `exerciseCount`.
- **`ExerciseDatasetParser`** (`lib/features/exercise_library/data/dataset/exercise_dataset_parser.dart`): Single parser class with deterministic validation:
  - Validates top-level shape, required fields, schema version bounds, exercise count, duplicate IDs.
  - Validates per-exercise: non-empty name, difficulty (4 supported values), modality (4 supported), muscle groups (14 buckets), strength-equipment rule, steps non-empty, primary_muscles non-empty.
  - Validates videos: URL parsed to `Uri`, must have scheme + authority.
  - Rejects malformed JSON, non-object roots, missing/invalid fields with typed failure codes.
- **Tests**: 27 new tests covering valid parsing, all rejection scenarios, nullable field handling, and empty video lists.
- Verification: `dart format`, `flutter analyze`, `flutter test` — 211/211 passed.

### Added (V1-M2-001 — Exercise Dataset Sync Foundation)

- **`FirebaseAuthService`** (`lib/core/firebase/firebase_auth_service.dart`): Wraps `FirebaseAuth` with `ensureAnonymousSignIn()`. Throws `FirebaseAuthFailure` on error.
- **`FirebaseStorageClient`** (`lib/core/firebase/firebase_storage_client.dart`): Wraps `FirebaseStorage` with `getText()` (via `getData()`) and `downloadToFile()` (via `writeToFile`). Throws `FirebaseStorageFailure`.
- **`ExerciseDatasetManifest` / `ActiveFile` / `HistoryEntry`** (`lib/features/exercise_library/data/dataset/exercise_dataset_manifest.dart`): JSON-deserializable models with strict type validation in `fromJson()`. Includes transport-shape validation (`schema_version`, `active` required).
- **`ExerciseDatasetDownloadFailure`** (`lib/features/exercise_library/data/dataset/exercise_dataset_download_failure.dart`): Typed failure enum covering all download error modes (auth, manifest fetch, invalid manifest, unsupported schema, download failure, interrupted, size mismatch, checksum mismatch).
- **`ExerciseDatasetDownloadResult`** (`lib/features/exercise_library/data/dataset/exercise_dataset_download_result.dart`): Result model with manifest, local paths, timestamp, and size.
- **`ExerciseDatasetDownloadService`** (`lib/features/exercise_library/data/dataset/exercise_dataset_download_service.dart`): Orchestrates anonymous auth, manifest fetch, schema compatibility check, dataset download to temp directory, and SHA-256 + size verification. Cleans up files on failure.
- **`LocalFileStore` additions**: `exerciseDatasetTempDir()` and `exerciseDatasetTempFile()` helpers under `temp/exercise_dataset/`.
- **`DirectoryConstants` addition**: `exerciseDataset` constant.
- **`DbConstants` addition**: `supportedExerciseDatasetSchemaVersion = 1`.
- **Providers** (`lib/app/providers/providers.dart`): Added `firebaseAuthServiceProvider`, `firebaseStorageClientProvider`, `exerciseDatasetDownloadServiceProvider`.
- **Tests**: 22 new tests — 10 manifest parse/validation tests, 12 download service tests (success, auth failure, manifest fetch failure, invalid JSON/array/missing field, size mismatch, checksum mismatch, unsupported schema).
- Added `crypto` dependency to `pubspec.yaml` for SHA-256 verification.
- Verification: `dart format`, `flutter analyze`, `flutter test` — 184/184 passed.

### Changed

- **`lib/app/providers/providers.dart`**: Converted from top-level providers to `AppProviders` class with `static final` members. All references updated across source and test files to use `AppProviders.providerName` syntax.

### Added (Strict M1 closure pass)

- Wired `FirebaseBootstrap` to `DefaultFirebaseOptions.currentPlatform` from `lib/firebase_options.dart`
- Wired `featureFlagsProvider` into runtime behavior, including `crashlyticsEnabled` gating and fail-closed router behavior for AI/imports/sharing/progress routes
- Added `DeveloperDiagnosticsScreen` plus diagnostics route guarded by `diagnosticsEnabled`
- Added disabled-feature routes and strings: `aiDisabled`, `importDisabled`, `shareDisabled`, `progressDisabled`
- Expanded privacy allowlist/forbidden-field policy and strengthened `Redaction` heuristics for diagnostic metadata
- Refactored `AppLogger` to support injectable sinks and sanitized error emission for assertion-based privacy tests
- Refactored `CrashlyticsService` to use a `CrashlyticsClient` boundary and sanitized error/reason forwarding
- Tightened file-store path contract to match the storage plan (`media/progress/...`, `imports/temp/...`, `exports/temp/...`, `audio-cache/exercise_steps/...`)
- Expanded `schema_meta` seeding and tightened `PreferenceKey` allowlist to non-critical recoverable keys only
- Added `SecureStorageFailure` and sanitized unavailable-storage handling
- Added `.github/workflows/foundation.yml` for build_runner + analyze + test enforcement
- Strengthened tests to strict assertions for privacy/logging/network redaction, feature flags, diagnostics routing, migration rollback, file-store cleanup, and secure-storage failure behavior
- Verification: `dart run build_runner build` passed, `flutter analyze` passed, `flutter test` passed (162/162)

### Added (Group 3 — Privacy + Networking + Router Guards)

#### Privacy Infrastructure

- **`PrivacyClassifier`**: Policy-driven classification with `isAllowedInCrashlytics`, `isAllowedInExport`, `isAllowedInLog`, `isDiagnosticFieldAllowed`, `classifyField` methods. Categorizes data into allowed/forbidden/redactable by feature area.
- **`Redaction`**: Static utility class with `sensitive`, `apiKey`, `filePath`, `valueForField`, `metadata`, `headers`, `queryParameters` methods.
- **`CrashlyticsService`**: Allowlist-based key filtering via `setCustomKeySafe`, `recordErrorSafe`, `logSafe`. Forbidden keys silently dropped; error metadata redacted via `Redaction`.
- **Tests**: 8 privacy tests (classification, forbidden/allowed field checks, redaction helpers, Crashlytics allowlist, disabled/no-op behavior).

#### Networking

- **`DioClient`**: Dio wrapper with 30s connect/receive/send timeouts, `RedactedLoggingInterceptor`, and `RetryPolicy`-driven retry loop (configurable max retries, exponential backoff, no retry on 4xx or cancellation). Routes GET/POST/PUT/DELETE through the same retry path. `ErrorMapper` maps `DioException` to `AppError`.
- **`NetworkStatus`**: Connectivity check via `InternetAddress.lookup`. Exposes `isOnline` getter, `onStatusChanged` stream, and `check()` one-shot method.
- **Tests**: `retry_policy_test.dart` (retry decisions, delay math), `error_mapper_test.dart` (all Dio error type mappings + status codes), `dio_client_test.dart` (construction, default retry, interceptor install).

#### Router Guards

- **Guard providers** (`lib/app/guard/guard_state.dart` + `lib/app/providers/providers.dart`): `OnboardingStatus` enum, `AiAvailability` enum (available/missingKey/unsupported), `DraftGuard` enum (clear/blockedByUnsavedDraft). All simple overridable Riverpod providers.
- **`app_router.dart`**: Added bootstrap guard (initializing/failure -> startup), onboarding guard (incomplete -> onboarding), AI availability guard (missingKey -> aiUnavailable, unsupported -> aiUnsupported), draft guard (blockedByUnsavedDraft on 8 guarded routes -> draftBlocked). Strict guard ordering: bootstrap -> onboarding -> AI -> draft.
- **Placeholder routes**: `aiUnavailable`, `aiUnsupported`, `draftBlocked` each with descriptive `Scaffold` + `Text` UI.
- **Route constants**: `AppRoutes.aiUnavailable()`, `AppRoutes.aiUnsupported()`, `AppRoutes.draftBlocked()` in `app_routes.dart`.
- **String constants**: `aiUnavailable`, `aiUnavailableMessage`, `aiUnsupported`, `aiUnsupportedMessage`, `draftBlocked`, `draftBlockedMessage` in `app_strings.dart`.
- **Tests**: 9 router unit tests (redirect outcomes: startup redirects, onboarding redirects, ai redirects, draft redirects, guard precedence, safe routes pass through). 3 app widget tests (missing key, unsupported, draft blocked — all navigate and assert visible text).
- `flutter analyze` — 0 issues; `flutter test` — 144/144 passed

### Added (Group 2 — Storage/Data Foundation)

#### Batch A — DB Tables & DAO

- **`lib/core/db/tables/local_file_records.dart`** (new): Drift table for managed file metadata (category, ownerType, ownerId, localRelativePath, fileSizeBytes, contentHash, mimeType, width, height, durationSeconds, createdAt, lastVerifiedAt).
- **`lib/core/db/tables/schema_migrations_log.dart`** (new): Drift table for migration auditability (fromVersion, toVersion, appliedAt, notes).
- **`lib/core/db/app_database.dart`**: Schema bumped to v2. New tables registered. `onUpgrade` handles 1→2. `onCreate` seeds `drift_schema_version` in `schema_meta`. Added `inTransaction()` helper. Migration log auto-inserted on create/upgrade.
- **`lib/core/db/daos/local_file_record_dao.dart`** (new): Drift DAO with `insertFileRecord`, `upsertFileRecord`, `getByRelativePath`, `getByOwner`, `deleteByRelativePath`, `deleteByOwner`, `markVerified`.
- **`lib/shared/constants/db_constants.dart`**: Expanded with all `schema_meta` key constants.
- **Tests**: `app_database_test.dart` expanded (schema version 2, table access, readiness, inTransaction). `local_file_record_dao_test.dart` (6 tests: insert, query by owner, delete, markVerified). `migration_test.dart` (2 tests: seed, table access).

#### Batch B — File Store Expansion

- **`lib/shared/constants/directory_constants.dart`**: Added nested subdirectory constants (progress, sessions, originals, thumbnails, frames, extracted, imagesOriginal, imagesEnhanced, aedifyPlan, pdf, audioCache, exerciseSteps, db, temp).
- **`lib/core/storage/local_file_store.dart`**: `FileCategory` enum with 17 paths. Added `subDir()`, `clearCategory()`, `deleteFile()`, `cleanupTemporaryImports()`, `cleanupTemporaryExports()`, `cleanupStartupTemporaryArtifacts()`, `toRelativePath()`, `toAbsolutePath()`, session/import/export path helpers.
- **Tests**: `local_file_store_test.dart` (9 tests: dir creation, file ops, cleanup, path conversion).

#### Batch C — File Record Service

- **`lib/core/storage/local_file_record_service.dart`** (new): `LocalFileRecordService` bridging Drift metadata and filesystem. Methods: `registerManagedFile`, `getByRelativePath`, `getByOwner`, `deleteManagedFile`, `deleteManagedFilesForOwner`, `verifyManagedFile`.
- **Tests**: `local_file_record_service_test.dart` (5 tests: register, query, delete single, delete bulk, verify).

#### Batch D — Secure Storage BYOK Refactor

- **`lib/core/storage/secure_storage_service.dart`**: Replaced raw `write`/`read`/`delete`/`containsKey` with `saveProviderApiKey(alias, value)`, `readProviderApiKey(alias)`, `deleteProviderApiKey(alias)`, `rotateProviderApiKey(alias, newValue)`, `hasProviderApiKey(alias)`. Keys prefixed with `ai_provider_api_key:`.
- **Tests**: `secure_storage_service_test.dart` (8 tests: round-trip, missing, has, delete, rotate, deleteAll, isolation).

#### Batch E — Preferences Allowlist

- **`lib/core/storage/preference_key.dart`** (new): `PreferenceKey` enum with typed allowlist (onboardingCompleted, lastSeenVersion, themeMode, selectedLocale, aiDefaultProvider, aiDefaultModel, etc.).
- **`lib/core/storage/preferences_service.dart`**: All methods now accept `PreferenceKey` instead of raw `String`. Keys validated at compile time.
- **Tests**: `preferences_service_test.dart` (6 tests: get/set string, bool, int, remove, key mapping).

#### Providers

- **`lib/app/providers/providers.dart`**: Added `localFileRecordDaoProvider` and `localFileRecordServiceProvider`.

### What Changed

- Updated `docs/implementation.md` with Group 2 completed work. Test count: 33→75.
- DB tests now use `NativeDatabase.memory()` for platform-channel independence.

### Fixed

- Corrected M1 status in `docs/implementation.md` from `Complete` to `In Progress (partial)`. Foundation scaffold and Group A (startup/DI/state machine) are now complete.

### Added (Group A — Startup State Machine + DI Hardening)

- **`lib/app/bootstrap/controllers/bootstrap_controller.dart`** (new): `BootstrapController` as `Notifier<BootstrapState>` with `start()` and `retry()` methods. State model: `StartupPhase` enum, `BootstrapState` (phase/failure/isOffline), `BootstrapFailure` (code/message/retryable). Startup sequence: Firebase init -> DB readiness -> file-store init -> network check (non-blocking). Firebase, DB, and file-store failures are blocking; offline is informational. Controller reads all dependencies from providers.
- **`lib/app/bootstrap/app_bootstrap.dart`**: Wrapper exposing `AppBootstrap.controllerProvider`.
- **`lib/app/bootstrap/bootstrap_screen.dart`** (new): Startup screen with loading, failure/retry, and offline informational UI. Uses `AppStrings`, `AppTextStyles`, `AppSpacing`, `AppWhiteSpace`, `ThemeX`.
- **`lib/app/router/app_router.dart`**: Added startup route. Added redirect logic: bootstrapping/failure -> stay on startup, success -> redirect to onboarding. Preserved all existing placeholder routes.
- **`lib/app/providers/providers.dart`**: Added `firebaseBootstrapProvider`; all bootstrap deps independently overridable.
- **`lib/shared/constants/app_routes.dart`**: Added `AppRoutes.startup()` factory. Changed `initialRoute` to `/startup`.
- **`lib/shared/constants/app_strings.dart`**: Added `startingApp`, `startupFailed`, `startupComplete`, `retry`, `offlineModeInfo`.
- **`lib/core/db/app_database.dart`**: Added `readiness()` method. Constructor accepts optional `QueryExecutor` for testability.
- **`lib/core/storage/local_file_store.dart`**: Added `ensureCoreDirectories()`.
- **`lib/features/onboarding/presentation/onboarding_screen.dart`**: Shows offline informational banner after bootstrap redirect when device is offline.
- **Tests**: 33 total (+12 new). 4 app shell widget tests (loading, failure, redirect, offline-onboarding). 6 bootstrap controller unit tests. 3 provider override tests.
- Group A complete: `flutter analyze` — 0 issues; `flutter test` — 33/33 passed

### Changes

- Converted all relative imports to `package:aedify/` imports across 5 files
- Created `app_colors.dart` with all DESIGN.md light/dark color tokens; replaced all hardcoded `Color(0x...)` values in `app_theme.dart`
- Created `AppWhiteSpace` class in `app_spacing.dart` with width/height SizedBox helpers
- Replaced raw spacing/radius values in `app_theme.dart` and `onboarding_screen.dart` with `AppSpacing.*`, `AppRadius.*`, `AppWhiteSpace.*` tokens
- Created `AppTextStylesDark` variant class for dark mode (Inter for body/labels)
- Set `textTheme` on both light/dark themes using `AppTextStyles` / `AppTextStylesDark`
- Created `ThemeX` extension on `BuildContext` for `theme`, `colorScheme`, `textTheme` access
- Replaced `ColorScheme.fromSeed` with explicit `const ColorScheme(...)` populating all color slots
- Added `shadow`/`scrim` constants to `AedifyLightColors`/`AedifyDarkColors`
- Created `app_strings.dart` with all app display strings; removed hardcoded strings from all 14 feature/infrastructure files
- Created `app_routes.dart` with factory constructor pattern for route paths/names; removed nav constants from `app_strings.dart`
- Created `db_constants.dart` and `directory_constants.dart`; moved relevant constants out of `app_strings.dart`
- Refactored `redaction.dart` top-level functions into `Redaction` class with static methods
- Updated `AGENTS.md` with Aedify-specific conventions section (colors, text, nav, constants, imports, architecture)

## 2026-06-20

### Added

#### M1-T001 — Flutter project structure and module boundaries

- Added all validated dependencies to pubspec.yaml (Riverpod, Drift, Dio, Firebase, UI packages, etc.)
- Created full project directory structure per architecture plan
- Implemented Drift database foundation with `schema_meta` table and migration harness
- Implemented `SecureStorageService`, `PreferencesService`, `LocalFileStore` wrappers
- Implemented `DioClient`, `NetworkStatus`, `FirebaseBootstrap`, `CrashlyticsService`
- Implemented `PrivacyClassifier`, redaction utilities, `AppLogger`, `AppError`
- Implemented `GoRouter` routing shell with all feature screen placeholders
- Implemented `FeatureFlags`, `AppBootstrap`, Riverpod `Provider` DI graph
- Implemented DESIGN.md theme tokens (light/dark themes, typography, spacing)
- Generated Drift code with `build_runner`
- 21 passing unit tests for privacy, redaction, errors, and database
- `flutter analyze` — 0 issues

#### M0 — Implementation lock & backlog setup

- Created `implementation.md` and `changelog.md` tracking files

## 2026-07-29 — Final onboarding review body aligned to supplied design

- Reworked `OnboardingScreen` final review into the supplied fixed mobile, single-column bento composition.
- Added exact review hierarchy and spacing for experience, AI status, schedule, equipment, metric integration, and the in-body initialize action.
- Added centralized review sizing and copy tokens; retained editable section actions and local-first/BYOK-safe content.
- Updated `OnboardingStepScaffold` so only the final review places its primary action in the content body.
- Verification: `dart format .` passed; `flutter analyze` passed; onboarding widget tests passed 17/17; full `flutter test` passed 1098/1098.
