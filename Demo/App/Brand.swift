import InteractiveIntro
import SwiftUI
import UserNotifications

/// Four made-up apps. Each one is only a configuration: none of them has a view of its own, apart from
/// the custom step in Pace.
struct Brand: Identifiable {
    let id: String
    let name: String
    let summary: String
    let artwork: IntroArtwork
    let configuration: IntroConfiguration

    static let all = [tide, marginalia, pace, reel]
}

// MARK: - Tide

extension Brand {
    /// Calm: fine grains, slow color, rounded type, everything centered.
    static let tide = Brand(
        id: "tide", name: "Tide", summary: "Sleep and breathing", artwork: .symbol("moon.stars.fill"),
        configuration: IntroConfiguration(
            id: "tide",
            theme: IntroTheme(
                palette: IntroPalette(
                    background: Color(hex: 0x0A2A33), surface: Color(hex: 0x174049), ink: Color(hex: 0xE6F4EF),
                    secondaryInk: Color(hex: 0xA9C8C6), accent: Color(hex: 0xFFB59A), onAccent: Color(hex: 0x3A1509),
                    particles: [Color(hex: 0xE6F4EF), Color(hex: 0xFFB59A), Color(hex: 0x7FC4C0)]
                ),
                typography: IntroTypography(
                    wordmark: .system(.largeTitle, design: .rounded, weight: .semibold),
                    title: .system(.largeTitle, design: .rounded, weight: .semibold),
                    body: .system(.body, design: .rounded),
                    button: .system(.headline, design: .rounded),
                    caption: .system(.subheadline, design: .rounded),
                    glyph: .system(size: 240, weight: .bold, design: .rounded)
                ),
                particles: IntroParticles(count: 1500),
                backdrop: .aurora([Color(hex: 0x12606A).opacity(0.9), Color(hex: 0x25406F).opacity(0.75)]),
                alignment: .center,
                colorScheme: .dark
            ),
            splash: IntroSplash(mark: .symbol("water.waves"), title: "Tide", tagline: "Sleep comes in waves"),
            steps: [
                .page("breathe", artwork: .symbol("wind"), title: "Breathe with the water",
                      message: "Slow, guided breathing that eases you down before bed."),
                .page("sleep", artwork: .symbol("moon.stars.fill"), title: "Drift off sooner",
                      message: "Soundscapes fade as you do, then stop on their own."),
                .choice("goal", artwork: .symbol("sparkles"), title: "What brings you here?",
                        message: "We'll set up your first night around it.",
                        options: [
                            IntroOption("fall", title: "Fall asleep", symbol: "moon.zzz.fill"),
                            IntroOption("stay", title: "Stay asleep", symbol: "bed.double.fill"),
                            IntroOption("calm", title: "Feel calmer", symbol: "leaf.fill"),
                            IntroOption("wake", title: "Wake rested", symbol: "sun.max.fill")
                        ],
                        layout: .grid),
                .permission("reminder", artwork: .symbol("bell.fill"), title: "A nudge at bedtime",
                            message: "One quiet notification each evening. Nothing else.") {
                    (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
                }
            ],
            persistence: .none
        )
    )
}

// MARK: - Marginalia

extension Brand {
    /// Print: halftone dots, serif type, square corners.
    static let marginalia = Brand(
        id: "marginalia", name: "Marginalia", summary: "Reading notes", artwork: .symbol("quote.opening"),
        configuration: IntroConfiguration(
            id: "marginalia",
            theme: IntroTheme(
                palette: IntroPalette(
                    background: Color(hex: 0xFFD23F), surface: Color(hex: 0xFFE48A), ink: Color(hex: 0x1B1A17),
                    secondaryInk: Color(hex: 0x4A4120), accent: Color(hex: 0x1B1A17), onAccent: Color(hex: 0xFFD23F),
                    particles: [Color(hex: 0x1B1A17)]
                ),
                typography: IntroTypography(
                    wordmark: .system(.largeTitle, design: .serif, weight: .bold),
                    title: .system(.largeTitle, design: .serif, weight: .bold),
                    body: .system(.title3, design: .serif),
                    button: .system(.headline, design: .serif),
                    caption: .system(.subheadline, design: .serif),
                    glyph: .system(size: 240, weight: .black, design: .serif)
                ),
                particles: IntroParticles(arrangement: .halftone, count: 1100),
                progress: .bar,
                controlShape: .rectangle,
                colorScheme: .light
            ),
            splash: IntroSplash(mark: .text("M"), title: "Marginalia", titleReveal: .typewriter, resolvesToArtwork: false),
            steps: [
                .page("quote", artwork: .symbol("quote.opening"), title: "Keep the lines that stay with you",
                      message: "Point your camera at a page. We'll save the words and where they came from."),
                .page("books", artwork: .symbol("books.vertical.fill"), title: "Every note finds its book",
                      message: "Highlights from paper, e-books and audio, on one shelf."),
                .choice("genres", artwork: .symbol("bookmark.fill"), title: "What do you read?", message: "Pick up to three.",
                        options: [
                            IntroOption("fiction", title: "Fiction", symbol: "theatermasks.fill"),
                            IntroOption("history", title: "History", symbol: "building.columns.fill"),
                            IntroOption("science", title: "Science", symbol: "atom"),
                            IntroOption("poetry", title: "Poetry", symbol: "pencil.and.scribble")
                        ],
                        selection: .multiple(limit: 3)),
                .text("name", artwork: .symbol("signature"), title: "Whose notebook is this?", placeholder: "First name")
                    .buttonLabel("Open my notebook")
            ],
            persistence: .none
        )
    )
}

// MARK: - Pace

extension Brand {
    /// Speed: streaks, wide heavy type, and a new color on every step.
    static let pace = Brand(
        id: "pace", name: "Pace", summary: "Run coaching", artwork: .symbol("figure.run", weight: .black),
        configuration: IntroConfiguration(
            id: "pace",
            theme: IntroTheme(
                palette: IntroPalette(
                    background: Color(hex: 0x1B34E8), surface: Color(hex: 0x3A50F0), ink: .white, secondaryInk: Color(hex: 0xDADFFF),
                    accent: .white, onAccent: Color(hex: 0x1527B8), particles: [.white, Color(hex: 0xFF9BC9)]
                ),
                typography: IntroTypography(
                    wordmark: .largeTitle.weight(.black).width(.expanded),
                    title: .title.weight(.black).width(.expanded),
                    body: .body.weight(.medium),
                    button: .headline.weight(.bold),
                    caption: .subheadline.weight(.medium),
                    glyph: .system(size: 240, weight: .black).width(.expanded)
                ),
                particles: IntroParticles(shape: .streak, count: 1300, size: 1.05),
                progress: .counter,
                controlShape: .rounded(14),
                colorScheme: .dark
            ),
            splash: IntroSplash(mark: .symbol("hare.fill"), title: "PACE", tagline: "Run the next one better",
                                resolvesToArtwork: false, minimumDuration: .seconds(2)),
            steps: [
                .page("coach", artwork: .symbol("figure.run", weight: .black), title: "A coach that runs with you",
                      message: "Your plan changes with your last run, your sleep and the weather."),
                .page("heart", artwork: .symbol("heart.fill"), title: "Train by feel, not guesswork",
                      message: "Heart-rate zones without the maths.")
                    .palette(IntroPalette(
                        background: Color(hex: 0xF7B2D4), surface: Color(hex: 0xFFD3E8), ink: Color(hex: 0x3B0A26),
                        secondaryInk: Color(hex: 0x642245), accent: Color(hex: 0x3B0A26), onAccent: .white,
                        particles: [Color(hex: 0xC2145F), Color(hex: 0x3B0A26)]
                    ), colorScheme: .light),
                .choice("race", artwork: .symbol("flag.checkered"), title: "What are you training for?",
                        options: [
                            IntroOption("5k", title: "5K", detail: "Fast and short", symbol: "hare.fill"),
                            IntroOption("half", title: "Half marathon", detail: "Twelve weeks", symbol: "medal.fill"),
                            IntroOption("fun", title: "Just running", detail: "No finish line", symbol: "sun.max.fill")
                        ]),
                .custom("days", artwork: .symbol("calendar"), placement: .compact, isRequired: true) { DaysStep(context: $0) }
                    .buttonLabel("Build my plan")
            ],
            persistence: .none
        )
    )
}

/// A custom step. It draws its own controls and reports back through `context.answer`.
private struct DaysStep: View {
    let context: IntroStepContext
    @State private var days = 3.0

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("How many days a week?").font(context.theme.typography.title).accessibilityAddTraits(.isHeader)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(days, format: .number).font(.system(size: 96, weight: .black).width(.expanded)).contentTransition(.numericText(value: days))
                Text("days").font(context.theme.typography.title)
            }
            .accessibilityHidden(true)
            Slider(value: $days, in: 1...7, step: 1) { Text("Days a week") }.tint(context.palette.accent)
            Spacer(minLength: 0)
        }
        .foregroundStyle(context.palette.ink)
        .padding(.horizontal, 28)
        .frame(maxWidth: 560)
        .animation(.snappy, value: days)
        .onChange(of: days, initial: true) { context.answer = .text("\(Int(days))") }
    }
}

