import AVFoundation
import AVKit
import SwiftUI

/// Cross-fades between the backdrops on either side of the stage position.
struct BackdropLayers: View, Animatable {
    struct Item: Equatable {
        var color: Color
        var backdrop: IntroBackdrop
    }

    /// Neighboring stops with the same backdrop, drawn once and never interrupted.
    struct Run: Identifiable {
        let item: Item
        let stops: ClosedRange<Int>
        var id: Int { stops.lowerBound }
    }

    private let runs: [Run]
    var position: Double
    let isPaused: Bool

    init(backdrops: [Item], position: Double, isPaused: Bool) {
        runs = Self.runs(of: backdrops)
        self.position = position
        self.isPaused = isPaused
    }

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        let clamped = min(max(position, 0), Double(runs.last?.stops.upperBound ?? 0))
        ZStack {
            ForEach(Self.visible(runs, at: clamped)) { run in
                // Each layer covers the one before it, so the lower one stays opaque.
                BackdropView(item: run.item, position: position, isPaused: isPaused || Double(run.id) >= clamped + 1)
                    .opacity(min(max(clamped - Double(run.id) + 1, 0), 1))
            }
        }
    }

    static func runs(of items: [Item]) -> [Run] {
        items.indices.reduce(into: []) { runs, index in
            if let last = runs.last, last.item == items[index] {
                runs[runs.count - 1] = Run(item: last.item, stops: last.stops.lowerBound...index)
            } else {
                runs.append(Run(item: items[index], stops: index...index))
            }
        }
    }

    static func visible(_ runs: [Run], at position: Double) -> [Run] {
        guard let current = runs.firstIndex(where: { Double($0.stops.upperBound) + 1 > position }) else { return [] }
        let next = current + 1
        guard runs.indices.contains(next) else { return [runs[current]] }
        if Double(runs[next].id) < position + 1 { return [runs[current], runs[next]] }
        // Load the next video early so it is ready when the swipe starts.
        if case .video = runs[next].item.backdrop, Double(runs[next].id) <= position + 1 { return [runs[current], runs[next]] }
        return [runs[current]]
    }
}

private struct BackdropView: View {
    let item: BackdropLayers.Item
    /// Patterns shift a little with it, so a swipe has depth.
    let position: Double
    let isPaused: Bool

    var body: some View {
        ZStack {
            item.color
            switch item.backdrop {
            case .plain:
                EmptyView()
            case .aurora(let colors):
                AuroraView(colors: colors, isPaused: isPaused)
            case .video(let url, let dimming):
                LoopingVideo(url: url, isPaused: isPaused)
                PictureShade(color: item.color, dimming: dimming)
            case .wall(let colors, let dimming):
                WallPattern(colors: colors, background: item.color, position: position, isPaused: isPaused)
                PictureShade(color: item.color, dimming: dimming)
            case .grid(let color): GridPattern(color: color, position: position, isPaused: isPaused)
            case .contours(let color): ContourPattern(color: color, position: position, isPaused: isPaused)
            case .waves(let color): WavePattern(color: color, position: position, isPaused: isPaused)
            case .rays(let color): RayPattern(color: color, position: position, isPaused: isPaused)
            case .bubbles(let colors): BubblePattern(colors: colors, position: position, isPaused: isPaused)
            }
        }
    }
}

/// Keeps text and controls readable over any picture.
private struct PictureShade: View {
    let color: Color
    let dimming: Double

    var body: some View {
        color.opacity(dimming)
        LinearGradient(
            stops: [
                .init(color: color.opacity(0.6), location: 0), .init(color: color.opacity(0), location: 0.17),
                .init(color: color.opacity(0), location: 0.3), .init(color: color.opacity(0.92), location: 0.72)
            ],
            startPoint: .top, endPoint: .bottom
        )
    }
}

private struct AuroraView: View {
    let colors: [Color]
    let isPaused: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: isPaused)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate * 0.22
                let reach = max(size.width, size.height) * 0.62
                for (index, color) in colors.enumerated() {
                    let offset = Double(index) * 2.1
                    let center = CGPoint(
                        x: size.width * (0.5 + 0.48 * cos(time + offset)),
                        y: size.height * (0.4 + 0.4 * sin(time * 0.8 + offset * 1.4))
                    )
                    let gradient = Gradient(stops: [
                        .init(color: color, location: 0), .init(color: color.opacity(0.45), location: 0.4), .init(color: color.opacity(0), location: 1)
                    ])
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: reach)
                    )
                }
            }
        }
    }
}

/// A silent looping video that fills its space.
private struct LoopingVideo: View {
    let url: URL
    let isPaused: Bool

    @State private var player = AVQueuePlayer()
    @State private var looper: AVPlayerLooper?
    @State private var aspect: CGFloat?

    var body: some View {
        GeometryReader { proxy in
            if let aspect {
                // `VideoPlayer` only fits, so give it a frame of the video's own shape that covers the space.
                let width = max(proxy.size.width, proxy.size.height * aspect)
                VideoPlayer(player: player)
                    .frame(width: width, height: width / aspect)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    .allowsHitTesting(false)
            }
        }
        .clipped()
        .task(id: url) { await load() }
        .onChange(of: isPaused) { play() }
        .onDisappear { player.pause() }
    }

    /// Copies only the picture. Without an audio track, playback cannot interrupt someone's music.
    private func load() async {
        let asset = AVURLAsset(url: url)
        guard let track = try? await asset.loadTracks(withMediaType: .video).first,
              let (size, transform, range) = try? await track.load(.naturalSize, .preferredTransform, .timeRange) else { return }
        let composition = AVMutableComposition()
        guard let copy = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
              (try? copy.insertTimeRange(range, of: track, at: .zero)) != nil else { return }
        copy.preferredTransform = transform

        let shown = CGRect(origin: .zero, size: size).applying(transform)
        guard shown.height != 0 else { return }
        aspect = abs(shown.width / shown.height)
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(asset: composition))
        play()
    }

    private func play() {
        if isPaused { player.pause() } else { player.play() }
    }
}
