import SwiftUI

/// An app's own colors, used to show any flow in that app's look.
///
/// ```swift
/// let ours = IntroColors(accent: .orange, background: .black)
/// HomeView().introFlow(myConfiguration.recolored(with: ours))
/// ```
///
/// Your colors are never altered. The text, option rows, buttons and backdrops around them are chosen so
/// that text always reaches a contrast of 4.5:1. If the accent is too close to the background to carry a
/// button, such as yellow on white, the button takes the text color and the accent becomes its lettering.
public struct IntroColors: Sendable, Equatable {
    /// The color your app is known by: its buttons, its icon.
    public var accent: Color
    /// `nil` keeps the character of the flow. A dark one stays dark, a light one stays light, and one that
    /// fills the screen with color fills it with the accent.
    public var background: Color?
    /// A second brand color, for flows that use more than one.
    public var secondary: Color?
    /// Which appearance to read the colors in, if they change between light and dark.
    public var colorScheme: ColorScheme

    public init(accent: Color, background: Color? = nil, secondary: Color? = nil, colorScheme: ColorScheme = .light) {
        self.accent = accent
        self.background = background
        self.secondary = secondary
        self.colorScheme = colorScheme
    }
}

extension IntroConfiguration {
    /// This flow in another app's colors: palettes, particles, backdrops and the status bar.
    ///
    /// Videos and full-color artwork keep their own colors.
    public func recolored(with colors: IntroColors) -> IntroConfiguration {
        let repainter = Repainter(colors)
        var copy = self
        let base = repainter.palette(replacing: theme.palette)
        copy.theme.palette = base.palette
        copy.theme.colorScheme = base.colorScheme
        copy.theme.backdrop = repainter.backdrop(replacing: theme.backdrop, on: base)

        copy.steps = steps.map { step in
            var step = step
            var ground = base
            if let original = step.palette {
                // A step with colors of its own is a change of mood, so it has to stay one.
                ground = repainter.contrastingPalette(replacing: original, after: base)
                step.palette = ground.palette
                step.colorScheme = ground.colorScheme
            }
            step.backdrop = step.backdrop.map { repainter.backdrop(replacing: $0, on: ground) }
            return step
        }
        return copy
    }
}

/// Rebuilds palettes and backdrops from brand colors.
private struct Repainter {
    let accent: Tone
    let background: Tone?
    let secondary: Tone?
    /// The given colors as they were written, so they reach the screen untouched.
    private let originals: [(tone: Tone, color: Color)]

    struct Ground {
        var palette: IntroPalette
        var colorScheme: ColorScheme
        var background: Tone
        /// Every color that text is set in, for checking what may go behind it.
        var texts: [Tone]
    }

    init(_ colors: IntroColors) {
        let accent = Tone(colors.accent, in: colors.colorScheme)
        let background = colors.background.map { Tone($0, in: colors.colorScheme) }
        let secondary = colors.secondary.map { Tone($0, in: colors.colorScheme) }
        (self.accent, self.background, self.secondary) = (accent, background, secondary)
        originals = [(accent, colors.accent)] + [(background, colors.background), (secondary, colors.secondary)].compactMap {
            if let tone = $0.0, let color = $0.1 { (tone, color) } else { nil }
        }
    }

    private func color(_ tone: Tone) -> Color { originals.first { $0.tone == tone }?.color ?? tone.color }

    // MARK: Palettes

    func palette(replacing original: IntroPalette) -> Ground {
        palette(on: background ?? neutral(like: Tone(original.background)), replacing: original)
    }

    func contrastingPalette(replacing original: IntroPalette, after base: Ground) -> Ground {
        // The first brand color that looks different from what is already there, or else the opposite neutral.
        let choices = [secondary, accent, background].compactMap { $0 }
        let opposite = neutral(isDark: base.colorScheme == .light)
        let flood = choices.first { $0.distance(to: base.background) > 0.18 } ?? opposite
        return palette(on: flood, replacing: original)
    }

    /// A background with the same character as the original, in the accent's hue.
    private func neutral(like original: Tone) -> Tone {
        let isFlooded = original.chroma > 0.09 && (0.35...0.93).contains(original.lightness)
        if isFlooded { return accent }
        return neutral(isDark: original.lightness < 0.6, lightness: original.lightness)
    }

    private func neutral(isDark: Bool, lightness: Double? = nil) -> Tone {
        isDark
            ? accent.withChroma(min(accent.chroma, 0.03)).withLightness(min(lightness ?? 0.18, 0.24))
            : accent.withChroma(min(accent.chroma, 0.014)).withLightness(max(lightness ?? 0.965, 0.95))
    }

