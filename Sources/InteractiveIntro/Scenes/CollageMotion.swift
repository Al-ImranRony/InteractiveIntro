import CoreGraphics
import Foundation

/// Moves a collage's photos. Every photo has its own weight and follows its place on springs, so any
/// change can be interrupted by another.
@MainActor
final class CollageMotion {
    struct Input: Equatable {
        var area: CGRect
        /// 0 is loose photos, 1 the finished collage.
        var gather = 0.0
        /// 0 is the collage, 1 three posts.
        var cut = 0.0
        var layout = 0
        var shape = IntroCollage.Shape.square
        var finger: CGPoint?
        var reduceMotion = false
    }

    struct Tile {
        var center = CGPoint.zero, size = CGSize(width: 4, height: 4), angle: CGFloat = 0
        fileprivate var speed = CGVector.zero, growth = CGVector.zero, spin: CGFloat = 0
    }

    private(set) var tiles: [Tile]
    /// Photos that have reached their place.
    private(set) var landed = 0
    /// True once nothing would change in the next frame.
    private(set) var isSettled = false
    /// A bounce of the whole collage, around 0.
    private(set) var bump = 0.0
    private var bumpSpeed = 0.0
    private var time = 0.0

    /// Spots as fractions of the area, and widths as fractions of its width.
    private static let loose: [(x: Double, y: Double, width: Double, angle: Double)] = [
        (0.25, 0.27, 0.38, -9), (0.75, 0.18, 0.30, 8), (0.80, 0.58, 0.32, -6), (0.18, 0.70, 0.29, 11), (0.53, 0.74, 0.28, 5), (0.51, 0.40, 0.25, -14)
    ]

    init(count: Int) { tiles = Array(repeating: Tile(), count: min(count, CollageLayout.maximumCount)) }

    func bounce() { bumpSpeed = 3; isSettled = false }

    func advance(by elapsed: Double, _ input: Input) {
        if input.reduceMotion {
            place(input)
            return
        }
        // Small steps, so the springs behave the same at 60 and 120 Hz. A long stall counts as a short one.
        let elapsed = min(max(elapsed, 0), 1.0 / 20)
        let steps = max(Int((elapsed * 240).rounded()), 1)
        var isStill = input.gather == 1 && input.finger == nil
        for _ in 0..<steps { isStill = step(elapsed / Double(steps), input) && isStill }
        isSettled = isStill
    }

    private func place(_ input: Input) {
        let layout = CollageLayout(area: input.area)
        for index in tiles.indices {
            let slot = layout.slot(index, of: tiles.count, layout: input.layout, shape: input.shape, cut: input.cut)
            tiles[index] = Tile(center: CGPoint(x: slot.midX, y: slot.midY), size: slot.size)
        }
        landed = tiles.count
        bump = 0
        isSettled = true
    }

    /// Returns whether everything has come to rest.
    private func step(_ dt: Double, _ input: Input) -> Bool {
        time += dt
        bumpSpeed += (-bump * 240 - bumpSpeed * 16) * dt
        bump += bumpSpeed * dt
        var isStill = abs(bump) < 0.001 && abs(bumpSpeed) < 0.01
        var arrived = 0
        let layout = CollageLayout(area: input.area), area = input.area

        for index in tiles.indices {
            // Photos leave one after another, so a slow drag brings them in one by one.
            let mine = CollageLayout.ease(input.gather * 1.9 - Double(index) * 0.18)
            if mine > 0.97 { arrived += 1 }
            let slot = layout.slot(index, of: tiles.count, layout: input.layout, shape: input.shape, cut: input.cut)
            var target = CGPoint(x: slot.midX, y: slot.midY), size = slot.size, angle = 0.0
            if mine < 1 {
                let spot = Self.loose[index], phase = time * 0.7 + Double(index) * 1.7
                var place = CGPoint(x: area.minX + spot.x * area.width + sin(phase) * 7, y: area.minY + spot.y * area.height + cos(phase * 0.8) * 9)
                // Loose photos lean toward the finger, or now and then toward each other as a hint.
                let pull = input.finger == nil ? (input.gather == 0 ? pow(max(sin(time * 1.5), 0), 6) * 0.07 : 0) : 0.1 + 0.25 * input.gather
                let magnet = input.finger ?? layout.middle
                place.x += (magnet.x - place.x) * pull
                place.y += (magnet.y - place.y) * pull
                let width = spot.width * min(area.width, area.height * 1.2)
                target = CGPoint(x: place.x + (target.x - place.x) * mine, y: place.y + (target.y - place.y) * mine)
                size = CGSize(width: width + (size.width - width) * mine, height: width * 1.2 + (size.height - width * 1.2) * mine)
                angle = (spot.angle + sin(phase * 0.9) * 2) * (1 - mine)
            }

            // While a swipe cuts the collage the photos hold tight. Otherwise each has its own weight.
            let isCutting = input.cut > 0.001
            let stiffness = (isCutting ? 900.0 : 170) - Double(index) * (isCutting ? 0 : 9)
            let damping = 2 * stiffness.squareRoot() * (isCutting ? 1 : 0.68)
            func follow(_ value: inout CGFloat, _ speed: inout CGFloat, _ target: CGFloat) {
                speed += ((target - value) * stiffness - speed * damping) * dt
                value += speed * dt
                if abs(target - value) > 0.05 || abs(speed) > 0.5 { isStill = false }
            }
            var tile = tiles[index]
            follow(&tile.center.x, &tile.speed.dx, target.x)
            follow(&tile.center.y, &tile.speed.dy, target.y)
            follow(&tile.size.width, &tile.growth.dx, size.width)
            follow(&tile.size.height, &tile.growth.dy, size.height)
            follow(&tile.angle, &tile.spin, angle)
            tiles[index] = tile
        }
        if arrived == tiles.count, landed < arrived { bumpSpeed = 3.2; isStill = false }
        landed = arrived
        return isStill
    }

    /// Starts every photo in the middle, where the logo's particles have just come apart.
    func start(in area: CGRect) {
        for index in tiles.indices { tiles[index].center = CGPoint(x: area.midX, y: area.midY) }
    }
}
