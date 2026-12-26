import Foundation

/// The math that moves particles. Every position is a function of its inputs, so the stage can be
/// scrubbed in either direction by a finger.
struct ParticleField {
    struct Particle {
        var index: Int
        /// Position among all particles, 0 to 1. Picks the matching point in any shape.
        var order: Float
        /// When this particle sets off during a morph, 0 to 1.
        var delay: Float
        var phase: Float
        var speed: Float
        /// Sideways bend of the path, -1 to 1.
        var bend: Float
        /// Position in the resting cloud, -0.5 to 0.5 across the screen.
        var cloud: SIMD2<Float>
        var colorIndex: Int
    }

    /// What the particles form at one stage position.
    struct Pose {
        var sample: ArtworkSample?
        /// Where every particle was (x, y and radius) when an answer began to change the artwork in place.
        var previous: [SIMD3<Float>]?
        var replacement: Float = 1
        var center: SIMD2<Float>
        /// Points per normalized unit.
        var scale: Float
    }

    let particles: [Particle]

    init(count: Int, colorCount: Int) {
        var random = SeededRandom(seed: 42)
        var cloud = (0..<count).map { _ in SIMD2(random.next(in: -0.5...0.5), random.next(in: -0.5...0.5)) }
        cloud.sort { ArtworkSampler.flowKey($0) < ArtworkSampler.flowKey($1) }
        particles = cloud.enumerated().map { index, position in
            let order = Float(index) / Float(count)
            let pick = random.next(in: 0...1)
            return Particle(
                index: index,
                order: order,
                delay: min(1, order * 0.55 + random.next(in: 0...0.45)),
                phase: random.next(in: 0...(2 * .pi)),
                speed: random.next(in: 0.6...1.4),
                bend: random.next(in: -1...1),
                cloud: position * 1.1,
                colorIndex: colorCount == 1 ? 0 : colorCount == 2 ? (pick < 0.78 ? 0 : 1) : (pick < 0.62 ? 0 : pick < 0.88 ? 1 : 2)
            )
        }
    }

