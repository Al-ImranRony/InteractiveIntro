import SwiftUI

/// The look of a flow: color, type, particles, backdrop and controls.
public struct IntroTheme: Sendable {
    public enum Alignment: Sendable { case leading, center }

    public enum ProgressStyle: Sendable {
        /// Dots above the main button.
        case dots
        /// A segmented bar at the top.
        case bar
        /// "2/5" at the top.
        case counter
        case none
    }

    public enum ControlShape: Sendable {
        case capsule
        case rounded(CGFloat)
        case rectangle
    }

    public var palette: IntroPalette
    public var typography: IntroTypography
    public var particles: IntroParticles
    public var backdrop: IntroBackdrop
    public var alignment: Alignment
    public var progress: ProgressStyle
    public var controlShape: ControlShape
    /// Set this when your colors do not adapt, so the status bar and keyboard match them.
    public var colorScheme: ColorScheme?
    public var haptics: Bool

    public init(
        palette: IntroPalette = IntroPalette(),
        typography: IntroTypography = IntroTypography(),
        particles: IntroParticles = IntroParticles(),
        backdrop: IntroBackdrop = .plain,
        alignment: Alignment = .leading,
        progress: ProgressStyle = .dots,
        controlShape: ControlShape = .capsule,
        colorScheme: ColorScheme? = nil,
        haptics: Bool = true
    ) {
        self.palette = palette
        self.typography = typography
        self.particles = particles
        self.backdrop = backdrop
        self.alignment = alignment
        self.progress = progress
        self.controlShape = controlShape
        self.colorScheme = colorScheme
        self.haptics = haptics
    }
}

public struct IntroPalette: Sendable {
    public var background: Color
    /// Fill for option rows and text fields.
    public var surface: Color
    public var ink: Color
    public var secondaryInk: Color
    /// The main button and selected options.
    public var accent: Color
    /// Text on top of `accent`.
    public var onAccent: Color
    /// One to three particle colors, most common first. Empty uses `ink` and `accent`.
    public var particles: [Color]

    public init(
        background: Color = Color(red: 0.96, green: 0.965, blue: 0.975),
        surface: Color = .white,
        ink: Color = Color(red: 0.07, green: 0.09, blue: 0.15),
        secondaryInk: Color = Color(red: 0.33, green: 0.36, blue: 0.43),
        accent: Color = Color(red: 0.13, green: 0.29, blue: 0.87),
        onAccent: Color = .white,
        particles: [Color] = []
    ) {
        self.background = background
        self.surface = surface
        self.ink = ink
        self.secondaryInk = secondaryInk
        self.accent = accent
        self.onAccent = onAccent
        self.particles = particles
    }

    var particleColors: [Color] { particles.isEmpty ? [ink, accent] : Array(particles.prefix(3)) }
}

/// Fonts for each role. Use text styles, or `relativeTo:` for custom fonts, so they follow Dynamic Type.
public struct IntroTypography: Sendable {
    /// The app name on the splash.
    public var wordmark: Font
    public var title: Font
    public var body: Font
    public var button: Font
    public var caption: Font
    /// The font for letters drawn as particles.
    public var glyph: Font

    public init(
        wordmark: Font = .largeTitle.weight(.bold),
        title: Font = .largeTitle.weight(.bold),
        body: Font = .body,
        button: Font = .headline,
        caption: Font = .subheadline,
        glyph: Font = .system(size: 240, weight: .heavy)
    ) {
        self.wordmark = wordmark
        self.title = title
        self.body = body
        self.button = button
        self.caption = caption
        self.glyph = glyph
    }
}

/// How the particle stage is drawn.
public struct IntroParticles: Sendable {
    public enum Shape: Sendable {
        case dot
        case square
        /// Short strokes that stretch in the direction they travel.
        case streak
    }

    public enum Arrangement: Sendable {
        /// Loose grains that drift.
        case scattered
        /// A halftone grid with a slow wave passing through it.
        case halftone
    }

    public var shape: Shape
    public var arrangement: Arrangement
    /// The number of particles. 900 to 1,800 suits most artwork.
    public var count: Int
    /// Multiplies the size of every particle.
    public var size: CGFloat
    /// Swaps particles for the sharp artwork whenever a step is at rest.
    public var resolvesToArtwork: Bool
    /// Pushes particles away from a finger.
    public var respondsToTouch: Bool

    public init(
        shape: Shape = .dot,
        arrangement: Arrangement = .scattered,
        count: Int = 1400,
        size: CGFloat = 1,
        resolvesToArtwork: Bool = false,
        respondsToTouch: Bool = true
    ) {
        self.shape = shape
        self.arrangement = arrangement
        self.count = min(max(count, 100), 4000)
        self.size = size
        self.resolvesToArtwork = resolvesToArtwork
        self.respondsToTouch = respondsToTouch
    }
}

/// What sits behind the particles.
public enum IntroBackdrop: Sendable {
    /// The palette's background color.
    case plain
    /// Slow-moving fields of color over the background.
    case aurora([Color])
    /// A muted, looping video that fills the screen. `dimming` runs from 0 to 1.
    case video(URL, dimming: Double = 0.35)
}
