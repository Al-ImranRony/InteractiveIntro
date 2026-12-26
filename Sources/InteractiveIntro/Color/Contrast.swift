import SwiftUI

/// The rules that choose readable colors around the ones an app brings.
enum Contrast {
    /// WCAG AA for body text, with a little to spare for rounding.
    static let text = 4.55
    /// What titles aim for.
    static let title = 7.0
    /// WCAG AA for controls.
    static let control = 3.0

    /// Text for a background: a dark or light tint of `hue`, or plain black or white where a tint is too weak.
    static func ink(on background: Tone, hue: Tone, goal: Double = title) -> Tone {
        let isDark = background.contrast(with: .black) >= background.contrast(with: .white)
        let tint = isDark
            ? hue.withChroma(min(hue.chroma, 0.045)).withLightness(0.2)
            : hue.withChroma(min(hue.chroma, 0.014)).withLightness(0.975)
        return background.contrast(with: tint) >= goal ? tint : isDark ? .black : .white
    }

    /// Text for a button. Brands expect white lettering, so it is used wherever it is readable.
    static func label(on fill: Tone) -> Tone {
        fill.contrast(with: .white) >= text ? .white : ink(on: fill, hue: fill, goal: text)
    }

    /// A step away from the background for option rows, on which `ink` stays readable.
    /// - Parameter strength: 1 is the usual step, and 0 is the background itself.
    static func surface(on background: Tone, ink: Tone, strength: Double = 1) -> Tone {
        let isDark = ink.lightness < background.lightness
        if isDark {
            // Paper gets lighter rows. White has nowhere lighter to go.
            let step = background.lightness > 0.97 ? -0.035 : min(0.05, 1 - background.lightness)
            return background.withLightness(background.lightness + step * strength)
        }
        // Near black, the same step is much harder to see, so it grows.
        let step = 0.08 + max(0, 0.2 - background.lightness) * 0.7
        let raised = background.withLightness(background.lightness + step * strength)
        if raised.contrast(with: ink) >= title { return raised }
        return background.withLightness(background.lightness - 0.07 * strength)
    }

    /// The softest version of `ink` that is still readable on every one of `grounds`.
    static func secondaryInk(from ink: Tone, on grounds: [Tone]) -> Tone {
        for amount in stride(from: 0.7, to: 1, by: 0.05) {
            let candidate = grounds[0].mixed(with: ink, by: amount)
            if grounds.allSatisfy({ $0.contrast(with: candidate) >= text }) { return candidate }
        }
        return ink
    }

    /// The strongest mix of `color` into `background`, up to `limit`, that `texts` can still be read on.
    static func tint(_ color: Tone, into background: Tone, limit: Double, under texts: [Tone]) -> Tone {
        for amount in stride(from: limit, to: 0, by: -0.04) {
            let candidate = background.mixed(with: color, by: amount)
            if texts.allSatisfy({ $0.contrast(with: candidate) >= text }) { return candidate }
        }
        return background
    }
}

extension IntroBackdrop {
    /// The colors text may end up on. Videos and walls fade to the background behind text instead.
    func grounds(over background: Tone) -> [Tone] {
        let washes: [Color] = switch self {
        case .plain, .video, .wall: []
        case .aurora(let colors), .bubbles(let colors): colors
        case .grid(let color), .contours(let color), .waves(let color), .rays(let color): [color]
        }
        return washes.map { background.mixed(with: Tone($0), by: Double($0.resolve(in: EnvironmentValues()).opacity)) }
    }
}

extension IntroPalette {
    /// Strengthens the secondary text if a backdrop would make it hard to read.
    func readable(over backdrop: IntroBackdrop) -> IntroPalette {
        let background = Tone(background), current = Tone(secondaryInk)
        let grounds = [background, Tone(surface)] + backdrop.grounds(over: background)
        guard grounds.contains(where: { $0.contrast(with: current) < Contrast.text }) else { return self }
        var copy = self
        copy.secondaryInk = Contrast.secondaryInk(from: Tone(ink), on: grounds).color
        return copy
    }
}
