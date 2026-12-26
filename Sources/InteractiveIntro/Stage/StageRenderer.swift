import SwiftUI

/// One stop of the stage: 0 is dust, 1 the logo, 2 the first step, and so on.
struct StageStop {
    var artwork: IntroArtwork?
    var detail = ArtworkLibrary.Detail.full
    /// `nil` spreads the particles across the screen.
    var rect: CGRect?
    var palette: IntroPalette
    var opacity: Double = 1
    /// Swap the particles for the sharp artwork at rest.
    var resolves = false
}

/// Draws the stage. Holds the little state that depends on time: finger pressure and artwork changes.
@MainActor
final class StageRenderer {
    private let style: IntroParticles
    private let field: ParticleField
    private var lastTime: TimeInterval?
    private var touch = SIMD2<Float>.zero
    private var pressure: Float = 0
    private var replacements: [Int: Replacement] = [:]

    private struct Replacement {
        var key: String?
        var current: ArtworkSample?
        var previous: [SIMD3<Float>]?
        var start: TimeInterval = -.infinity
    }

    init(style: IntroParticles, colorCount: Int) {
        self.style = style
        field = ParticleField(count: style.count, colorCount: colorCount)
    }

    struct Input {
        var stops: [StageStop]
        var library: ArtworkLibrary
        var position: Double
        /// 0 to 1 as the flow ends and the particles fly apart.
        var exit: Double
        var touch: CGPoint?
        var time: TimeInterval
        var reduceMotion: Bool
    }

    func draw(_ input: Input, in context: inout GraphicsContext, size: CGSize) {
        guard !input.stops.isEmpty else { return }
        let position = min(max(input.position, 0), Double(input.stops.count - 1))
        let lower = min(Int(position), max(0, input.stops.count - 2))
        let upper = min(lower + 1, input.stops.count - 1)
        let progress = position - Double(lower)
        let from = input.stops[lower], to = input.stops[upper]

        let screen = SIMD2(Float(size.width), Float(size.height))
        update(input, screen: screen)

        // How much of each sharp image shows. Reduce Motion replaces particles with a cross-fade.
        let sharpFrom = sharpness(of: from, at: lower, distance: progress, input)
        let sharpTo = sharpness(of: to, at: upper, distance: 1 - progress, input)
        drawArtwork(from, input, opacity: sharpFrom * (1 - input.exit), in: context)
        if upper != lower { drawArtwork(to, input, opacity: sharpTo * (1 - input.exit), in: context) }
        guard !input.reduceMotion else { return }

        let opacity = (from.opacity + (to.opacity - from.opacity) * progress) * (1 - max(sharpFrom, sharpTo)) * (1 - input.exit)
        guard opacity > 0.01 else { return }

        let start = pose(lower, from, input, screen: screen)
        let end = pose(upper, to, input, screen: screen)
        let environment = context.environment
        let colors = zip(from.palette.particleColors.padded(to: 3), to.palette.particleColors.padded(to: 3)).map {
            Color(Color.mixed($0, $1, by: progress, in: environment))
        }

        var paths = [Path](repeating: Path(), count: 3)
        let time = Float(input.time.truncatingRemainder(dividingBy: 3600))
        let exit = Float(input.exit)
        let sizeFactor = Float(style.size)

        for particle in field.particles {
            var (position, radius, direction, flight) = field.travel(
                particle, from: start, to: end, progress: Float(progress), screen: screen, motion: style.motion
            )
            radius *= sizeFactor

            switch style.arrangement {
            case .halftone:
                radius *= 1 + 0.24 * sin((position.x + position.y) * 0.022 - time * 1.9)
            case .mosaic:
                // Pixels keep their place and shimmer instead.
                radius *= 1 + 0.12 * sin(particle.phase + time * 2.2 * particle.speed)
            case .scattered:
                let sway = time * particle.speed
                position += SIMD2(sin(sway + particle.phase), cos(sway * 0.8 + particle.phase)) * 1.4
            }
            if pressure > 0.01 {
                (position, radius) = ParticleField.respond(
                    position, radius: radius, to: touch, as: style.touch, strength: pressure, reach: 120, time: time
                )
            }
            if exit > 0 {
                let away = position - screen / 2
                let length = max((away * away).sum().squareRoot(), 1)
                position += away / length * (exit * exit * screen.max() * 0.75 * particle.speed)
                direction = away
                flight = max(flight, exit)
            }

            let center = CGPoint(x: CGFloat(position.x), y: CGFloat(position.y))
            let extent = CGFloat(radius)
            switch style.shape {
            case .dot:
                paths[particle.colorIndex].addEllipse(in: CGRect(center: center, width: extent * 2, height: extent * 2))
            case .square:
                paths[particle.colorIndex].addRect(CGRect(center: center, width: extent * 1.8, height: extent * 1.8))
            case .streak:
                paths[particle.colorIndex].addStreak(at: position, radius: radius, direction: direction, flight: flight)
            case .ring:
                paths[particle.colorIndex].addEllipse(in: CGRect(center: center, width: extent * 2, height: extent * 2))
            case .diamond:
                paths[particle.colorIndex].addStar(at: center, points: 2, outer: extent * 1.35, inner: extent * 0.95)
            case .plus:
                paths[particle.colorIndex].addPlus(at: center, reach: extent * 1.3, thickness: extent * 0.42)
            case .spark:
                paths[particle.colorIndex].addStar(at: center, points: 4, outer: extent * 1.9, inner: extent * 0.62)
            case .bar:
                let level = abs(sin(position.x * 0.041 + time * 2.6 + particle.phase * 0.22))
                paths[particle.colorIndex].addRect(CGRect(center: center, width: extent * 1.1, height: extent * CGFloat(1.1 + 2.7 * level)))
            }
        }

        context.opacity = opacity
        for (path, color) in zip(paths, colors) where !path.isEmpty {
            if case .ring = style.shape {
                context.stroke(path, with: .color(color), lineWidth: 1.5)
            } else {
                context.fill(path, with: .color(color))
            }
        }
    }

