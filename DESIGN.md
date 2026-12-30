# Aedify Design System v2 — Flutter Implementation

This document is the self-contained visual design system for Aedify. It is
written for Flutter implementation, so all dimensions, spacing, radii, font
sizes, line heights, letter spacing, and shadows use Flutter logical pixels
unless explicitly stated otherwise.

**Version:** v2 ("Calm by default. Bright when it counts."), adopted
2026-12-17 with explicit user approval. It replaces v1 "Serene Professional".
The reference canvas is the "Aedify app UI" design (pages: Design system, Core
screens, Onboarding, Training, Library & stats, Progress media, Account,
settings & AI, Dialogs, Bottom sheets), each in Daylight and Night.

Code source of truth:

- `lib/shared/theme/app_colors.dart` — raw palette (`AedifyPaletteLight`,
  `AedifyPaletteDark`), Material role mapping (`AedifyLightColors`,
  `AedifyDarkColors`), and the `AppSemanticColors` theme extension.
- `lib/shared/theme/app_text_styles.dart` — type scale.
- `lib/shared/theme/app_spacing.dart` — spacing, radii, sizing, font sizes.
- `lib/app/theme/app_theme.dart` — `ThemeData` and component themes.
- `lib/shared/theme/app_button_styles.dart` — primary, secondary, and
  destructive action styles.

## Flutter Unit Rules

- Treat every numeric size as a Flutter logical pixel value, suitable for
  `EdgeInsets`, `SizedBox`, `BorderRadius`, `BoxConstraints`,
  `TextStyle.fontSize`, and `TextStyle.letterSpacing`.
- Colors are written as design hex values. In Flutter, convert `#RRGGBB` to
  `Color(0xFFRRGGBB)`.
- Typography lists `lineHeight` (logical pixels) and `height`
  (`lineHeight / fontSize`, the Flutter `TextStyle.height` multiplier).
- Font weights use Flutter naming: `FontWeight.w400` … `FontWeight.w700`.
- Letter spacing is in logical pixels (design `em` values × font size).
- `full: 9999.0` means a pill/capsule radius.
- Prefer constants in code (`AppSpacing.md`, `AppRadius.card`,
  `AppTextStyles.bodyMd`, `context.semanticColors.ember`) over literals.

---

## Overview

Cool, quiet grounds keep long sessions easy on the eyes. Aedify blue, taken
from the logo, marks the next action. Ember is saved for streaks, PRs, and
destructive confirmations, so every win stands out. Iris is the second data
series and planning state. Every text pair meets 4.5:1 in both modes.

The system uses:

- cool paper (Daylight) and deep navy (Night, never pure black) grounds;
- flat cards on a 1 px Line — never a shadow on routine chrome;
- pill-shaped actions with a 52 px primary height and ≥ 44 px touch targets;
- Inter Tight for display, titles and numbers; Inter for text;
- a 4 pt spacing grid with a 20 px screen margin;
- one high-emphasis navy hero card per screen at most (e.g. "Scheduled today").

---

## Theme Tokens

### Palette

| Token        | Daylight  | Night     | Role                                         |
| ------------ | --------- | --------- | -------------------------------------------- |
| `background` | `#F6F7F9` | `#0A0F1A` | Screen ground                                |
| `surface`    | `#FFFFFF` | `#121A29` | Cards, sheets, dialogs, inputs               |
| `surface2`   | `#EDF0F4` | `#1B2436` | Secondary fills, back buttons, tracks        |
| `line`       | `#E1E5EC` | `#243049` | 1 px separators, card and input borders      |
| `ink`        | `#0B1B3A` | `#EEF2F8` | Primary text; hero card fill                 |
| `ink2`       | `#56607A` | `#9AA6BC` | Secondary text, inactive icons               |
| `blue`       | `#1F5BFF` | `#4C8DFF` | Fill for the next action, selected states    |
| `onBlue`     | `#FFFFFF` | `#06122B` | Text and icons on `blue`                     |
| `blueText`   | `#1C4FE6` | `#7FB0FF` | Blue text, icons, progress marks, focus ring |
| `ember`      | `#B23F0E` | `#FF8A5B` | Streaks, PRs, plateau alerts, destructive    |
| `emberSoft`  | `#FDEBE2` | `#3A2219` | Ember tinted surfaces and tags               |
| `iris`       | `#5B3FD6` | `#B3A3FF` | Second data series, planning ("Deload week") |
| `irisSoft`   | `#EEEAFF` | `#251E45` | Iris tinted surfaces and tags                |
| `scrim`      | `#060C1A` @ 50% | same | Modal barrier                              |

