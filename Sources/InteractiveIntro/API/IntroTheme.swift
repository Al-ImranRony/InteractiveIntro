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

public struct IntroPalette: Sendable, Equatable {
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

    /// Give the colors you have. The rest are chosen to be readable on them, and with none given you get
    /// a light blue-on-gray palette. Colors you give are never changed.
    ///
    /// To turn an app's one or two brand colors into a whole look, see ``IntroColors``.
    public init(
        background: Color? = nil,
        surface: Color? = nil,
        ink: Color? = nil,
        secondaryInk: Color? = nil,
        accent: Color? = nil,
        onAccent: Color? = nil,
        particles: [Color] = []
    ) {
        let standard = Self.standard
        let ground = background ?? standard.background
        let groundTone = Tone(ground)

        let text = ink ?? {
            guard background != nil else { return standard.ink }
            return Contrast.ink(on: groundTone, hue: groundTone).color
        }()
        let row = surface ?? {
            guard background != nil || ink != nil else { return standard.surface }
            return Contrast.surface(on: groundTone, ink: Tone(text)).color
        }()
        let button = accent ?? {
            let fits = Tone(standard.accent).contrast(with: groundTone) >= Contrast.control
            return fits ? standard.accent : text
        }()

        self.background = ground
        self.surface = row
        self.ink = text
        self.secondaryInk = secondaryInk ?? {
            guard background != nil || ink != nil || surface != nil else { return standard.secondaryInk }
            return Contrast.secondaryInk(from: Tone(text), on: [groundTone, Tone(row)]).color
        }()
        self.accent = button
        self.onAccent = onAccent ?? Contrast.label(on: Tone(button)).color
        self.particles = particles
    }

    private static let standard = (
        background: Color(red: 0.96, green: 0.965, blue: 0.975), surface: Color.white,
        ink: Color(red: 0.07, green: 0.09, blue: 0.15), secondaryInk: Color(red: 0.33, green: 0.36, blue: 0.43),
        accent: Color(red: 0.13, green: 0.29, blue: 0.87)
    )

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
        /// Outlined circles. Fewer, larger particles suit them: around 600, at a size of 1.2 or more.
        case ring
        case diamond
        case plus
        /// Four-pointed stars.
        case spark
        /// Upright bars that rise and fall like an equalizer.
        case bar
    }

    public enum Arrangement: Sendable {
        /// Loose grains that drift.
        case scattered
        /// A halftone grid with a slow wave passing through it.
        case halftone
        /// An even grid of same-sized particles. With squares it looks like pixels.
        case mosaic
    }

    /// The way particles travel from one shape to the next.
    public enum Motion: Sendable {
        /// Gentle curves.
        case arc
        /// Everything turns around the middle, like stirred water.
        case swirl
        /// Apart, then back together.
        case burst
        /// Up and over, like steam.
        case rise
        /// Down, like rain.
        case fall
        /// Across, then up or down, as if along the lines of a grid.
        case grid
    }

    /// What a finger does to the particles near it.
    public enum Touch: Sendable {
        case push
        case pull
        case swirl
        /// Rings spread out from the finger.
        case ripple
    }

    public var shape: Shape
    public var arrangement: Arrangement
    /// The number of particles. 900 to 1,800 suits most artwork.
    public var count: Int
    /// Multiplies the size of every particle.
    public var size: CGFloat
    /// Swaps particles for the sharp artwork whenever a step is at rest.
    public var resolvesToArtwork: Bool
    /// Whether particles react to a finger. `touch` decides how.
    public var respondsToTouch: Bool
    public var motion: Motion
    public var touch: Touch

    public init(
        shape: Shape = .dot,
        arrangement: Arrangement = .scattered,
        count: Int = 1400,
        size: CGFloat = 1,
        resolvesToArtwork: Bool = false,
        respondsToTouch: Bool = true,
        motion: Motion = .arc,
        touch: Touch = .push
    ) {
        self.shape = shape
        self.arrangement = arrangement
        self.count = min(max(count, 100), 4000)
        self.size = size
        self.resolvesToArtwork = resolvesToArtwork
        self.respondsToTouch = respondsToTouch
        self.motion = motion
        self.touch = touch
    }
}

/// What sits behind the particles.
///
/// Text is drawn straight on top of every backdrop except `video` and `wall`, so choose colors close to
/// the background. ``IntroConfiguration/recolored(with:)`` does that for you.
public enum IntroBackdrop: Sendable, Equatable {
    /// The palette's background color.
    case plain
    /// Slow-moving fields of color over the background.
    case aurora([Color])
    /// A muted, looping video that fills the screen. `dimming` runs from 0 to 1.
    case video(URL, dimming: Double = 0.35)
    /// Graph paper. Squares light up here and there.
    case grid(Color)
    /// The height lines of a map.
    case contours(Color)
    /// Lines that roll like a slow sea.
    case waves(Color)
    /// A sunburst that turns behind the artwork.
    case rays(Color)
    /// Large, soft circles that float upward.
    case bubbles([Color])
    /// A tilted wall of moving pictures, drawn from these colors. It fades out behind the text.
    case wall([Color], dimming: Double = 0)
}