    // MARK: Pieces

    private func sharpness(of stop: StageStop, at index: Int, distance: Double, _ input: Input) -> Double {
        guard stop.artwork != nil, stop.rect != nil, input.library[stop.artwork, stop.detail] != nil else { return 0 }
        if input.reduceMotion { return stop.opacity * max(0, 1 - distance) }
        guard stop.resolves else { return 0 }
        // Let the particles finish changing shape first.
        let settled = min(max((replacementProgress(index, input) - 0.85) / 0.15, 0), 1)
        return max(0, 1 - distance * 7) * settled
    }

    private func drawArtwork(_ stop: StageStop, _ input: Input, opacity: Double, in context: GraphicsContext) {
        guard opacity > 0.01, let rect = stop.rect, let sample = input.library[stop.artwork, stop.detail] else { return }
        let size = CGSize(width: rect.width * sample.aspect.width, height: rect.height * sample.aspect.height)
        let frame = CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height)
        var context = context
        context.opacity = opacity
        var image = context.resolve(Image(decorative: sample.image, scale: 1).renderingMode(sample.isMask ? .template : .original))
        if sample.isMask { image.shading = .color(stop.palette.particleColors[0]) }
        context.draw(image, in: frame)
    }

    private func pose(_ index: Int, _ stop: StageStop, _ input: Input, screen: SIMD2<Float>) -> ParticleField.Pose {
        guard let rect = stop.rect else {
            return ParticleField.Pose(sample: nil, center: screen / 2, scale: 1)
        }
        let replacement = replacements[index]
        return ParticleField.Pose(
            sample: replacement?.current,
            previous: replacement?.previous,
            replacement: Float(replacementProgress(index, input)),
            center: SIMD2(Float(rect.midX), Float(rect.midY)),
            scale: Float(rect.width)
        )
    }

    private func replacementProgress(_ index: Int, _ input: Input) -> Double {
        guard let replacement = replacements[index] else { return 1 }
        return min(max((input.time - replacement.start) / 0.9, 0), 1)
    }

    private func update(_ input: Input, screen: SIMD2<Float>) {
        let elapsed = Float(min(max(input.time - (lastTime ?? input.time), 0), 0.1))
        lastTime = input.time

        if style.respondsToTouch {
            if let point = input.touch { touch = SIMD2(Float(point.x), Float(point.y)) }
            let target: Float = input.touch == nil ? 0 : 1
            pressure += (target - pressure) * (1 - exp(-elapsed * (target > pressure ? 12 : 4)))
        }

        for (index, stop) in input.stops.enumerated() {
            // Keep the old shape until the new one has been sampled.
            let sample = input.library[stop.artwork, stop.detail]
            guard replacements[index]?.key != stop.artwork?.key, sample != nil || stop.artwork == nil else { continue }
            // Set off from wherever each particle is, which may be halfway through the last change.
            let pose = pose(index, stop, input, screen: screen)
            replacements[index] = Replacement(
                key: stop.artwork?.key,
                current: sample,
                previous: field.particles.map {
                    let (position, radius) = field.rest($0, in: pose, screen: screen, motion: style.motion)
                    return SIMD3(position.x, position.y, radius)
                },
                start: input.time
            )
        }
    }
}

