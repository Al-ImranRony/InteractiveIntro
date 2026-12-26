import SwiftUI

/// Draws a collage at one moment of its scene.
struct CollageView: View {
    let collage: IntroCollage
    let context: IntroSceneContext
    /// The finished shape, or `nil` for a collage people put together themselves.
    let shape: IntroCollage.Shape?

    @State private var isResting = false
    @State private var stage: CollageStage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    init(collage: IntroCollage, context: IntroSceneContext, shape: IntroCollage.Shape?) {
        self.collage = collage
        self.context = context
        self.shape = shape
        _stage = State(initialValue: CollageStage(collage: collage))
    }

    var body: some View {
        let now = CollageStage.Moment(
            input: input, progress: context.progress, lastStep: context.lastStep, page: collage.page, shape: shape,
            isRightToLeft: layoutDirection == .rightToLeft
        )
        let _ = stage.moment = now
        CollageCanvas(
            stage: stage, theme: context.theme, isLoose: isLoose, isPaused: isResting || context.isPaused || reduceMotion,
            still: reduceMotion ? now : nil, photoCount: collage.photos.count, isResting: $isResting
        )
        .equatable()
        .onChange(of: now) { isResting = false }
        .onChange(of: collage.photos.count) { isResting = false }
        .onChange(of: context.isPaused) { isResting = false }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Drifting by themselves, which looks the same at 30 frames a second.
    private var isLoose: Bool { shape == nil && !collage.isGathered && collage.finger == nil && context.progress == 0 }

    private var input: CollageMotion.Input {
        var input = CollageMotion.Input(area: context.area, layout: collage.layout, reduceMotion: reduceMotion)
        if let shape {
            // Their photos set off once the page is mostly there.
            input.gather = context.progress > -0.35 ? 1 : 0
            input.shape = shape
        } else {
            input.cut = min(max(context.progress, 0), 1)
            // Turning the page without gathering first still ends in a collage.
            input.gather = collage.isGathered ? 1 : max(collage.pull, min(input.cut * 3, 1))
            input.finger = collage.finger.map { CGPoint(x: $0.x + context.area.minX, y: $0.y + context.area.minY) }
        }
        return input
    }
}

/// What the canvas draws next. Not observed: the canvas has its own clock and looks here on every frame.
@MainActor
final class CollageStage {
    struct Moment: Equatable {
        var input: CollageMotion.Input
        var progress: Double
        var lastStep: Int
        var page: Double
        var shape: IntroCollage.Shape?
        var isRightToLeft: Bool
    }

    let collage: IntroCollage
    var moment: Moment?
    var last: Double?
    var hasStarted = false
    /// How far a finished carousel has cut itself apart, 0 to 1.
    var cut = 0.0

    init(collage: IntroCollage) { self.collage = collage }
}

/// Redraws with time only. A page turn changes the moment on every frame as well, and drawing for both
/// would draw everything twice.
private struct CollageCanvas: View, Equatable {
    let stage: CollageStage
    let theme: IntroTheme
    let isLoose: Bool
    let isPaused: Bool
    /// Set with Reduce Motion, where no clock runs and every change has to redraw.
    let still: CollageStage.Moment?
    let photoCount: Int
    @Binding var isResting: Bool

    nonisolated static func == (one: Self, other: Self) -> Bool {
        one.stage === other.stage && one.isLoose == other.isLoose && one.isPaused == other.isPaused
            && one.still == other.still && one.photoCount == other.photoCount
    }

    private var collage: IntroCollage { stage.collage }

    var body: some View {
        TimelineView(.animation(minimumInterval: isLoose ? 1 / 30 : nil, paused: isPaused)) { timeline in
            Canvas { canvas, _ in
                if let moment = stage.moment { draw(moment, at: timeline.date.timeIntervalSinceReferenceDate, in: &canvas) }
            }
        }
    }

    private func draw(_ moment: CollageStage.Moment, at time: Double, in canvas: inout GraphicsContext) {
        var input = moment.input
        guard let motion = collage.motion, input.area.width > 0 else { return }
        guard moment.progress > -1 else {
            if moment.progress == -1 { warmUp(input.area, in: canvas) }
            return
        }
        if !stage.hasStarted {
            stage.hasStarted = true
            motion.start(in: input.area)
        }
        let elapsed = min(max(time - (stage.last ?? time), 0), 1.0 / 20)
        stage.last = time
        if moment.shape == .carousel {
            // Their photos land as a collage first, then come apart into posts.
            if input.reduceMotion { stage.cut = 1 } else if motion.landed == collage.photos.count { stage.cut = min(stage.cut + elapsed / 1.1, 1) }
            input.cut = CollageLayout.ease(stage.cut)
        }
        motion.advance(by: elapsed, input)
        report(motion, isDone: moment.shape != .carousel || stage.cut == 1)

        let arriving = min(max(moment.progress + 1, 0), 1)
        let leaving = min(max(moment.progress - Double(moment.lastStep), 0), 1)
        canvas.opacity = input.reduceMotion ? (1 - leaving) * arriving : CollageLayout.ease(arriving * 1.6) * (1 - leaving)
        if !input.reduceMotion, leaving > 0 {
            // Goes with the page it belongs to.
            canvas.translateBy(x: (moment.isRightToLeft ? 1 : -1) * leaving * input.area.width, y: 0)
        }

        let zoom = CollageLayout.zoom(input.cut), layout = CollageLayout(area: input.area)
        if zoom <= 0 {
            let scale = 1 + motion.bump * 0.25
            canvas.translateBy(x: layout.middle.x, y: layout.middle.y)
            canvas.scaleBy(x: scale, y: scale)
            canvas.translateBy(x: -layout.middle.x, y: -layout.middle.y)
            drawTiles(motion.tiles, in: canvas)
        } else {
            drawPosts(motion.tiles, layout, zoom: zoom, page: min(max(moment.page, 0), 2), in: canvas)
        }
    }

