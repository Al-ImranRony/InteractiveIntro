import SwiftUI

/// A single artwork drawn with a theme's particles, for use elsewhere in your app: empty states,
/// headers, or a "Replay intro" row.
public struct IntroArtworkView: View {
    private let artwork: IntroArtwork
    private let theme: IntroTheme
    private let detail: ArtworkLibrary.Detail
    @State private var library: ArtworkLibrary
    @State private var renderer: StageRenderer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter isSmall: Uses fewer, larger particles. Best below about 150 points.
    public init(_ artwork: IntroArtwork, theme: IntroTheme, isSmall: Bool = false) {
        detail = isSmall ? .compact : .full
        self.artwork = artwork
        self.theme = theme
        _library = State(initialValue: ArtworkLibrary(theme: theme))
        _renderer = State(initialValue: StageRenderer(style: theme.particles, colorCount: theme.palette.particleColors.count))
    }

    public var body: some View {
        let loaded = library.count
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                guard loaded > 0 else { return }
                let side = min(size.width, size.height) * 0.94
                let rect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
                renderer.draw(
                    StageRenderer.Input(
                        stops: [StageStop(artwork: artwork, detail: detail, rect: rect, palette: theme.palette)],
                        library: library, position: 0, exit: 0, touch: nil,
                        time: timeline.date.timeIntervalSinceReferenceDate, reduceMotion: reduceMotion
                    ),
                    in: &context, size: size
                )
            }
        }
        .task(id: artwork.key) { await library.load(artwork, detail) }
        .accessibilityHidden(true)
    }
}
