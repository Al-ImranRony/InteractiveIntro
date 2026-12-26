import Observation
import SwiftUI

/// Draws each artwork once and keeps its sample.
@MainActor
@Observable
final class ArtworkLibrary {
    enum Detail: Hashable {
        case full
        /// Fewer, larger particles, so small artwork keeps its texture.
        case compact
    }

    private struct Key: Hashable {
        var artwork: String
        var detail: Detail
    }

    private var samples: [Key: ArtworkSample] = [:]
    @ObservationIgnored private var pending: [Key: Task<ArtworkSample?, Never>] = [:]
    @ObservationIgnored private let particles: IntroParticles
    @ObservationIgnored private let glyph: Font

    init(theme: IntroTheme) {
        particles = theme.particles
        glyph = theme.typography.glyph
    }

    /// Changes whenever artwork arrives.
    var count: Int { samples.count }

    subscript(_ artwork: IntroArtwork?, detail: Detail) -> ArtworkSample? {
        artwork.flatMap { samples[Key(artwork: $0.key, detail: detail)] }
    }

    /// - Parameter scale: Pixels per point of the sharp copy. Artwork that comes in many versions can do with fewer.
    func load(_ artwork: IntroArtwork, _ detail: Detail, scale: CGFloat = 3) async {
        let key = Key(artwork: artwork.key, detail: detail)
        guard samples[key] == nil else { return }
        let count = detail == .full ? particles.count : max(particles.count / 3, 100)
        let task = pending[key] ?? Task { [particles] in
            guard let image = render(artwork, scale: scale) else { return nil }
            let prefersMask = artwork.prefersMask
            return await Task.detached(priority: .userInitiated) {
                ArtworkSampler.sample(image, count: count, arrangement: particles.arrangement, prefersMask: prefersMask)
            }.value
        }
        pending[key] = task
        if let sample = await task.value { samples[key] = sample }
        pending[key] = nil
    }

    private func render(_ artwork: IntroArtwork, scale: CGFloat) -> CGImage? {
        let renderer = ImageRenderer(content: drawing(of: artwork))
        renderer.scale = scale
        return renderer.cgImage
    }

    @ViewBuilder
    private func drawing(of artwork: IntroArtwork) -> some View {
        switch artwork.source {
        case .symbol(let name, let weight):
            Image(systemName: name).font(.system(size: 240, weight: weight)).foregroundStyle(.black)
        case .image(let name, let bundle, _):
            Image(name, bundle: bundle).resizable().scaledToFit().frame(width: 300, height: 300)
        case .text(let text):
            Text(verbatim: text).font(glyph).foregroundStyle(.black).fixedSize()
        case .view(let content):
            content()
        }
    }
}

private extension IntroArtwork {
    var prefersMask: Bool {
        switch source {
        case .symbol, .text: true
        case .image(_, _, let tinted): tinted
        case .view: false
        }
    }
}

extension IntroStep {
    var detail: ArtworkLibrary.Detail { placement == .compact ? .compact : .full }
}
