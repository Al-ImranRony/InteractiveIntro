<p align="center">
  <img src="docs/media/icon.png" width="128" alt="InteractiveIntro icon: a letter i gathering out of dust, with a coral dot">
</p>

<h1 align="center">InteractiveIntro</h1>

<p align="center">
  A finished splash, intro and onboarding for any kind of iOS app, in your colors. Built only with SwiftUI.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-0B7A75" alt="iOS 17 or later">
  <img src="https://img.shields.io/badge/Swift-6-F08A63" alt="Swift 6">
  <img src="https://img.shields.io/badge/SwiftPM-compatible-0B7A75" alt="Works with Swift Package Manager">
  <img src="https://img.shields.io/badge/dependencies-none-0B7A75" alt="No dependencies">
</p>

<p align="center">
  <img src="docs/media/home.gif" width="31%" alt="The demo's Home: a swipe reshapes the particles from a play button into an invoice, then waves, and the screen takes each flow's colors">
  &nbsp;
  <img src="docs/media/tide.gif" width="31%" alt="The Tide flow: particles gather into a logo, reshape on every swipe, follow the chosen answer, then scatter">
  &nbsp;
  <img src="docs/media/carousel.gif" width="31%" alt="The Carousel flow: loose photos are pulled into a collage, and a swipe cuts it into three posts">
</p>

One particle stage runs through the whole sequence. Dust gathers into your logo, the logo flows into
the first page, every swipe reshapes it under the finger, and at the end it scatters to reveal your
app. Pick a preset or describe the flow yourself. There is no video, Lottie file or custom animation
to make.

- **Ready flows for all 27 App Store categories:** each with its own colors, type, motion and wording.
- **Your colors:** give one or two, and any flow is repainted around them with readable text.
- **Playable scenes:** let people try what your app does best before it has opened. Photo apps get one
  ready made.
- **Six kinds of step:** pages, choices, text questions, numbers, permissions and your own views.
- **It reacts to answers:** pick "Feel calmer" and the particles become a leaf. Type a name and they
  become its first letter.
- **Ready for production:** shows once, waits for launch work, reports analytics events and hands the
  answers back to your app.
- **Smooth:** no late frames in the Carousel flow on an iPhone 16, measured in a Release build.
- **Accessible:** Reduce Motion, Dynamic Type, VoiceOver and right-to-left are built in.

