import InteractiveIntro
import SwiftUI

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            // For tests and recordings: `-flow carousel` or `-preset sleep` opens one flow, and `-colors orange-black` recolors it.
            let arguments = UserDefaults.standard
            let look = Look.all.first { $0.id == arguments.string(forKey: "colors") } ?? .original
            if arguments.string(forKey: "flow") == "carousel" {
                CarouselPlayer()
            } else if let id = arguments.string(forKey: "preset"), let preset = IntroPreset.all.first(where: { $0.id == id }) {
                PresetPlayer(preset: preset, colors: look.colors, usesFootage: arguments.bool(forKey: "footage"))
            } else {
                HomeView(look: look).introFlow(.demo)
            }
        }
    }
}

extension IntroConfiguration {
    /// The demo's own launch: a splash with no steps.
    static let demo = IntroConfiguration(
        id: "demo",
        theme: .studio,
        splash: IntroSplash(
            mark: .image("Logo"),
            title: "Interactive Intro",
            tagline: "by Rony",
            titleReveal: .typewriter,
            minimumDuration: .seconds(3)
        )
    )
}

extension IntroTheme {
    static let studio = IntroTheme(
        palette: IntroPalette(
            background: Color(hex: 0xEAEEF1), surface: .white, ink: Color(hex: 0x17242B), secondaryInk: Color(hex: 0x4D5B63),
            accent: Color(hex: 0x0B7A75), particles: [Color(hex: 0x17242B), Color(hex: 0x0B7A75)]
        ),
        typography: IntroTypography(wordmark: .title.weight(.semibold)),
        particles: IntroParticles(count: 1800),
        colorScheme: .light
    )
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255
        )
    }
}
