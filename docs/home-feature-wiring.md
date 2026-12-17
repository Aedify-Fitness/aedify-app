# Home analytics and quick-action wiring

Date: 2026-11-06. Follow-up to the user's Home screenshots. The earlier M0–M6 closure missed Home integration even though the underlying Stats and progress-media flows existed. This follow-up closes those four entries; M7 remains unstarted.

## Behavior

- Plateau checks subscribe to the existing local detector. Only active plateau evaluations use the alert treatment/count; insufficient history, paused/unknown context, dismissal, loading and safe retry states remain truthful. The card opens local Stats review. Future AI trainer suggestions are not introduced.
- Weekly volume subscribes to the same working-set analytics mapper and saved units as Stats. It shows the current local calendar week, excludes other weeks and warm-ups through the existing query boundary, updates after committed log changes, and offers Stats/retry. No eligible weighted work is displayed as zero with explanatory copy.
- Log Bodyweight opens the shared measurement editor with only the weight field. Unit loading/failure has an explicit cancel/retry state; units stay fixed during entry. Explicit Save validates and converts to canonical kilograms through the existing analytics controller/repository. Cancel and invalid input do not write. SQL failures preserve the input for retry and display safe copy.
- Progress Photo opens the existing named progress-capture route. Feature and unsaved-draft guards remain owned by the production router; selection and persistence use the existing M6 capture/review/Save flow.
- Shortcuts preserve their normal minimum size and grow with content. Larger text uses one column without shrinking its labels. Signal cards use shared light/dark theme, typography, spacing and SVG tokens; the error treatment is reserved for actual active plateau flags.

No schema, package, native adapter, AI, remote-service or persistence-ownership changes. The user-held M2/M3 live checks and M6 physical-device checks remain held. The Generate Workout shortcut still belongs to a future milestone.

## Verification

`dart format .` checked 915 files; `flutter analyze` reported no issues; all **2,021/2,021 host tests passed** in 2m28s with concurrency 2, zero failures/skips. The focused Home/Stats/production-router gate passed **67/67**. Synthetic 320px/2×-text light/dark signal, volume and weight-entry previews were reviewed; field units remain visible and labels grow without clipping. Focused regressions exercise live week/unit changes, active/dismissed detector updates, empty/loading/error/retry, real in-memory SQLite measurement save/cancel/validation/failure/retry, unit stability, enabled capture routing, production Stats branch/capture guard and 320px/2× text in both themes. Existing Stats form and routing regressions remain part of the gate.

The connected iPhone 18 Pro debug app was refreshed: hot reload was rejected by the running session, hot restart succeeded, and the runtime-error check reported no errors afterward. Native adapter/physical-device acceptance checks are not repeated for this Dart/UI wiring change. Existing M5/M6 native evidence remains in the earlier closure documents; physical checks remain user-held. Evidence logs: `/private/tmp/aedify-home-wiring-{format,analyze,focused,tests}.log`; synthetic previews: `/private/tmp/aedify-home-wiring-previews/`. Initial fixture checks exposed an obsolete container assertion, an unpumped scroll, imperative-route URL expectations and Drift teardown timing; these were corrected without weakening behavior assertions. Large-text overflow and unit truncation were fixed in the product UI.

Optional synthetic host captures are produced only when the focused test is run with `--dart-define=HOME_WIRING_PREVIEWS=DESTINATION`.

## Changed files

- `lib/features/home/presentation/home_screen.dart`: live summary composition and enabled, adaptive quick actions.
- `lib/features/home/presentation/home_training_signals.dart`, `home_bodyweight_dialog.dart`, `lib/features/home/home_strings.dart`: provider-backed summaries, unit-gated entry and feature copy.
- `lib/features/analytics/presentation/widgets/analytics_measurement_dialog.dart`, `analytics_insights_panel.dart`, `lib/features/analytics/analytics_strings.dart`: shared editor and its existing Stats entry point.
- `lib/shared/constants/app_strings.dart`: removed obsolete Home placeholder copy.
- `test/features/home/presentation/home_feature_wiring_test.dart`, `home_screen_test.dart`, `test/app/router/app_router_test.dart`: regressions and updated surface contract.
- `docs/home-feature-wiring.md`, `docs/implementation.md`, `docs/changelog.md`, `docs/m0-m6-gap-closure.md`: current follow-up status and evidence.

Sources: locked PRD FR-7.1/FR-7.4/FR-7.1.4/FR-13.1 and progress-media capture requirements; existing M5/M6 architecture/roadmap, shared tokens in DESIGN.md. Locked source references are unchanged.