### Material role mapping

Existing widgets read `ColorScheme` roles. v2 maps them as follows (both
modes unless noted):

| Material role                | Daylight             | Night                |
| ---------------------------- | -------------------- | -------------------- |
| `surface`                    | `background`         | `background`         |
| `surfaceContainerLowest`     | `surface` (cards)    | `surface` (cards)    |
| `surfaceContainerLow`        | `surface2`           | `surface2`           |
| `surfaceContainer`           | `#E6EAF0`            | `#202A3E`            |
| `surfaceContainerHigh`       | `#DEE3EA`            | `#263149`            |
| `surfaceContainerHighest`    | `#D3DAE4`            | `#2D3952`            |
| `onSurface` / `onSurfaceVariant` | `ink` / `ink2`   | `ink` / `ink2`       |
| `outlineVariant`             | `line`               | `line`               |
| `outline` (≥ 3:1 UI marks)   | `#7C869B`            | `#6B7894`            |
| `primary` / `onPrimary`      | `blue` / `onBlue`    | `blue` / `onBlue`    |
| `secondary` / `onSecondary`  | `blueText` / `onBlue`| `blueText` / `onBlue`|
| `primaryContainer`           | `ink` (hero)         | `blue` (fill)        |
| `onPrimaryContainer`         | `background`         | `onBlue`             |
| `secondaryContainer`         | `blue` (fill)        | `surface2` (tonal)   |
| `onSecondaryContainer`       | `onBlue`             | `blueText`           |
| `tertiary` / `tertiaryContainer` | `ember` / `emberSoft` | `ember` / `emberSoft` |
| `error` / `errorContainer`   | `ember` / `emberSoft`| `ember` / `emberSoft`|
| `onError`                    | `surface`            | `surface`            |
| `surfaceTint`                | transparent          | transparent          |

`primaryContainer` and `secondaryContainer` differ by mode because v1 widgets
branch on brightness (`isDark ? primaryContainer : secondaryContainer`) for
selected fills. New code should use `primary` for fills and
`context.semanticColors` for roles Material cannot express (`ember`, `iris`,
`line`, `surface2`, `hero`, `onHero`).

Difficulty badges keep their approved green/orange tiers as a semantic
exception; Advanced uses `ember`/`emberSoft`.

### Typography

| Token (code)                 | Role                 | Family     | Size/Line | Weight | Tracking |
| ---------------------------- | -------------------- | ---------- | --------- | ------ | -------- |
| `headlineXl`                 | Display              | Inter Tight | 40/44    | w600   | -1.2     |
| `headlineLg`                 | Large screen title   | Inter Tight | 32/38    | w600   | -0.64    |
| `headlineLgMobile`           | Title 1              | Inter Tight | 28/34    | w600   | -0.56    |
| `headlineMd`                 | Sheet/dialog title   | Inter Tight | 22/28    | w600   | -0.22    |
| `titleLg`                    | Title 2              | Inter Tight | 20/26    | w600   | -0.2     |
| `titleMd`                    | Headline             | Inter      | 17/24     | w600   | 0        |
| `bodyLg`                     | Body large           | Inter      | 16/24     | w400   | 0        |
| `bodyMd`                     | Body                 | Inter      | 15/22     | w400   | 0        |
| `bodySm`                     | Body small           | Inter      | 14/20     | w400   | 0        |
| `labelMd`                    | Button label         | Inter      | 15/20     | w600   | 0        |
| `labelSm`                    | Label                | Inter      | 13/18     | w500   | 0        |
| `overline`                   | Group header (caps)  | Inter      | 13/18     | w600   | 0.78     |

- Numbers that update (weights, reps, timers, stats) use Inter Tight with
  `FontFeature.tabularFigures()`.
- Fonts are bundled (`assets/fonts/Inter`, `assets/fonts/InterTight`, SIL OFL
  1.1) so the app stays offline-first. Manrope is retired.
- `AppTextStylesDark` aliases `AppTextStyles`; both modes share one scale.

`TextTheme` mapping: `displayLarge`=Display, `displayMedium`/`headlineLarge`
=Large screen title, `displaySmall`/`headlineSmall`=Title 1,
`headlineMedium`=Sheet title, `titleLarge`=Title 2, `titleMedium`=Headline,
`titleSmall`=14 w600, `bodyLarge`/`bodyMedium`/`bodySmall`=Body large/Body/
Body small (`bodySmall` in `ink2`), `labelLarge`=Button label,
`labelMedium`/`labelSmall`=Label (`labelSmall` in `ink2`).