[Install](#install) · [Quick start](#quick-start) · [Presets](#presets) · [Your colors](#your-colors) ·
[Your own flow](#your-own-flow) · [Steps](#steps) · [Scenes](#scenes) · [Theme](#theme) ·
[Launch work](#launch-work) · [Answers and analytics](#answers-and-analytics) ·
[Accessibility](#accessibility-and-languages) · [Demo](#demo)

## A flow for every kind of app

<p>
  <img src="docs/media/presets/short-video.jpg" width="24%" alt="Short video: a tilted wall of moving clips behind bold white text">
  <img src="docs/media/presets/invoicing.jpg" width="24%" alt="Invoicing: a document drawn in square grains on ledger paper">
  <img src="docs/media/presets/arcade.jpg" width="24%" alt="Arcade: a game controller made of pixels in front of a purple sunburst">
  <img src="docs/media/presets/magazine.jpg" width="24%" alt="Magazine: an oversized halftone ampersand on blush paper">
</p>
<p>
  <img src="docs/media/presets/budgeting.jpg" width="24%" alt="Budgeting: a pie chart made of coin rings on deep green">
  <img src="docs/media/presets/music.jpg" width="24%" alt="Music: headphones made of equalizer bars">
  <img src="docs/media/presets/weather.jpg" width="24%" alt="Weather: a rain cloud drawn with streaks on night blue">
  <img src="docs/media/presets/storytime.jpg" width="24%" alt="Storytime: a teddy bear made of big grains among floating bubbles">
</p>

The same flows in one app's colors, here orange on black, with nothing else changed:

<p>
  <img src="docs/media/presets/short-video-orange-black.jpg" width="24%" alt="Short video in orange on black">
  <img src="docs/media/presets/invoicing-orange-black.jpg" width="24%" alt="Invoicing in orange on black">
  <img src="docs/media/presets/budgeting-orange-black.jpg" width="24%" alt="Budgeting in orange on black">
  <img src="docs/media/presets/magazine-orange-black.jpg" width="24%" alt="Magazine in orange on black">
</p>

There are 29 presets, [all shown here](docs/media/presets/all.jpg). Every picture on this page is a SwiftUI view.

## Requirements

iOS 17 or later, and a Swift 6 toolchain (Xcode 16 or later). No dependencies.

## Install

In Xcode, choose **File › Add Package Dependencies** and enter:

```
https://github.com/Al-ImranRony/InteractiveIntro
```

Presets, brand colors and scenes are newer than release 2.0.0. Until 2.2 is out, set the dependency rule
to **Branch** `main` to use them.

## Quick start

```swift
import InteractiveIntro
import SwiftUI

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView().introFlow(.preset(.invoicing, name: "My App", logo: .image("Logo")))
        }
    }
}
```

The steps show once. Later launches play only the splash. Raise `version` to show the steps again,
for example for a "What's new".

## Presets

| Category | Presets, closest fit first |
|---|---|
| Books | `.reading`, `.storytime` |
| Business | `.invoicing`, `.tasks` |
| Developer Tools | `.developerTools` |
| Education | `.learning`, `.reference`, `.storytime` |
| Entertainment | `.streaming`, `.music`, `.shortVideo` |
| Finance | `.budgeting`, `.invoicing` |
| Food & Drink | `.recipes` |
| Games | `.arcade` |
| Graphics & Design | `.drawing`, `.photoEditing` |
| Health & Fitness | `.sleep`, `.running`, `.healthRecords` |
| Kids | `.storytime` |
| Lifestyle | `.home`, `.sleep`, `.magazine`, `.community` |
| Magazines & Newspapers | `.magazine`, `.news` |
| Medical | `.healthRecords` |
| Music | `.music` |
| Navigation | `.navigation` |
| News | `.news`, `.liveScores` |
| Photo & Video | `.shortVideo`, `.photoEditing` |
| Productivity | `.tasks`, `.toolkit` |
| Reference | `.reference`, `.reading` |
| Safari Extensions | `.safariExtension` |
| Shopping | `.shopping` |
| Social Networking | `.community`, `.shortVideo` |
| Sports | `.liveScores`, `.running` |
| Travel | `.trips`, `.navigation` |
| Utilities | `.toolkit`, `.safariExtension` |
| Weather | `.weather` |

`IntroPreset.all` lists them, and `IntroPreset.presets(in: .finance)` finds those for a category. Run the
[demo](#demo) to play them all.

A preset is an ordinary configuration, so everything in it can be changed:

```swift
let flow = IntroConfiguration.preset(
    .shortVideo,
    name: "My App",
    logo: .image("Logo"),
    colors: IntroColors(accent: .orange, background: .black),
    footage: [firstClip, secondClip],                   // your videos, behind the pages
    permission: { await AVCaptureDevice.requestAccess(for: .video) }
)
.editing("watch") { $0.title = "Your own headline" }
.removing("handle")
.inserting(.custom("sign-in") { SignInView(context: $0) }, after: "topics")
```

- **Read the wording before you ship.** It describes a typical app of its kind, and yours has to do what
  it says. This matters most for money and health.
- **Permission steps are opt-in.** Each preset knows which one suits it (`preset.permission`), and shows
  that step only if you pass the request. You also add the usage description to your Info.plist.
- **`storytime` asks for no names and no permissions.** Apps in the Kids category have further
  [rules](https://developer.apple.com/app-store/review/guidelines/#kids-category) to follow.

## Your colors

```swift
let ours = IntroColors(accent: .orange, background: .black)

HomeView().introFlow(.preset(.budgeting, name: "My App", colors: ours))
HomeView().introFlow(myOwnFlow.recolored(with: ours))      // works on any configuration
```

Your colors are never altered. Text, option rows, buttons, particles and backdrops are chosen around them:

- Text always reaches a contrast of 4.5:1, on the background, on rows, on buttons and on backdrops.
- If the accent is too close to the background to carry a button, such as yellow on white, the button takes
  the text color and your accent becomes its lettering.
- Leave out `background` and a dark flow stays dark, a light one stays light, and one that fills the screen
  with color fills it with yours.
- Steps with colors of their own keep their change of mood. Add `secondary` to choose it.
- The status bar follows. Videos and full-color artwork keep their own colors.

If your colors change with dark mode, pass the current `colorScheme` to `IntroColors`.

## Your own flow

```swift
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

## Artwork

Anything can become particles:

```swift
.symbol("moon.stars.fill")          // SF Symbol
.image("Logo")                      // asset; app icons and dark logos on white work too
.text("A")                          // letter, in the theme's glyph font
.view(id: "badge") { MyBadge() }    // any SwiftUI view
```

## Steps

| Step | What it does |
|---|---|
| `.page` | Artwork, headline, message. |
| `.choice` | Single or multiple selection, as a list or grid. The stage takes the shape of the selected option. |
| `.text` | One line of text with your own validation. The stage turns into the first letter typed. |
| `.number` | A slider. The stage is the number, and changes shape as it moves. |
| `.permission` | Explains a permission, then runs your request. |
| `.custom` | Your own view, such as sign-in or a paywall. |

Any step can be adjusted:

```swift
.page("heart", artwork: .symbol("heart.fill"), title: "Train by feel")
    .palette(pink, colorScheme: .light)   // recolor the whole flow for this step
    .backdrop(.video(url))                // or .plain, .aurora([...]), .waves(blue)…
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

### Scenes

A scene is a small, playable version of your product, drawn behind the steps that show it. Neighboring
steps share one live scene, so the swipe between them scrubs a change instead of turning a page.

`IntroCollage` is a ready one, for photo apps. People pull loose photos into a collage, swipe to cut it
into a carousel, then see it made from their own pictures:

```swift
let samples = IntroCollage { await IntroCollage.thumbnails(of: sampleURLs) }
let own = IntroCollage { await recentPhotos() }

steps: [
    samples.arrange("grid", title: "Layouts that fit"),
    samples.carousel("carousel", title: "Carousels that swipe"),
    .permission("photos", artwork: .symbol("photo.stack"), title: "Now with your photos", message: "See one made from them.") {
        guard await askForPhotos() else { return false }
        await own.load()
        return true
    },
    own.yours("preview", title: "Here's yours") { answers in .carousel }
        .shown { $0.isGranted("photos") == true && !own.isEmpty }
]
```

`.shown { answers in }` works on every step. Until it returns true the step does not exist: it is not
counted in the progress, and the flow ends or moves on without it.

To build your own, make an `IntroScene` and give it to `.scene(...)` steps. It gets a `progress` that is 0
on its first step, 1 on its second, and everything between during a swipe. The main button can act on the
scene first (`proceed`), so people who miss a gesture still see what it does.
`Demo/App/CarouselFlow.swift` is a complete flow.

A collage holds what people have done so far, so create it together with the flow, not as a global.

## Theme

Give a palette the colors you have. The rest are chosen to be readable on them.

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
| `particles.shape` | `.dot`, `.square`, `.streak`, `.ring`, `.diamond`, `.plus`, `.spark`, `.bar` |
| `particles.arrangement` | `.scattered`, `.halftone`, `.mosaic` |
| `particles.motion` | `.arc`, `.swirl`, `.burst`, `.rise`, `.fall`, `.grid` |
| `particles.touch` | `.push`, `.pull`, `.swirl`, `.ripple` |
| `backdrop` | `.plain`, `.aurora([Color])`, `.grid(Color)`, `.contours(Color)`, `.waves(Color)`, `.rays(Color)`, `.bubbles([Color])`, `.wall([Color], dimming:)`, `.video(URL, dimming:)` |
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
    profile.days = result.number("days")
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
**Signing & Capabilities** first.

Home is one live stage. Swipe and the particles reshape into the next flow, while the screen takes its
colors. Hold a finger on them and they move aside. Narrow it down by category, try your own colors with
the palette button, and tap **Play**. When a preset ends, you can copy the Swift code for what you just saw.

**Carousel**, under Graphics & Design, is a whole onboarding for a photo app, with a collage people make themselves. Its code is
[`Demo/App/CarouselFlow.swift`](Demo/App/CarouselFlow.swift).

[`Demo/App/SystemPrompt.swift`](Demo/App/SystemPrompt.swift) shows the request behind each kind of
permission step. Hold the short video tile in the grid to play it over real footage. Those videos come from the first
version of this project and are for the demo only. They are not part of the package.

The project file is generated by [XcodeGen](https://github.com/yonaskolb/XcodeGen) from
`Demo/project.yml`.

## Tests

```bash
swift test
```

runs the logic, color, sampling and layout tests on a Mac, with no simulator. They check the contrast of
every step of every preset, in its own colors and in hundreds of others. The demo project's UI tests play
every preset from start to finish.

## License

[MIT](LICENSE). The demo's videos and its sample photos
([credits](Demo/App/Resources/Carousel/ATTRIBUTION.md)) are not covered by it.
