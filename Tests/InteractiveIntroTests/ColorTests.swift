import SwiftUI
import Testing
@testable import InteractiveIntro

struct ColorTests {
    /// Every place where one color has to be read on another, for a palette and the backdrop under it.
    static func failures(_ palette: IntroPalette, _ backdrop: IntroBackdrop) -> [String] {
        let background = Tone(palette.background), surface = Tone(palette.surface)
        let ink = Tone(palette.ink), secondary = Tone(palette.secondaryInk)
        let accent = Tone(palette.accent), label = Tone(palette.onAccent)
        var pairs: [(String, Tone, Tone, Double)] = [
            ("title on background", ink, background, 4.5), ("title on row", ink, surface, 4.5),
            ("body on background", secondary, background, 4.5), ("detail on row", secondary, surface, 4.5),
            ("button label", label, accent, 4.5), ("button on background", accent, background, 3), ("selected row", accent, surface, 3)
        ]
        for behind in backdrop.grounds(over: background) {
            pairs.append(("title on backdrop", ink, behind, 4.5))
            pairs.append(("body on backdrop", secondary, behind, 4.5))
        }
        let grains = Tone(palette.particleColors[0])
        pairs.append(("main particles", grains, background, 3))
        return pairs.compactMap { name, first, second, goal in
            let ratio = first.contrast(with: second)
            return ratio >= goal ? nil : "\(name) is \(String(format: "%.2f", ratio)), needs \(goal)"
        }
    }

    static func failures(_ configuration: IntroConfiguration) -> [String] {
        let theme = configuration.theme
        return failures(theme.palette, theme.backdrop).map { "theme: \($0)" } + configuration.steps.flatMap { step in
            failures(step.palette ?? theme.palette, step.backdrop ?? theme.backdrop).map { "\(step.id): \($0)" }
        }
    }

    static let brands: [(String, IntroColors)] = [
        ("orange on black", IntroColors(accent: .orange, background: .black)),
        ("orange", IntroColors(accent: .orange)),
        ("black on orange", IntroColors(accent: .black, background: .orange)),
        ("yellow on white", IntroColors(accent: .yellow, background: .white)),
        ("navy on black", IntroColors(accent: Color(red: 0, green: 0, blue: 0.3), background: .black)),
        ("white on white", IntroColors(accent: .white, background: .white)),
        ("mid gray", IntroColors(accent: .gray, background: Color(white: 0.5))),
        ("red and blue", IntroColors(accent: .red, background: .white, secondary: .blue)),
        ("green on navy", IntroColors(accent: .green, background: Color(red: 0.05, green: 0.08, blue: 0.25), secondary: .pink)),
        ("violet", IntroColors(accent: .purple))
    ]

    // MARK: Math

    @Test func contrastMatchesKnownValues() {
        #expect(abs(Tone.black.contrast(with: .white) - 21) < 0.01)
        // #767676 is the lightest gray that passes AA on white.
        #expect(abs(Tone(Color(hex: 0x767676)).contrast(with: .white) - 4.54) < 0.01)
        #expect(abs(Tone(Color(red: 1, green: 0.584, blue: 0)).contrast(with: .black) - 9.6) < 0.1)
    }

    @Test(arguments: [0xFF8A1F, 0x0A2A33, 0xFFFFFF, 0x000000, 0x1F3BFF, 0x00FF00] as [UInt32])
    func colorsSurviveTheRoundTrip(hex: UInt32) {
        let before = Tone(Color(hex: hex))
        #expect(before.distance(to: Tone(before.color)) < 0.002)
    }

    // MARK: Palettes