    static func ease(_ value: Float) -> Float {
        let t = min(max(value, 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// A particle's own progress through a morph that is `progress` complete overall.
    static func progress(_ progress: Float, delay: Float) -> Float {
        let travel: Float = 0.55
        return ease((progress - delay * (1 - travel)) / travel)
    }

    /// Where a particle rests in a pose, and its radius.
    func rest(
        _ particle: Particle, in pose: Pose, screen: SIMD2<Float>, motion: IntroParticles.Motion = .arc
    ) -> (position: SIMD2<Float>, radius: Float) {
        var result = place(particle, on: pose.sample, pose: pose, screen: screen)
        if pose.replacement < 1, let previous = pose.previous {
            let old = previous[particle.index]
            let t = Self.progress(pose.replacement, delay: particle.delay)
            result.position = Self.move(
                particle, from: SIMD2(old.x, old.y), to: result.position, by: t, motion: motion, around: pose.center, reach: pose.scale * 0.3
            ).position
            result.radius = old.z + (result.radius - old.z) * t
        }
        return result
    }

    private func place(
        _ particle: Particle, on sample: ArtworkSample?, pose: Pose, screen: SIMD2<Float>
    ) -> (position: SIMD2<Float>, radius: Float) {
        guard let sample else {
            // Loose dust thins out toward the bottom, where a page without artwork has its text.
            let height = particle.cloud.y + 0.5
            return ((particle.cloud + 0.5) * screen, (0.8 + particle.speed * 0.7) * (1 - 0.8 * Self.ease((height - 0.48) / 0.16)))
        }
        let index = min(Int(particle.order * Float(sample.points.count)), sample.points.count - 1)
        return (pose.center + sample.points[index] * pose.scale, max(sample.radii[index] * pose.scale, 0.7))
    }

    /// Moves a particle from one pose to the next.
    func travel(
        _ particle: Particle, from: Pose, to: Pose, progress: Float, screen: SIMD2<Float>, motion: IntroParticles.Motion = .arc
    ) -> (position: SIMD2<Float>, radius: Float, direction: SIMD2<Float>, flight: Float) {
        let start = rest(particle, in: from, screen: screen, motion: motion)
        guard progress > 0 else { return (start.position, start.radius, .zero, 0) }
        let end = rest(particle, in: to, screen: screen, motion: motion)
        let t = Self.progress(progress, delay: particle.delay)
        let moved = Self.move(
            particle, from: start.position, to: end.position, by: t, motion: motion,
            around: from.center + (to.center - from.center) * t, reach: screen.min() * 0.34
        )
        return (moved.position, start.radius + (end.radius - start.radius) * t, moved.direction, sin(t * .pi))
    }

    /// A point on the way from one place to another. Every motion leaves and arrives exactly on its marks.
    /// - Parameter reach: How far a particle may stray, in points.
    private static func move(
        _ particle: Particle, from start: SIMD2<Float>, to end: SIMD2<Float>, by t: Float,
        motion: IntroParticles.Motion, around pivot: SIMD2<Float>, reach: Float
    ) -> (position: SIMD2<Float>, direction: SIMD2<Float>) {
        let path = end - start
        guard t > 0 else { return (start, path) }
        guard t < 1 else { return (end, path) }
        let flight = sin(t * .pi)
        let base = start + path * t
        switch motion {
        case .arc:
            return (base + SIMD2(-path.y, path.x) * (particle.bend * 0.28 * flight), path)
        case .swirl:
            let offset = (base - pivot) * (1 + 0.22 * flight)
            let angle = flight * (0.7 + 0.8 * particle.speed)
            let turned = SIMD2(offset.x * cos(angle) - offset.y * sin(angle), offset.x * sin(angle) + offset.y * cos(angle))
            return (pivot + turned, SIMD2(-turned.y, turned.x))
        case .burst:
            // Particles near the middle have no clear way out, so each leans its own way. The added length
            // keeps one that crosses the middle from leaping to the other side.
            let away = base - pivot + SIMD2(cos(particle.phase), sin(particle.phase)) * 24
            let length = (away * away).sum().squareRoot() + 90
            return (base + away / length * (flight * reach * 1.3 * particle.speed), away)
        case .rise, .fall:
            let sign: Float = motion == .rise ? -1 : 1
            let wander = sin(particle.phase + t * 5) * flight * reach * 0.12
            return (base + SIMD2(wander, sign * flight * reach * 1.1 * particle.speed), SIMD2(path.x * 0.2, sign * (abs(path.y) + reach)))
        case .grid:
            let across = ease(t * 1.8), down = ease((t - 0.44) * 1.8)
            return (start + SIMD2(path.x * across, path.y * down), across < 1 ? SIMD2(path.x, 0) : SIMD2(0, path.y))
        }
    }

    /// What a finger does to a particle near it.
    static func respond(
        _ position: SIMD2<Float>, radius: Float, to touch: SIMD2<Float>, as response: IntroParticles.Touch,
        strength: Float, reach: Float, time: Float
    ) -> (position: SIMD2<Float>, radius: Float) {
        if response == .push { return (repel(position, from: touch, strength: strength, reach: reach), radius) }
        let reach = reach * 1.25
        let offset = position - touch
        let distance = (offset * offset).sum().squareRoot()
        guard distance < reach, distance > 0.01 else { return (position, radius) }
        let near = (1 - distance / reach) * strength
        switch response {
        case .push:
            return (position, radius)
        case .pull:
            return (position - offset * (near * 0.62), radius * (1 + near * 0.35))
        case .swirl:
            let angle = near * near * 2.6
            let turned = SIMD2(offset.x * cos(angle) - offset.y * sin(angle), offset.x * sin(angle) + offset.y * cos(angle))
            return (touch + turned, radius)
        case .ripple:
            let wave = sin(distance * 0.11 - time * 9) * near
            return (position + offset / distance * (wave * 9), radius * (1 + wave * 0.8))
        }
    }

    /// Pushes a point away from a finger.
    static func repel(_ position: SIMD2<Float>, from touch: SIMD2<Float>, strength: Float, reach: Float) -> SIMD2<Float> {
        let offset = position - touch
        let distance = (offset * offset).sum().squareRoot()
        guard distance < reach, distance > 0.01 else { return position }
        let push = 1 - distance / reach
        return position + offset / distance * (push * push * reach * 0.6 * strength)
    }
}
