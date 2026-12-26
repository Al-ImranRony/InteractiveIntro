# Handoff: app categories and color matching

Status: nothing designed or built yet. The next session plans this with the owner before writing code.

## What the owner asked for (their words, lightly trimmed)

> Target is to extend support for different category apps in the App Store, and color theme matching with any existing app's theme if the user wants. For example, ensure that we have a configuration perfectly matching Reel category apps; do we have one like finance or invoicing? Again, an existing app's color theme is mostly an orange-black combo, for example. So when someone tries a configuration they might want to look at it in a similar color combo, or nearly aligned color contrast. I want to ensure those in this package, to support as wide a range of categories as possible. We will plan it there properly.

Two goals:

1. **Categories**: a ready, fitting starting configuration for as many App Store categories as possible.
2. **Color matching**: anyone can see any configuration in their own app's colors, or close to them with sound contrast.

## Where the project stands

- Repo https://github.com/Al-ImranRony/InteractiveIntro, `main` at `3c61023`, release 2.0.0, MIT. Swift 6, iOS 17+, SwiftUI only, no dependencies. macOS 14 is supported only so tests run without a simulator.
- Read first: `README.md`, `docs/plans/2026-12-26-version-2.0.md`, `Sources/InteractiveIntro/API/*.swift`, `Demo/App/Brand.swift`.
- Last known results, from the 2.0 work: 30 of 30 unit tests, 10 of 10 UI tests (iPhone 17 simulator, iOS 26.5). Not rerun for this handoff.

## Do we have finance or invoicing? No

The package itself ships **no** category configurations. Four example brands live in the demo app only (`Demo/App/Brand.swift`), so package users cannot import them:

| Brand | Kind of app | Look |
|---|---|---|
| Tide | Sleep, breathing | Dark teal, peach accent, aurora, scattered dots, rounded type |
| Marginalia | Books | Yellow and black, halftone, serif, rectangular controls |
| Pace | Run coaching | Blue and white, streaks, wide type, custom slider step |
| Reel | Short video | Near-black and gold, video backdrops, square particles |

Reel is the nearest thing to a "Reel category" match, but it has gaps: it has only three video pages, with no question, permission or creator setup; its three videos carry a visible `clideo.com` watermark and are excluded from the MIT licence, so they cannot ship in the package; and its copy uses invented figures ("7,000 templates", "a million makers").

## What theming does today

- `IntroPalette` has `background`, `surface`, `ink`, `secondaryInk`, `accent`, `onAccent`, `particles` (up to three; empty means ink and accent). `IntroTheme` adds typography, particle shape and arrangement, backdrop, alignment, progress style, control shape, `colorScheme`, haptics.
- A step can replace the whole palette with `.palette(_, colorScheme:)`, and its backdrop with `.backdrop`.
- There is no derivation, contrast check, light/dark pair, or way to recolor an existing configuration as a unit.

### Known problem: partial palettes break on dark backgrounds

Every palette default is a fixed light-theme color. Anyone who sets just three colors for an orange-black app gets unreadable screens:

`IntroPalette(background: .black, ink: .white, accent: .orange)`

| Pair | Falls back to | Contrast |
|---|---|---|
| Option text on option row (`ink` on `surface`) | white on white | 1.0, invisible |
| Body text on background (`secondaryInk` on `background`) | dark gray on black | 3.1 |
| Button text (`onAccent` on `accent`) | white on orange | 2.2 |

Black on the same orange is 9.6. (Computed with the WCAG formula, orange as `1.0, 0.584, 0`; read from the code, not screenshotted.) `colorScheme` must also be set by hand. This is the strongest argument for deriving the missing colors.

### Things that recoloring must cover

- Per-step palettes (Pace's pink heart step), or a recolored flow snaps back to the old colors.
- `.aurora([Color])` holds its own colors.
- Artwork from `.image` and `.view` can carry its own colors; video footage cannot be recolored.
- The app's launch screen color is set by the app, outside the package.
- Unknown, to check: whether adaptive (light/dark) colors resolve properly inside the `Canvas`, and update when the appearance changes.

## Ideas to weigh, not decisions

- Derive a full palette from one to three brand colors, choosing readable text and surfaces. `Color.resolve(in:)` (iOS 17) gives the components without UIKit.
- `configuration.recolored(...)`, or a theme passed into each preset.
- Reading brand colors from a logo or app icon: the sampler already renders artwork to pixels.
- Presets as functions that take name, logo, colors and copy, in the main target or a separate `InteractiveIntroPresets` product so other apps don't carry them.
- A small set of *archetypes* (for example trust, energy, calm, editorial, media, play, utility) mapped to all categories, instead of one hand-made design per category.
- A demo gallery with category filter and live color picker, plus "copy the Swift code".

## Questions for the owner while planning

1. Must presets be importable from the package, or are copyable demo examples enough?
2. How is color matching used: by a developer in code, in the demo gallery, or both? Is reading colors from a logo wanted?
3. When a brand color fails contrast, adjust it, or keep it and only change the text on it?
4. Which categories go first? Finance, invoicing and Reel were named. The current App Store category list needs checking at its source.
5. What would make Reel "perfect": which steps, and whose footage?

## Constraints to keep

- SwiftUI only: no Metal, UIKit wrappers or third-party dependencies. The iOS 17 minimum and no-Metal calls were made on the owner's behalf and never confirmed, so raise them if they get in the way.
- 2.0.0 is public: existing calls must keep compiling, or it becomes 3.0.
- The package requests no permissions and adds no privacy keys itself. Permission steps have no "Not now" button, because of App Review.
- Keep Reduce Motion, Dynamic Type, VoiceOver, right-to-left, landscape and iPad working.
- No real brands' names, logos or copied designs, and no invented statistics in sample copy.
- Presets touching money or health should not promise outcomes.

## How to verify when building

- `swift test` for logic; add contrast tests over every preset and a wide range of input colors, including orange-black.
- The demo's UI tests, plus screenshots of each preset in its own colors and in orange-black. Look at them.
- Not verified in 2.0: frame rate on a device, iOS 17 itself, Xcode 16, VoiceOver by hand.

## Parked

- The owner wants to resume the interview teaching (integration, architecture, practice questions) later. Not part of this work.
- After release, the README and the showcase on their personal site (`~/Projects/personal-site`, live at https://imranrony.pages.dev/#code/intro) may need updating. Ask before publishing.
