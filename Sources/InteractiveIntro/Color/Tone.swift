import SwiftUI

/// A color as numbers in OKLab, where equal steps look equally large.
struct Tone: Equatable {
    /// 0 is black, 1 is white.
    var lightness: Double
    var a: Double
    var b: Double

    static let black = Tone(lightness: 0, a: 0, b: 0)
    static let white = Tone(lightness: 1, a: 0, b: 0)

    init(lightness: Double, a: Double, b: Double) {
        (self.lightness, self.a, self.b) = (lightness, a, b)
    }

    /// - Parameter colorScheme: The appearance to read colors in that change between light and dark.
    init(_ color: Color, in colorScheme: ColorScheme = .light) {
        var environment = EnvironmentValues()
        environment.colorScheme = colorScheme
        let color = color.resolve(in: environment)
        func clamped(_ value: Float) -> Double { Double(min(max(value, 0), 1)) }
        self.init(red: clamped(color.linearRed), green: clamped(color.linearGreen), blue: clamped(color.linearBlue))
    }

    /// From linear sRGB.
    private init(red: Double, green: Double, blue: Double) {
        let l = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
        let m = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
        let s = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
        lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
        a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    }

    private var unclampedLinear: (red: Double, green: Double, blue: Double) {
        let l = pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3)
        let m = pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3)
        let s = pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3)
        return (
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
        )
    }

    private var isDisplayable: Bool {
        let (red, green, blue) = unclampedLinear
        return [red, green, blue].allSatisfy { (-0.0005...1.0005).contains($0) }
    }

    /// Fades toward gray until a screen can show it, which keeps the hue.
    private var displayable: Tone {
        guard !isDisplayable else { return self }
        var low = 0.0, high = 1.0
        for _ in 0..<12 {
            let middle = (low + high) / 2
            if withChroma(chroma * middle).isDisplayable { low = middle } else { high = middle }
        }
        return withChroma(chroma * low)
    }

    var color: Color {
        let (red, green, blue) = displayable.unclampedLinear
        func clamped(_ value: Double) -> Double { min(max(value, 0), 1) }
        return Color(.sRGBLinear, red: clamped(red), green: clamped(green), blue: clamped(blue))
    }

    /// How colorful it is. 0 is gray, and most brand colors sit between 0.1 and 0.3.
    var chroma: Double { (a * a + b * b).squareRoot() }

    func withChroma(_ value: Double) -> Tone {
        guard chroma > 0.0001 else { return self }
        return Tone(lightness: lightness, a: a / chroma * value, b: b / chroma * value)
    }

    func withLightness(_ value: Double) -> Tone {
        Tone(lightness: min(max(value, 0), 1), a: a, b: b).displayable
    }

    func turned(_ degrees: Double) -> Tone {
        let angle = degrees * .pi / 180
        return Tone(lightness: lightness, a: a * cos(angle) - b * sin(angle), b: a * sin(angle) + b * cos(angle)).displayable
    }

    func mixed(with other: Tone, by amount: Double) -> Tone {
        Tone(lightness: lightness + (other.lightness - lightness) * amount,
             a: a + (other.a - a) * amount, b: b + (other.b - b) * amount)
    }

    func distance(to other: Tone) -> Double {
        let (l, a, b) = (lightness - other.lightness, a - other.a, b - other.b)
        return (l * l + a * a + b * b).squareRoot()
    }

    /// Relative luminance, as WCAG defines it.
    var luminance: Double {
        let (red, green, blue) = displayable.unclampedLinear
        return min(max(0.2126 * red + 0.7152 * green + 0.0722 * blue, 0), 1)
    }

    /// The WCAG contrast ratio, from 1 to 21.
    func contrast(with other: Tone) -> Double {
        let (first, second) = (luminance, other.luminance)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }
}