    private func palette(on ground: Tone, replacing original: IntroPalette) -> Ground {
        let ink = Contrast.ink(on: ground, hue: ground.chroma > 0.02 ? ground : accent)

        // The color for buttons: the accent, unless the accent is already the background.
        let candidates = [accent, secondary, background].compactMap { $0 }.filter { $0.distance(to: ground) > 0.02 }
        var surface = Contrast.surface(on: ground, ink: ink)
        var fill: Tone?
        for candidate in candidates.prefix(2) where candidate.contrast(with: ground) >= Contrast.control {
            // Rows move closer to the background if that is what it takes to tell a selected one apart.
            let row = [1, 0.6, 0.3].map { Contrast.surface(on: ground, ink: ink, strength: $0) }
                .first { candidate.contrast(with: $0) >= Contrast.control }
            if let row {
                (surface, fill) = (row, candidate)
                break
            }
        }

        let label: Tone
        if let fill {
            label = Contrast.label(on: fill)
        } else {
            // Turn the button over: the text color as its fill, with the brand color as lettering.
            label = ([accent] + candidates + [ground]).first { $0.contrast(with: ink) >= Contrast.text } ?? Contrast.label(on: ink)
        }
        let button = fill ?? ink
        let secondaryInk = Contrast.secondaryInk(from: ink, on: [ground, surface])

        let palette = IntroPalette(
            background: color(ground), surface: color(surface), ink: color(ink), secondaryInk: color(secondaryInk),
            accent: color(button), onAccent: color(label),
            particles: particles(replacing: original, on: ground, ink: ink).map(color)
        )
        return Ground(palette: palette, colorScheme: ink.lightness > ground.lightness ? .dark : .light,
                      background: ground, texts: [ink, secondaryInk])
    }

    /// Keeps the roles of the original particles: those in the text color, those in the accent, and a third.
    private func particles(replacing original: IntroPalette, on ground: Tone, ink: Tone) -> [Tone] {
        // The accent has to be visible as grains on this background, or it gives way to the text color.
        let brand = [accent, secondary].compactMap { $0 }.first { $0.contrast(with: ground) >= 1.6 } ?? ink
        let third = secondary.flatMap { $0.contrast(with: ground) >= 1.6 && $0 != brand ? $0 : nil } ?? brand.mixed(with: ink, by: 0.45)
        guard original.particleColors.count > 1 else {
            // One color carries the whole shape, so it needs real contrast.
            return [brand.contrast(with: ground) >= Contrast.control ? brand : ink]
        }
        let inkBefore = Tone(original.ink), accentBefore = Tone(original.accent)
        var result: [Tone] = []
        for tone in original.particleColors.map({ Tone($0) }) {
            let role = tone.distance(to: inkBefore) <= tone.distance(to: accentBefore) ? ink : brand
            let isTaken = result.contains(role)
            result.append(isTaken ? (result.contains(brand) ? third : brand) : role)
        }
        // Most grains have the first color, so it is the one that has to draw the shape.
        if result[0].contrast(with: ground) < Contrast.control { result = [ink] + result.filter { $0 != ink }.prefix(result.count - 1) }
        return result
    }

    // MARK: Backdrops

    func backdrop(replacing original: IntroBackdrop, on ground: Ground) -> IntroBackdrop {
        switch original {
        case .plain, .video: original
        case .aurora(let colors): .aurora(washes(colors.count, on: ground, limit: 0.5))
        case .bubbles(let colors): .bubbles(washes(colors.count, on: ground, limit: 0.34))
        case .grid: .grid(washes(1, on: ground, limit: 0.26)[0])
        case .contours: .contours(washes(1, on: ground, limit: 0.4)[0])
        case .waves: .waves(washes(1, on: ground, limit: 0.5)[0])
        case .rays: .rays(washes(1, on: ground, limit: 0.26)[0])
        case .wall(let colors, let dimming): .wall(brandColors(colors.count, on: ground).map(color), dimming: dimming)
        }
    }

    /// Mixes of the brand colors into the background that text can still be read on.
    private func washes(_ count: Int, on ground: Ground, limit: Double) -> [Color] {
        let brand = brandColors(count, on: ground)
        return brand.map { Contrast.tint($0, into: ground.background, limit: limit, under: ground.texts).color }
    }

    /// As many distinct colors as asked for. Shades of the first stand in for missing ones, with barely a
    /// change of hue, so nothing appears that the brand would not recognize.
    private func brandColors(_ count: Int, on ground: Ground) -> [Tone] {
        var colors = [accent, secondary].compactMap { $0 }.filter { $0.distance(to: ground.background) > 0.08 }
        if colors.isEmpty { colors = [Tone(ground.palette.ink)] }
        let base = colors[0]
        for (turn, shade) in [(-9.0, -0.13), (8, 0.09), (-14, -0.24), (4, -0.06)] where colors.count < count {
            colors.append(base.turned(turn).withLightness(base.lightness + shade))
        }
        while colors.count < count { colors.append(base) }
        return Array(colors.prefix(count))
    }
}
