import SwiftUI

/// A canvas that redraws with time, for slow backdrops.
private struct PatternCanvas: View {
    /// Slow patterns look the same at 30 frames a second and leave more time for the particles.
    var isSlow = true
    let isPaused: Bool
    let draw: (inout GraphicsContext, CGSize, Double) -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: isSlow ? 1 / 30 : nil, paused: isPaused)) { timeline in
            Canvas { context, size in
                draw(&context, size, timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 36_000))
            }
        }
    }
}

/// The same value for the same numbers, from 0 to 1.
private func scatter(_ x: Int, _ y: Int = 0) -> Double {
    let value = sin(Double(x) * 127.1 + Double(y) * 311.7) * 43_758.5453
    return value - value.rounded(.down)
}

private func positiveRemainder(_ value: Double, _ divisor: Double) -> Double {
    let remainder = value.truncatingRemainder(dividingBy: divisor)
    return remainder < 0 ? remainder + divisor : remainder
}

struct GridPattern: View {
    let color: Color
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isPaused: isPaused) { context, size, time in
            let cell = 34.0
            let shift = position * cell * 1.5
            let firstColumn = Int((shift / cell).rounded(.down))
            let columns = Int(size.width / cell) + 2, rows = Int(size.height / cell) + 2

            var lines = Path(), cells = [Path](repeating: Path(), count: 4)
            for column in 0..<columns {
                let x = Double(firstColumn + column) * cell - shift
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
                for row in 0..<rows {
                    let seed = scatter(firstColumn + column, row)
                    let glow = sin(time * (0.35 + seed * 0.4) + seed * 60)
                    guard glow > 0.9 else { continue }
                    cells[min(Int((glow - 0.9) * 40), 3)].addRect(CGRect(x: x, y: Double(row) * cell, width: cell, height: cell))
                }
            }
            for row in 0..<rows {
                lines.move(to: CGPoint(x: 0, y: Double(row) * cell))
                lines.addLine(to: CGPoint(x: size.width, y: Double(row) * cell))
            }
            for (index, path) in cells.enumerated() { context.fill(path, with: .color(color.opacity(0.16 * Double(index + 1)))) }
            context.stroke(lines, with: .color(color), lineWidth: 1)
        }
    }
}

struct ContourPattern: View {
    let color: Color
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isPaused: isPaused) { context, size, time in
            let reach = max(size.width, size.height)
            let peaks = [
                (CGPoint(x: size.width * 0.78 - position * 26, y: size.height * 0.2), 0.0),
                (CGPoint(x: size.width * 0.12 - position * 14, y: size.height * 0.86), 2.4)
            ]
            var lines = Path()
            for (peak, phase) in peaks {
                for ring in 1...11 {
                    let radius = Double(ring) * reach * 0.043
                    let ripple = Double(ring) * 0.22 - phase - time * 0.16
                    let points = (0..<56).map { (step: Int) -> CGPoint in
                        let angle = Double(step) / 56 * 2 * .pi
                        let wobble = 1 + 0.17 * sin(angle * 2 + phase + time * 0.11) + 0.09 * sin(angle * 5 + ripple)
                        return CGPoint(x: peak.x + cos(angle) * radius * wobble, y: peak.y + sin(angle) * radius * wobble)
                    }
                    lines.addLines(points)
                    lines.closeSubpath()
                }
            }
            context.stroke(lines, with: .color(color), lineWidth: 1.2)
        }
    }
}

struct WavePattern: View {
    let color: Color
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isPaused: isPaused) { context, size, time in
            var lines = Path()
            let count = 22
            for index in 0..<count {
                let line = Double(index)
                let middle = size.height * (line + 0.5) / Double(count)
                let swell = 10 + 16 * abs(sin(line * 0.42 + time * 0.3))
                let slow = line * 0.35 + time * 0.8 + position * 0.9
                let fast = line * 0.6 + time * 0.55
                let points = stride(from: -8.0, through: size.width + 8, by: 8).map { (x: Double) -> CGPoint in
                    let height = sin(x * 0.012 + slow) + 0.45 * sin(x * 0.029 - fast)
                    return CGPoint(x: x, y: middle + height * swell)
                }
                lines.addLines(points)
            }
            context.stroke(lines, with: .color(color), lineWidth: 1.3)
        }
    }
}

struct RayPattern: View {
    let color: Color
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isSlow: false, isPaused: isPaused) { context, size, time in
            let center = CGPoint(x: size.width / 2, y: size.height * 0.36)
            let reach = size.width + size.height
            let count = 14
            var rays = Path()
            for index in 0..<count {
                let start = (Double(index) / Double(count)) * 2 * .pi + time * 0.07 + position * 0.32
                let end = start + .pi / Double(count)
                rays.addLines([
                    center,
                    CGPoint(x: center.x + cos(start) * reach, y: center.y + sin(start) * reach),
                    CGPoint(x: center.x + cos(end) * reach, y: center.y + sin(end) * reach)
                ])
                rays.closeSubpath()
            }
            context.fill(rays, with: .color(color))
        }
    }
}