### Spacing

4 pt base grid: `4, 8, 12, 16, 20, 24, 32, 48, 64`.

- Screen margin: `AppSpacing.marginMobile` = 20.
- Card padding: 16. Sheet padding: 20 horizontal, 10 top (handle), 34 bottom.
- Dialog padding: 24, inset 24 from the screen edge.
- Stack gaps: 6 (label→field), 12–16 (within cards), 16 (between cards).

### Radius

| Token             | Value | Use                                      |
| ----------------- | ----- | ---------------------------------------- |
| `AppRadius.tag`   | 8     | Tags, status labels                      |
| `AppRadius.input` | 12    | Inputs, segmented controls, icon tiles   |
| `AppRadius.card`  | 20    | Cards and grouped lists                  |
| `AppRadius.sheet` | 28    | Bottom sheets (top corners), dialogs, hero cards |
| `AppRadius.full`  | 9999  | Pills: buttons, chips, avatars           |

Legacy aliases: `sm`=4, `xxs`=2, `md`=12, `lg`=20, `xl`=28, `xxl`=32,
`defaultRadius`=8.

### Sizing

- Primary action height: 52 (56 for full-width onboarding CTAs).
- Secondary action / text button minimum: 44 × 44.
- Chip height: 36. Tag height: 28.
- Icon buttons: 44 circle on `surface2`. Sheet close button: 36 circle.
- Bottom-sheet drag handle: 40 × 5 in `line`.
- Bottom navigation: icon pill 56 × 32, label 12 w600.

---

## Elevation & Depth

- Cards, rows, inputs, buttons, chips, and navigation are **flat**: separate
  them with a 1 px `line` border, never a shadow. Dark mode stays flat and
  quiet.
- Depth comes from the ground/surface step (`background` → `surface`) and from
  the single navy hero card.
- Only modal layers cast a shadow, over a `scrim` barrier: dialogs
  `0 24 64 rgba(0,0,0,.35)`, sheets `0 -16 48 rgba(0,0,0,.30)`. In Flutter,
  the barrier alone is usually enough; keep `elevation: 0` and add a
  `BoxShadow` only on custom modal shells.
- `surfaceTint` is transparent: Material 3 elevation tinting is disabled.

---

## Components

### Buttons

- **Primary**: `primary` fill, `onPrimary` label (`labelMd`), pill, height 52.
  `FilledButton` and `ElevatedButton` default to this;
  `AppButtonStyles.primary` for explicit use.
- **Secondary**: `surface2` fill, `ink` label, pill
  (`AppButtonStyles.secondary`). "View details", "Cancel", "Reset".
- **Outline on hero**: transparent with a `currentColor` 1 px border on the
  navy hero card ("Details").
- **Text**: `blueText`, ≥ 44 × 44 (`TextButton`). Use `ink2` for "Skip for
  now"-style dismissals.
- **Destructive**: `ember` fill, `surface` label
  (`AppButtonStyles.destructive`).
- **Icon**: 44 circle; `surface2` fill for navigation (Back), `surface` + line
  for add/edit. Always give icon-only buttons a tooltip/semantic label.

### Cards & Containers

- `surface` fill, 1 px `line`, radius 20, padding 16 (`CardTheme`).
- **Hero card**: `ink` fill with `background` text, radius 28, padding 20;
  uppercase overline at 80% opacity; primary pill + outline pill actions.
- **Alert card**: `emberSoft` fill, radius 20, 36 px icon tile on `surface`
  in `ember`; title `ember` 15 w600, body `ink`.
- **Stat tile**: label 13 `ink2`, value Display-style 36/40 Inter Tight w600
  tabular; delta 13 w600 in `blueText` (up) or `ember` (records).
- **Grouped list**: card with overline header (`ink2`) and rows separated by
  a 1 px top `line`, padding 14 × 16.

### Inputs & Forms

- Height 52, `surface` fill, 1 px `line` border, radius 12, horizontal
  padding 14, text 16.
- Focus: 2 px `blueText` border. Error: `ember` border and message.
- Label above the field: 14 w600, 6 px gap.
- Segmented control: `surface2` track (radius 12, padding 4); selected
  segment `surface` (radius 10) with `ink`, others `ink2`.
