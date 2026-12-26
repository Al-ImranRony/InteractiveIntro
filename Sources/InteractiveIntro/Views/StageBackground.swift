import SwiftUI

/// The backdrop and the particles, both driven by the stage position.
struct StageBackground: View {
    let model: IntroModel
    let progress: StageProgress
    let library: ArtworkLibrary
    let touch: CGPoint?

    @State private var renderer: StageRenderer
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(model: IntroModel, progress: StageProgress, library: ArtworkLibrary, touch: CGPoint?) {
        self.model = model
        self.progress = progress
        self.library = library
        self.touch = touch
        _renderer = State(initialValue: StageRenderer(style: model.configuration.theme.particles, colorCount: model.particleColorCount))
    }

    var body: some View {
        let stops = stops
        ZStack {
            BackdropLayers(
                backdrops: stops.indices.map(model.backdrop(at:)),
                position: progress.position,
                isPaused: scenePhase == .background || reduceMotion
            )
            StageCanvas(
                stops: stops,
                library: library,
                renderer: renderer,
                touch: touch.map { CGPoint(x: $0.x - progress.container.minX, y: $0.y - progress.container.minY) },
                isPaused: scenePhase == .background || reduceMotion,
                reduceMotion: reduceMotion,
                position: progress.position,
                exit: progress.exit
            )
        }
        .compositingGroup()
        .opacity(1 - pow(progress.exit, 2))
        .accessibilityHidden(true)
    }

    private var stops: [StageStop] {
        let theme = model.configuration.theme
        let layout = StageLayout(progress, theme: theme, layoutDirection: layoutDirection, dynamicTypeSize: dynamicTypeSize)
        let splash = model.showsSplash ? model.configuration.splash : nil
        var stops = [
            StageStop(palette: theme.palette, opacity: 0),
            StageStop(artwork: splash?.mark, rect: splash == nil ? nil : layout.mark, palette: theme.palette,
                      opacity: splash == nil ? 0 : 1, resolves: splash?.resolvesToArtwork ?? false)
        ]
        for step in model.steps {
            let artwork = step.placement == .dispersed ? nil : model.artwork(for: step)
            stops.append(StageStop(
                artwork: artwork,
                detail: step.detail,
                rect: layout.artwork(for: step.placement),
                palette: step.palette ?? theme.palette,
                opacity: artwork == nil ? 0.4 : 1,
                resolves: theme.particles.resolvesToArtwork
            ))
        }
        return stops
    }
}

extension StageLayout {
    @MainActor
    init(_ progress: StageProgress, theme: IntroTheme, layoutDirection: LayoutDirection, dynamicTypeSize: DynamicTypeSize) {
        self.init(
            container: progress.container.size,
            content: progress.content.offsetBy(dx: -progress.container.minX, dy: -progress.container.minY),
            alignment: theme.alignment,
            isRightToLeft: layoutDirection == .rightToLeft,
            prefersText: dynamicTypeSize >= .xxxLarge
        )
    }
}

extension IntroModel {
    var particleColorCount: Int {
        ([configuration.theme.palette] + steps.compactMap(\.palette)).map(\.particleColors.count).max() ?? 1
    }

    func palette(for step: IntroStep?) -> IntroPalette { step?.palette ?? configuration.theme.palette }

    /// The backdrop at a stage stop. The first two belong to the splash.
    func backdrop(at stop: Int) -> BackdropLayers.Item {
        let step = steps.indices.contains(stop - 2) ? steps[stop - 2] : nil
        return BackdropLayers.Item(color: palette(for: step).background, backdrop: step?.backdrop ?? configuration.theme.backdrop)
    }
}

/// Redraws on every frame, and once per step of any animation on `position` or `exit`.
private struct StageCanvas: View, Animatable {
    let stops: [StageStop]
    let library: ArtworkLibrary
    let renderer: StageRenderer
    let touch: CGPoint?
    let isPaused: Bool
    let reduceMotion: Bool
    var position: Double
    var exit: Double

    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(position, exit) }
        set { (position, exit) = (newValue.first, newValue.second) }
    }

    var body: some View {
        // Read here so the canvas redraws when artwork arrives, even while paused.
        let loaded = library.count
        TimelineView(.animation(paused: isPaused)) { timeline in
            Canvas { context, size in
                _ = loaded
                renderer.draw(
                    StageRenderer.Input(
                        stops: stops, library: library, position: position, exit: exit, touch: touch,
                        time: timeline.date.timeIntervalSinceReferenceDate, reduceMotion: reduceMotion
                    ),
                    in: &context, size: size
                )
            }
        }
        .allowsHitTesting(false)
    }
}
