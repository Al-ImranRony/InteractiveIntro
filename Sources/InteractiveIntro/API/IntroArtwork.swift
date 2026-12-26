import SwiftUI

/// Something the particles can form.
public struct IntroArtwork: Sendable {
    enum Source: Sendable {
        case symbol(String, Font.Weight)
        case image(String, Bundle?, tinted: Bool)
        case text(String)
        case view(@MainActor @Sendable () -> AnyView)
    }

    let source: Source
    /// Identifies the artwork so it is only sampled once.
    let key: String

    /// An SF Symbol. Filled symbols read best.
    public static func symbol(_ name: String, weight: Font.Weight = .semibold) -> IntroArtwork {
        IntroArtwork(source: .symbol(name, weight), key: "symbol:\(name):\(weight)")
    }

    /// An image from an asset catalog. Transparent areas are ignored.
    ///
    /// An image without any, such as an app icon, is shown whole with rounded corners, and its particles
    /// form the mark inside it. A black or gray logo on white is lifted off the white and drawn in the theme's ink.
    ///
    /// - Parameter tinted: Draws the sharp version in the theme's ink instead of its own colors.
    public static func image(_ name: String, bundle: Bundle? = nil, tinted: Bool = false) -> IntroArtwork {
        IntroArtwork(source: .image(name, bundle, tinted: tinted), key: "image:\(name):\(bundle?.bundlePath ?? ""):\(tinted)")
    }

    /// A letter, number or short word, drawn in the theme's `glyph` font.
    public static func text(_ text: String) -> IntroArtwork {
        IntroArtwork(source: .text(text), key: "text:\(text)")
    }

    /// Any SwiftUI view, drawn once at its ideal size. `id` must be unique to the drawing.
    public static func view<Content: View>(
        id: String,
        @ViewBuilder _ content: @escaping @MainActor @Sendable () -> Content
    ) -> IntroArtwork {
        IntroArtwork(source: .view { AnyView(content()) }, key: "view:\(id)")
    }
}

extension IntroArtwork: Equatable {
    public static func == (lhs: IntroArtwork, rhs: IntroArtwork) -> Bool { lhs.key == rhs.key }
}
