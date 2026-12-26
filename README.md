<p align="center">
  <img src="docs/media/icon.png" width="128" alt="InteractiveIntro icon: a letter i gathering out of dust, with a coral dot">
</p>

<h1 align="center">InteractiveIntro</h1>

<p align="center">
  A splash, intro and onboarding for any iOS app, built only with SwiftUI.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-0B7A75" alt="iOS 17 or later">
  <img src="https://img.shields.io/badge/Swift-6-F08A63" alt="Swift 6">
  <img src="https://img.shields.io/badge/SwiftPM-compatible-0B7A75" alt="Works with Swift Package Manager">
  <img src="https://img.shields.io/badge/dependencies-none-0B7A75" alt="No dependencies">
</p>

<p align="center">
  <img src="docs/media/tide.gif" width="270" alt="The Tide flow: particles gather into a logo, reshape on every swipe, follow the chosen answer, then scatter">
</p>

One particle stage runs through the whole sequence. Dust gathers into your logo, the logo flows into
the first page, every swipe reshapes it under the finger, and at the end it scatters to reveal your
app. You describe the flow in one value. There is no video, Lottie file or custom animation to make.

- **Five kinds of step:** pages, choices, text questions, permissions and your own views.
- **It reacts to answers:** pick "Feel calmer" and the particles become a leaf. Type a name and they
  become its first letter.
- **Ready for production:** shows once, waits for launch work, reports analytics events and hands the
  answers back to your app.
- **Accessible:** Reduce Motion, Dynamic Type, VoiceOver and right-to-left are built in.