struct BubblePattern: View {
    let colors: [Color]
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isSlow: false, isPaused: isPaused) { context, size, time in
            guard !colors.isEmpty else { return }
            let unit = min(size.width, size.height)
            for index in 0..<11 {
                let seed = scatter(index, 3), depth = scatter(index, 7)
                let radius = unit * (0.07 + 0.2 * depth)
                let travel = size.height + radius * 2
                let y = travel - positiveRemainder(time * (7 + 13 * depth) + seed * travel, travel) - radius
                let sway = sin(time * 0.35 + seed * 9) * 16
                let drift = scatter(index, 11) * size.width - position * 60 * (0.4 + depth) + sway
                let x = positiveRemainder(drift + radius, size.width + radius * 2) - radius
                context.fill(
                    Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(colors[index % colors.count])
                )
            }
        }
    }
}

/// Little abstract pictures, a sun and two hills in different light, on tilted reels that run past each other.
struct WallPattern: View {
    let colors: [Color]
    let background: Color
    let position: Double
    let isPaused: Bool

    var body: some View {
        PatternCanvas(isSlow: false, isPaused: isPaused) { context, size, time in
            guard !colors.isEmpty else { return }
            let gap = 12.0
            let width = min(max(size.width * 0.4, 130), 230), height = width * 1.62
            let pitch = height + gap
            // Turned around the middle, so it has to be larger than the screen to cover the corners.
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .degrees(-11))
            let reachX = size.width * 0.5 + size.height * 0.2, reachY = size.height * 0.5 + size.width * 0.2
            let columns = Int((reachX / (width + gap)).rounded(.up))

            for column in -columns...columns {
                let direction: Double = column.isMultiple(of: 2) ? 1 : -1
                let travel = time * (16 + 5 * scatter(column, 1)) * direction + position * 90 * direction + scatter(column, 2) * pitch
                let first = Int(((travel - reachY) / pitch).rounded(.down)), last = Int(((travel + reachY) / pitch).rounded(.up))
                for row in first...last {
                    let tile = CGRect(x: Double(column) * (width + gap) - width / 2, y: Double(row) * pitch - travel, width: width, height: height)
                    guard tile.maxY > -reachY, tile.minY < reachY else { continue }
                    draw(tile, seed: (column, row), in: context)
                }
            }
        }
    }

    private func draw(_ tile: CGRect, seed: (Int, Int), in context: GraphicsContext) {
        let pick = Int(scatter(seed.0, seed.1) * 997)
        let sky = colors[pick % colors.count], land = colors[(pick / 7 + 1 + pick % colors.count) % colors.count]
        let shape = Path(roundedRect: tile, cornerRadius: 20, style: .continuous)
        context.fill(shape, with: .linearGradient(
            Gradient(colors: [sky, sky.opacity(0.35)]), startPoint: CGPoint(x: tile.midX, y: tile.minY), endPoint: CGPoint(x: tile.midX, y: tile.maxY)
        ))

        var scene = context
        scene.clip(to: shape)
        let (w, h) = (tile.width, tile.height)
        let sunSize = w * (0.28 + 0.3 * scatter(pick, 5))
        let sun = CGPoint(x: tile.minX + w * (0.25 + 0.5 * scatter(pick, 6)), y: tile.minY + h * (0.24 + 0.2 * scatter(pick, 8)))
        scene.fill(Path(ellipseIn: CGRect(x: sun.x - sunSize / 2, y: sun.y - sunSize / 2, width: sunSize, height: sunSize)), with: .color(land))

        let crest = tile.minY + h * (0.52 + 0.14 * scatter(pick, 9)), lean = h * 0.16 * (scatter(pick, 10) - 0.5)
        var hill = Path()
        hill.move(to: CGPoint(x: tile.minX, y: crest + lean))
        hill.addCurve(
            to: CGPoint(x: tile.maxX, y: crest - lean),
            control1: CGPoint(x: tile.minX + w * 0.35, y: crest - h * 0.16), control2: CGPoint(x: tile.minX + w * 0.6, y: crest + h * 0.16)
        )
        hill.addLine(to: CGPoint(x: tile.maxX, y: tile.maxY))
        hill.addLine(to: CGPoint(x: tile.minX, y: tile.maxY))
        hill.closeSubpath()
        scene.fill(hill, with: .color(background.opacity(0.55)))
        scene.fill(hill.offsetBy(dx: 0, dy: h * 0.15), with: .color(background.opacity(0.6)))
    }
}
