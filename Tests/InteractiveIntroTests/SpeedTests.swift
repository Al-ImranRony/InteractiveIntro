import SwiftUI
import Testing
@testable import InteractiveIntro

/// Measures what the stage costs the main thread per frame. Only meaningful with optimization:
///
///     swift test -c release -Xswiftc -enable-testing --filter SpeedTests
///
/// A 120 Hz screen leaves 8.3 ms for everything. This does not include the GPU's share.
#if !DEBUG
@MainActor
@Suite(.serialized)
struct SpeedTests {
    final class Clock { var samples: [Double] = [] }

    /// Median and worst milliseconds to draw one frame, halfway through a transition.
    func measure(_ draw: @escaping (inout GraphicsContext, CGSize, Int) -> Void) -> (median: Double, worst: Double) {
        let clock = Clock()
        for frame in 0..<90 {
            let renderer = ImageRenderer(content: Canvas { context, size in
                let start = ContinuousClock.now
                draw(&context, size, frame)
                let elapsed = ContinuousClock.now - start
                clock.samples.append(Double(elapsed.components.attoseconds) / 1e15)
            }.frame(width: 402, height: 874))
            renderer.scale = 0.1
            _ = renderer.cgImage
        }
        let sorted = clock.samples.dropFirst(10).sorted()
        return (sorted[sorted.count / 2], sorted[sorted.count * 95 / 100])
    }

    @Test(arguments: IntroPreset.all) func transitionsLeaveTimeToSpare(preset: IntroPreset) async {
        let theme = preset.theme
        let library = ArtworkLibrary(theme: theme)
        let renderer = StageRenderer(style: theme.particles, colorCount: theme.palette.particleColors.count)
        let rect = CGRect(x: 56, y: 130, width: 290, height: 290)
        let artworks = [preset.artwork, IntroArtwork.symbol("star.fill")]
        for artwork in artworks { await library.load(artwork, .full) }
        let stops = artworks.map { StageStop(artwork: $0, rect: rect, palette: theme.palette) }
        let result = measure { context, size, frame in
            renderer.draw(
                StageRenderer.Input(stops: stops, library: library, position: Double(frame % 90) / 90, exit: 0,
                                    touch: CGPoint(x: 200, y: 260), time: Double(frame) / 60, reduceMotion: false),
                in: &context, size: size
            )
        }
        print(String(format: "SPEED %@ %d grains: median %.2f ms, 95%% %.2f ms", preset.id, theme.particles.count, result.median, result.worst))
        #expect(result.median < 3)
    }

    nonisolated static let backdrops: [(String, IntroBackdrop)] = [
        ("aurora", .aurora([.red, .blue])), ("grid", .grid(.red)), ("contours", .contours(.red)), ("waves", .waves(.red)),
        ("rays", .rays(.red)), ("bubbles", .bubbles([.red, .blue])), ("wall", .wall([.red, .blue, .green]))
    ]

    /// Draws each backdrop at a tenth of the size, so nearly all of the time is spent building it.
    @Test(arguments: backdrops) func backdropsLeaveTimeToSpare(name: String, backdrop: IntroBackdrop) {
        var samples: [Double] = []
        for frame in 0..<60 {
            let layers = BackdropLayers(backdrops: [.init(color: .black, backdrop: backdrop)], position: Double(frame) / 60, isPaused: false)
            let renderer = ImageRenderer(content: layers.frame(width: 402, height: 874))
            renderer.scale = 0.1
            let start = ContinuousClock.now
            _ = renderer.cgImage
            samples.append(Double((ContinuousClock.now - start).components.attoseconds) / 1e15)
        }
        let median = samples.dropFirst(10).sorted()[25]
        print(String(format: "SPEED backdrop %@: median %.2f ms", name, median))
        #expect(median < 4)
    }
}
#endif