[Install](#install) · [Quick start](#quick-start) · [Steps](#steps) · [Theme](#theme) ·
[Launch work](#launch-work) · [Answers and analytics](#answers-and-analytics) ·
[Accessibility](#accessibility-and-languages) · [Demo](#demo)

## One module, four apps

<p>
  <img src="docs/media/tide.png" width="24%" alt="Tide: a wind symbol made of fine grains on a deep teal background">
  <img src="docs/media/marginalia.png" width="24%" alt="Marginalia: quotation marks as halftone dots on yellow, with serif type">
  <img src="docs/media/pace.png" width="24%" alt="Pace: a runner drawn with white streaks on cobalt blue">
  <img src="docs/media/reel.png" width="24%" alt="Reel: a looping video behind bold white text">
</p>

These four apps are the same views with different configurations.

## Requirements

iOS 17 or later, and a Swift 6 toolchain (Xcode 16 or later). No dependencies.

## Install

In Xcode, choose **File › Add Package Dependencies** and enter:

```
https://github.com/Al-ImranRony/InteractiveIntro
```

## Quick start

```swift
import InteractiveIntro
import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView().introFlow(.myApp)
        }
    }
}

extension IntroConfiguration {
    static let myApp = IntroConfiguration(
        id: "welcome",
        splash: IntroSplash(mark: .image("Logo"), title: "My App"),
        steps: [
            .page("hello", artwork: .symbol("sparkles"),
                  title: "Say what it does", message: "Then why that matters."),
            .choice("goal", title: "What brings you here?", options: [
                IntroOption("save", title: "Save time", symbol: "clock.fill"),
                IntroOption("focus", title: "Stay focused", symbol: "scope")
            ])
        ]
    )
}
```

The steps show once. Later launches play only the splash. Raise `version` to show the steps again,
for example for a "What's new".

## Artwork

Anything can become particles:

```swift
.symbol("moon.stars.fill")          // SF Symbol
.image("Logo")                      // asset; a dark logo on white works too
.text("A")                          // letter, in the theme's glyph font
.view(id: "badge") { MyBadge() }    // any SwiftUI view
```

## Steps

| Step | What it does |
|---|---|
| `.page` | Artwork, headline, message. |
| `.choice` | Single or multiple selection, as a list or grid. The stage takes the shape of the selected option. |
| `.text` | One line of text with your own validation. The stage turns into the first letter typed. |
| `.permission` | Explains a permission, then runs your request. |
| `.custom` | Your own view, such as sign-in or a paywall. |

Any step can be adjusted:

```swift
.page("heart", artwork: .symbol("heart.fill"), title: "Train by feel")
    .palette(pink, colorScheme: .light)   // recolor the whole flow for this step
    .backdrop(.video(url))                // or .plain, .aurora([...])
    .placement(.compact)                  // .hero, .compact, .dispersed
    .buttonLabel("Let's go")
```

A required question cannot be swiped past. **Skip** goes to the next required question, or ends the
flow if there is none.

### Permissions

The package never requests anything itself, so it adds no privacy keys to your app.

```swift
.permission("reminders", artwork: .symbol("bell.fill"),
            title: "A nudge at bedtime", message: "One quiet notification each evening.") {
    (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) ?? false
}
```

There is no "Not now" button on this step, because App Review rejects screens that explain a
permission and then let people put off the system prompt.

### Custom steps

```swift
.custom("days", isRequired: true) { context in
    DaysPicker { days in context.answer = .text("\(days)") }
}
```

`context` also has `advance()`, `isActive`, `theme` and `palette`. `IntroButtonStyle` gives your
buttons the same look. Pass `showsControls: false` to hide the module's button.

## Theme

```swift
IntroTheme(
    palette: IntroPalette(background: .yellow, ink: .black, accent: .black, onAccent: .yellow),
    typography: IntroTypography(title: .system(.largeTitle, design: .serif, weight: .bold)),
    particles: IntroParticles(shape: .dot, arrangement: .halftone),
    backdrop: .plain,
    alignment: .leading,
    progress: .bar,
    controlShape: .rectangle,
    colorScheme: .light
)
```

| Option | Values |
|---|---|
| `particles.shape` | `.dot`, `.square`, `.streak` |
| `particles.arrangement` | `.scattered`, `.halftone` |
| `backdrop` | `.plain`, `.aurora([Color])`, `.video(URL, dimming:)` |
| `progress` | `.dots`, `.bar`, `.counter`, `.none` |
| `controlShape` | `.capsule`, `.rounded(radius)`, `.rectangle` |
| `splash.titleReveal` | `.sweep`, `.typewriter`, `.fade` |

## Launch work

Give the splash something real to wait for:

```swift
IntroSplash(
    mark: .image("Logo"),
    minimumDuration: .seconds(1.5),
    maximumDuration: .seconds(6),      // never holds people longer than this
    prepare: { await session.restore() }
)
```

To avoid a flash before the splash, set the launch screen's background color to your theme's
background (`UILaunchScreen › UIColorName` in Info.plist).

## Answers and analytics

```swift
HomeView().introFlow(.myApp) { event in
    analytics.log(event)               // stepViewed, permissionAnswered, skipped, finished…
} onFinish: { result in
    profile.goals = result.choices("goal")
    profile.name = result.text("name")
}
```

`onFinish` runs when the steps end. It does not run on launches that only show the splash.

On a first run your app's view is created when the flow ends, so it does not start loading or asking
for permissions underneath. On a splash-only launch it is created at once and loads behind the splash.

For a "Replay intro" button, present `IntroFlow` with `persistence: .none`, or call
`IntroPersistence.standard.reset("welcome")` to show it at the next launch.

## Accessibility and languages

- **Reduce Motion** replaces the particles with sharp artwork that cross-fades, and stops videos.
- **Dynamic Type** works at every size: artwork shrinks, grids become lists, and content scrolls.
- **VoiceOver** reads one step at a time and announces progress.
- **Right-to-left** languages mirror the layout and the swipe direction.
- All text is `LocalizedStringResource`, so it uses your app's string catalog. `IntroLabels` changes
  the module's own words.

## Demo

Open `Demo/InteractiveIntroDemo.xcodeproj` and run it. On a device, choose your team under
**Signing & Capabilities** first. The four brands are in
[`Demo/App/Brand.swift`](Demo/App/Brand.swift). The videos in the Reel example come from the first
version of this project and are for the demo only. They are not part of the package.

The project file is generated by [XcodeGen](https://github.com/yonaskolb/XcodeGen) from
`Demo/project.yml`.

## Tests

```bash
swift test
```

runs the logic, sampling and layout tests on a Mac, with no simulator. The demo project's UI tests
play every brand from start to finish.

## License

[MIT](LICENSE). The demo's videos are not covered by it.