// MARK: - Reel

extension Brand {
    /// Footage: the videos from the first version of this project, one behind each page.
    static let reel = Brand(
        id: "reel", name: "Reel", summary: "Video backdrops", artwork: .symbol("play.fill"),
        configuration: IntroConfiguration(
            id: "reel",
            theme: IntroTheme(
                palette: IntroPalette(
                    background: Color(hex: 0x0B0710), surface: Color(hex: 0x241B2E), ink: .white, secondaryInk: Color(hex: 0xCFC6DA),
                    accent: Color(hex: 0xF3C64B), onAccent: Color(hex: 0x241400), particles: [.white, Color(hex: 0xF3C64B)]
                ),
                typography: IntroTypography(wordmark: .largeTitle.weight(.heavy), title: .largeTitle.weight(.heavy)),
                particles: IntroParticles(shape: .square, count: 1000),
                controlShape: .rounded(18),
                colorScheme: .dark
            ),
            splash: IntroSplash(mark: .symbol("play.fill"), title: "Reel", tagline: "Make something move"),
            steps: [
                video("iv1", id: "templates", title: "Start from 7,000 templates", message: "Drop in your clips and the timing is already done."),
                video("iv2", id: "looks", title: "3,000 looks, one tap", message: "Grade a whole edit at once, then fine-tune any shot."),
                video("iv3", id: "share", title: "Join a million makers", message: "Share a cut, remix someone else's, keep your credit.")
            ],
            persistence: .none
        )
    )

    private static func video(_ file: String, id: String, title: LocalizedStringResource, message: LocalizedStringResource) -> IntroStep {
        let step = IntroStep.page(id, artwork: nil, title: title, message: message)
        guard let url = Bundle.main.url(forResource: file, withExtension: "mp4") else { return step }
        return step.backdrop(.video(url, dimming: 0))
    }
}