    @Test func partialPalettesAreReadable() {
        let palettes = [
            IntroPalette(background: .black, ink: .white, accent: .orange), IntroPalette(background: .black), IntroPalette(accent: .yellow),
            IntroPalette(background: .orange, accent: .black), IntroPalette(background: .white, accent: .red), IntroPalette()
        ]
        for palette in palettes { #expect(Self.failures(palette, .plain).filter { !$0.hasPrefix("button on") && !$0.hasPrefix("selected") } == []) }
    }

    @Test(arguments: [Color.black, Color(white: 0.06), Color(hex: 0x0B0710), .white, Color(white: 0.95), .orange])
    func rowsStandOutFromTheBackground(background: Color) {
        let palette = IntroPalette(background: background)
        #expect(abs(Tone(palette.surface).lightness - Tone(background).lightness) > 0.03)
        // Black needs more than a hint: Apple's own dark rows sit around here.
        if background == .black { #expect(Tone(palette.surface).lightness > 0.2) }
    }

    @Test func givenPaletteColorsAreKept() {
        let palette = IntroPalette(background: .black, surface: .red, ink: .green, secondaryInk: .blue, accent: .orange, onAccent: .pink)
        #expect([palette.background, palette.surface, palette.ink] == [.black, .red, .green])
        #expect([palette.secondaryInk, palette.accent, palette.onAccent] == [.blue, .orange, .pink])
    }

    @Test func defaultPaletteIsUnchangedFromTwoPointZero() {
        let palette = IntroPalette()
        #expect(palette.surface == .white && palette.onAccent.resolve(in: EnvironmentValues()) == Color.white.resolve(in: EnvironmentValues()))
        #expect(palette.secondaryInk == Color(red: 0.33, green: 0.36, blue: 0.43))
    }

    // MARK: Recoloring

    @Test(arguments: IntroPreset.all) func presetsAreReadable(preset: IntroPreset) {
        #expect(Self.failures(.preset(preset, name: "Name") { true }) == [])
    }

    @Test(arguments: IntroPreset.all) func recoloredPresetsAreReadable(preset: IntroPreset) {
        for (name, colors) in Self.brands {
            #expect(Self.failures(.preset(preset, name: "Name", colors: colors) { true }) == [], "\(name)")
        }
    }

    @Test func anyPairOfColorsIsReadable() {
        var random = SeededRandom(seed: 11)
        func color() -> Color { Color(red: .random(in: 0...1, using: &random), green: .random(in: 0...1, using: &random), blue: .random(in: 0...1, using: &random)) }
        for index in 0..<400 {
            let colors = IntroColors(accent: color(), background: index % 3 == 0 ? nil : color(), secondary: index % 2 == 0 ? color() : nil)
            let preset = IntroPreset.all[index % IntroPreset.all.count]
            #expect(Self.failures(.preset(preset, name: "Name", colors: colors)) == [], "\(preset.id) \(colors)")
        }
    }

    @Test func brandColorsAreNeverAltered() {
        let colors = IntroColors(accent: .orange, background: .black)
        let result = IntroConfiguration.preset(.invoicing, name: "Name", colors: colors)
        #expect(result.theme.palette.background == .black)
        #expect(result.theme.palette.accent == .orange)
        #expect(result.theme.colorScheme == .dark)
        // A step with its own mood keeps one, in the brand's colors.
        let mood = result.steps.first { $0.id == "track" }?.palette
        #expect(mood?.background == .orange)
    }

    @Test func weakAccentBecomesTheButtonsLettering() {
        let palette = IntroConfiguration.preset(.tasks, name: "Name", colors: IntroColors(accent: .yellow, background: .white)).theme.palette
        #expect(palette.accent == palette.ink)
        #expect(palette.onAccent == .yellow)
        #expect(palette.particles.contains(.yellow) || palette.particles.allSatisfy { Tone($0).contrast(with: .white) > 1.5 })
    }

    @Test func withoutABackgroundTheCharacterStays() {
        let colors = IntroColors(accent: .teal)
        #expect(IntroConfiguration.preset(.sleep, name: "Name", colors: colors).theme.colorScheme == .dark)
        #expect(IntroConfiguration.preset(.tasks, name: "Name", colors: colors).theme.colorScheme == .light)
        #expect(IntroConfiguration.preset(.reading, name: "Name", colors: colors).theme.palette.background == .teal)
    }

    @Test func recoloringKeepsEverythingElse() {
        let original = IntroConfiguration.preset(.shortVideo, id: "x", name: "Name") { true }
        let result = original.recolored(with: IntroColors(accent: .mint, background: .black))
        #expect(result.steps.map(\.id) == original.steps.map(\.id))
        #expect(result.id == "x" && result.splash?.mark == original.splash?.mark)
        guard case .wall(let colors, _) = result.steps[0].backdrop else { return #expect(Bool(false), "the wall is gone") }
        #expect(colors.count == 5 && Set(colors).count == 5)
        // Stand-ins stay within a shade or two of the brand.
        let brand = Tone(.mint)
        for tone in colors.map({ Tone($0) }) {
            let turn = atan2(brand.a * tone.b - brand.b * tone.a, brand.a * tone.a + brand.b * tone.b) * 180 / .pi
            #expect(abs(turn) < 20)
        }
    }
}