private extension Path {
    mutating func addStreak(at position: SIMD2<Float>, radius: Float, direction: SIMD2<Float>, flight: Float) {
        // At rest every streak leans the same way. In flight it turns to follow its path.
        let rest = SIMD2<Float>(0.94, -0.342)
        let length = (direction * direction).sum().squareRoot()
        var heading = length > 1 ? rest * (1 - flight) + direction / length * flight : rest
        let size = (heading * heading).sum().squareRoot()
        heading = size > 0.05 ? heading / size : rest
        let along = heading * radius * (1.7 + flight * 5)
        let across = SIMD2(-heading.y, heading.x) * radius * 0.55
        addLines([position - along - across, position + along - across, position + along + across, position - along + across]
            .map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) })
        closeSubpath()
    }
}

private extension Path {
    /// With two points this is a diamond.
    mutating func addStar(at center: CGPoint, points: Int, outer: CGFloat, inner: CGFloat) {
        let count = points * 2
        addLines((0..<count).map { index in
            let angle = CGFloat(index) / CGFloat(count) * 2 * .pi - .pi / 2
            let radius = index % 2 == 0 ? outer : inner
            return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        })
        closeSubpath()
    }

    mutating func addPlus(at center: CGPoint, reach: CGFloat, thickness: CGFloat) {
        let (x, y, r, t) = (center.x, center.y, reach, thickness)
        addLines([
            CGPoint(x: x - t, y: y - r), CGPoint(x: x + t, y: y - r), CGPoint(x: x + t, y: y - t), CGPoint(x: x + r, y: y - t),
            CGPoint(x: x + r, y: y + t), CGPoint(x: x + t, y: y + t), CGPoint(x: x + t, y: y + r), CGPoint(x: x - t, y: y + r),
            CGPoint(x: x - t, y: y + t), CGPoint(x: x - r, y: y + t), CGPoint(x: x - r, y: y - t), CGPoint(x: x - t, y: y - t)
        ])
        closeSubpath()
    }
}

private extension CGRect {
    init(center: CGPoint, width: CGFloat, height: CGFloat) {
        self.init(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
    }
}

private extension [Color] {
    func padded(to count: Int) -> [Color] { self + Array(repeating: self[self.count - 1], count: Swift.max(0, count - self.count)) }
}

extension Color {
    /// `Color.mix` needs iOS 18.
    static func mixed(_ first: Color, _ second: Color, by amount: Double, in environment: EnvironmentValues) -> Color.Resolved {
        let a = first.resolve(in: environment), b = second.resolve(in: environment)
        let t = Float(amount)
        return Color.Resolved(
            red: a.red + (b.red - a.red) * t, green: a.green + (b.green - a.green) * t,
            blue: a.blue + (b.blue - a.blue) * t, opacity: a.opacity + (b.opacity - a.opacity) * t
        )
    }
}
