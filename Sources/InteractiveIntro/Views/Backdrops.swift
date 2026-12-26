import AVFoundation
import AVKit
import SwiftUI

/// Cross-fades between the backdrops on either side of the stage position.
struct BackdropLayers: View, Animatable {
    struct Item {
        var color: Color
        var backdrop: IntroBackdrop
    }

    let backdrops: [Item]
    var position: Double
    let isPaused: Bool

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        let clamped = min(max(position, 0), Double(backdrops.count - 1))
        ZStack {
            ForEach(visible(at: clamped), id: \.self) { index in
                // Each layer covers the one before it, so the lower one stays opaque.
                BackdropView(item: backdrops[index], isPaused: isPaused || abs(clamped - Double(index)) >= 1)
                    .opacity(min(max(clamped - Double(index) + 1, 0), 1))
            }
        }
    }

    private func visible(at position: Double) -> [Int] {
        let lower = Int(position)
        return backdrops.indices.filter { index in
            if index == lower || Double(index) < position + 1 && index > lower { return true }
            // Load the next video early so it is ready when the swipe starts.
            if index == lower + 1, case .video = backdrops[index].backdrop { return true }
            return false
        }
    }
}

private struct BackdropView: View {
    let item: BackdropLayers.Item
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
                item.color.opacity(dimming)
                // Keeps text and controls readable over any footage.
                LinearGradient(
                    stops: [.init(color: item.color.opacity(0), location: 0.3), .init(color: item.color.opacity(0.92), location: 0.72)],
                    startPoint: .top, endPoint: .bottom
                )
            }
        }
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