    /// Sends the photos to the GPU ahead of time. The first use of a photo is the expensive one.
    private func warmUp(_ area: CGRect, in canvas: GraphicsContext) {
        var canvas = canvas
        canvas.opacity = 0.004
        for photo in collage.photos {
            canvas.draw(photo.image, in: CGRect(x: area.midX - 100, y: area.midY - 100, width: 200, height: 200 / photo.aspect))
        }
    }

    /// State may not change while drawing, so this waits for the frame to end.
    private func report(_ motion: CollageMotion, isDone: Bool) {
        guard motion.landed != collage.landed || (motion.isSettled && isDone && !isResting) else { return }
        Task { @MainActor in
            if collage.landed != motion.landed { collage.landed = motion.landed }
            if motion.isSettled, isDone { isResting = true }
        }
    }

    /// The same strip three times, each seen through its own post.
    private func drawPosts(_ tiles: [CollageMotion.Tile], _ layout: CollageLayout, zoom: Double, page: Double, in canvas: GraphicsContext) {
        let strip = layout.post(0, zoom: 0, page: 0)
        let first = layout.post(0, zoom: zoom, page: page), scale = first.width / strip.width
        for index in 0..<3 {
            let frame = layout.post(index, zoom: zoom, page: page)
            guard frame.maxX > -40, frame.minX < layout.area.maxX + 40 else { continue }
            var part = canvas
            part.clip(to: Path(roundedRect: frame, cornerRadius: 22 * zoom, style: .continuous))
            part.translateBy(x: frame.minX - CGFloat(index) * first.width, y: frame.minY)
            part.scaleBy(x: scale, y: scale)
            part.translateBy(x: -strip.minX, y: -strip.minY)
            drawTiles(tiles, in: part)
        }
        // A bright line where each cut opens.
        let glow = max(0, 1 - abs(zoom - 0.06) / 0.16)
        for index in 1..<3 where glow > 0 {
            let left = layout.post(index - 1, zoom: zoom, page: page), right = layout.post(index, zoom: zoom, page: page)
            let line = CGRect(x: (left.maxX + right.minX) / 2 - 1, y: left.minY - 14, width: 2, height: left.height + 28)
            canvas.fill(Path(line), with: .color(theme.palette.accent.opacity(glow)))
        }
        for index in 0..<3 {
            let near = max(0, 1 - abs(page - Double(index)))
            let dot = CGRect(x: layout.middle.x + CGFloat(index - 1) * 18 - 3.5 - near * 3, y: first.maxY + 14, width: 7 + near * 6, height: 7)
            canvas.fill(Path(roundedRect: dot, cornerRadius: 3.5), with: .color(theme.palette.ink.opacity((0.3 + 0.6 * near) * zoom)))
        }
    }

    private func drawTiles(_ tiles: [CollageMotion.Tile], in canvas: GraphicsContext) {
        for (tile, photo) in zip(tiles, collage.photos) {
            var part = canvas
            part.translateBy(x: tile.center.x, y: tile.center.y)
            if abs(tile.angle) > 0.01 { part.rotate(by: .degrees(tile.angle)) }
            let box = CGRect(x: -tile.size.width / 2, y: -tile.size.height / 2, width: max(tile.size.width, 5), height: max(tile.size.height, 5))
                .insetBy(dx: 2, dy: 2)
            let lift = min(abs(tile.angle) / 8, 1)
            if lift > 0.02 {
                let shadow = box.offsetBy(dx: 0, dy: 6 * lift).insetBy(dx: -1, dy: -1)
                part.fill(Path(roundedRect: shadow, cornerRadius: 13, style: .continuous), with: .color(.black.opacity(0.22 * lift)))
            }
            part.clip(to: Path(roundedRect: box, cornerRadius: 12, style: .continuous))
            let fill = max(box.width / photo.aspect, box.height)
            part.draw(photo.image, in: CGRect(x: -fill * photo.aspect / 2, y: -fill / 2, width: fill * photo.aspect, height: fill))
        }
    }
}