- Selectable option card: `surface` + 1 px `line`; selected = 2 px
  `blueText` border.

### Chips & Tags

- Filter chips: height 36, pill, 14 w500. Unselected: `surface` + 1 px
  `line`. Selected: `primary` fill, `onPrimary`, w600. No checkmark.
- Category chip (inverted): `ink` fill, `background` text.
- Tags: height 28, radius 8, 13 w600 — `emberSoft`/`ember` ("New PR"),
  `irisSoft`/`iris` ("Deload week", "Soon").

### Navigation

- Bottom bar: `surface` with a 1 px top `line`, five destinations (Home,
  Library, Plan, AI, Stats). Selected: 56 × 32 `primary` pill behind the icon
  (`onPrimary`), label `ink`; others `ink2`.
- Top of screen: 44 px Back circle on `surface2` + Inter Tight 22/28 title.
- Onboarding progress: segmented 4 px bars, `blueText` done / `surface2` to go,
  plus "n / 9".

### Dialogs

- `surface`, 1 px `line`, radius 28, padding 24, inset 24, on `scrim`.
- Optional 48 px icon tile (radius 16): `emberSoft`/`ember` for destructive.
- Title `headlineMd`; body `bodyMd` in `ink2`.
- Actions stacked full width: primary/destructive (52) above secondary
  "Cancel" (48, `surface2`).

### Bottom sheets

- `surface`, top radius 28, 1 px top `line`, on `scrim`.
- 40 × 5 handle in `line`, then title (`headlineMd`) with a 36 px close
  circle on `surface2`.
- Footer actions in a row: secondary (`surface2`) + flexible primary.

### Data visualisation

- Series 1 `blueText`/`blue`; series 2 `iris`; records and streaks `ember`.
- Series must also differ in lightness so charts read for colour-blind users.

### Media & Visual Artifacts

- Progress photos, exercise videos, and bodymaps sit on `surface2` tiles,
  radius 20, clipped (`ClipRRect`), with stable `AspectRatio`s.
- Keep captions short and functional.

---

## Do’s and Don’ts

### Do

- Use the palette and role mapping above as the only colour source.
- Fill exactly one next action per area with `primary`.
- Reserve `ember` for streaks, PRs, plateau alerts, and destructive actions.
- Separate cards with a 1 px `line`; keep dark mode flat.
- Use Inter Tight with tabular figures for every changing number.
- Keep touch targets ≥ 44 × 44 and support 2× text scale at 320 px wide.
- Meet 4.5:1 for all text in both modes (3:1 for large text ≥ 24 and UI marks).
- Use Flutter logical pixels directly; never paste CSS units into Dart.

### Don’t

- Don’t introduce one-off hex values, extra accent hues, or gradients (the
  logo mark is the only gradient).
- Don’t add shadows to cards, buttons, chips, or navigation.
- Don’t use pure black in Night mode.
- Don’t use colour alone to convey state; pair it with text, an icon, or a
  lightness difference.
- Don’t use arbitrary radii outside the scale.
- Don’t use emoji as icons; use the bundled SVG icon sets.
- Don’t document hover as a primary mobile state. Default, focus,
  pressed, selected, disabled, and error states are enough.

## Iteration Guide

1. Work on one canvas page (or one component) at a time; match both Daylight
   and Night artboards.
2. Map design CSS variables to code: `--bg`→`colorScheme.surface`,
   `--sf`→`surfaceContainerLowest`, `--sf2`→`semanticColors.surface2`,
   `--ln`→`semanticColors.line`, `--ink`→`onSurface`, `--ink2`→
   `onSurfaceVariant`, `--acc`→`primary`, `--on-acc`→`onPrimary`, `--acct`→
   `secondary`, `--emb`/`--embs`→`semanticColors.ember`/`emberSoft`,
   `--sky`/`--skys`→`semanticColors.iris`/`irisSoft`, `.num`→Inter Tight
   tabular.
3. Prefer theme defaults and shared components (`AppDialog`,
   `AppBottomSheet`, `AppButtonStyles`, `AppBadge`) before custom styling.
4. Variants live as named variants, not one-off exceptions.
5. When emphasis is needed, change surface level before adding a border; never
   add a shadow to routine chrome.
6. Verify each screen at 320 px width with 2× text scale in both modes.
7. Update this document and `AppTheme` together; record the change in
   `docs/changelog.md` and `docs/implementation.md`.
