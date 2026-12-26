import ImageIO
import SwiftUI

/// Photos that people pull together into a collage, then cut into a carousel by swiping.
///
/// ```swift
/// let samples = IntroCollage { await IntroCollage.thumbnails(of: sampleURLs) }
///
/// steps: [
///     samples.arrange("grid", title: "Layouts that fit"),
///     samples.carousel("carousel", title: "Carousels that swipe")
/// ]
/// ```
@MainActor
@Observable
public final class IntroCollage {
    public enum Shape: Sendable { case square, tall, carousel }

    struct Photo {
        let image: Image
        let aspect: CGFloat
    }

    private(set) var photos: [Photo] = []
    private(set) var isGathered = false
    /// 0 to 1 while a finger pulls loose photos together.
    private(set) var pull = 0.0
    private(set) var layout = 0
    /// The post in view, from 0 to 2.
    var page = 0.0
    var finger: CGPoint?
    var landed = 0

    @ObservationIgnored var motion: CollageMotion?
    @ObservationIgnored private let source: @MainActor @Sendable () async -> [CGImage]
    @ObservationIgnored private var loading: Task<Void, Never>?
    private nonisolated let id = UUID().uuidString

    /// - Parameter photos: Up to six are used. Give small, decoded ones, about 720 pixels long: `thumbnails(of:)` makes them from files.
    public nonisolated init(photos: @escaping @MainActor @Sendable () async -> [CGImage]) { source = photos }

    public var isEmpty: Bool { photos.isEmpty }

    /// Loads the photos once. Steps that show samples do this by themselves behind the splash. Call it
    /// for a person's own photos after they allow access.
    public func load() async {
        let task = loading ?? Task {
            let images = await source().prefix(CollageLayout.maximumCount)
            motion = CollageMotion(count: images.count)
            photos = images.map { Photo(image: Image(decorative: $0, scale: 1), aspect: CGFloat($0.width) / CGFloat(max($0.height, 1))) }
        }
        loading = task
        await task.value
        // Nothing yet, perhaps because access was missing. Let a later call try again.
        if photos.isEmpty { loading = nil }
    }

    // MARK: Changing

    func pulled(by distance: Double) { if !isGathered { pull = min(max(distance / 260, 0), 1) } }

    func released() {
        finger = nil
        if pull > 0.3 { isGathered = true }
        pull = 0
    }

    /// Returns whether there was anything to gather.
    func gather() -> Bool {
        guard !isGathered, !photos.isEmpty else { return false }
        isGathered = true
        return true
    }

    func nextLayout() {
        layout += 1
        motion?.bounce()
    }

    // MARK: Steps

    /// Loose photos that a drag, or the main button, pulls into a collage. A tap shows another layout.
    public nonisolated func arrange(
        _ id: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        dragHint: LocalizedStringResource = "Drag to pull them together",
        tapHint: LocalizedStringResource = "Tap for another layout",
        description: LocalizedStringResource = "Photos arranged in a collage"
    ) -> IntroStep {
        .scene(id, playScene, title: title, message: message,
               isHeld: { !self.isGathered && !self.photos.isEmpty }, proceed: { self.gather() }) { context in
            ArrangeControls(collage: self, context: context, dragHint: dragHint, tapHint: tapHint, description: description)
        }
    }

    /// The same collage cut into three posts. Put it right after `arrange`, so the swipe between them makes the cut.
    public nonisolated func carousel(
        _ id: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        description: LocalizedStringResource = "The collage cut into three posts"
    ) -> IntroStep {
        .scene(id, playScene, title: title, message: message) { _ in PostControls(collage: self, description: description) }
    }

    /// Photos that fly into a finished layout by themselves. Meant for the person's own, after `load()`.
    public nonisolated func yours(
        _ id: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        description: LocalizedStringResource = "Your photos in a finished layout",
        shape: @escaping @MainActor @Sendable (IntroResult) -> Shape
    ) -> IntroStep {
        let scene = IntroScene(id: self.id + ".yours") { CollageView(collage: self, context: $0, shape: shape($0.answers)) }
        return .scene(id, scene, title: title, message: message) { context in
            YoursControls(collage: self, isCarousel: { shape(context.answers) == .carousel }, description: description)
        }
    }

    private nonisolated var playScene: IntroScene {
        IntroScene(id: id, prepare: { await self.load() }) { CollageView(collage: self, context: $0, shape: nil) }
    }

    // MARK: Files

    /// Small, ready-to-draw copies of image files, made off the main thread.
    public nonisolated static func thumbnails(of files: [URL], longestSide: Int = 720) async -> [CGImage] {
        struct Images: @unchecked Sendable { let all: [CGImage] } // CGImage is immutable.
        return await Task.detached(priority: .userInitiated) {
            Images(all: files.compactMap { file in
                guard let source = CGImageSourceCreateWithURL(file as CFURL, nil) else { return nil }
                return CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceShouldCacheImmediately: true,
                    kCGImageSourceThumbnailMaxPixelSize: longestSide
                ] as CFDictionary)
            })
        }.value.all
    }
}
