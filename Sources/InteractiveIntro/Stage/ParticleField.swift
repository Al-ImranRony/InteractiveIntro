import Foundation

/// The math that moves particles. Every position is a function of its inputs, so the stage can be
/// scrubbed in either direction by a finger.
struct ParticleField {
    struct Particle {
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
        /// The shape being replaced, while an answer changes the artwork in place.
        var previous: ArtworkSample?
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
    func rest(_ particle: Particle, in pose: Pose, screen: SIMD2<Float>) -> (position: SIMD2<Float>, radius: Float) {
        var result = place(particle, on: pose.sample, pose: pose, screen: screen)
        if pose.replacement < 1 {
            let old = place(particle, on: pose.previous, pose: pose, screen: screen)
            let t = Self.progress(pose.replacement, delay: particle.delay)
            result.position = old.position + (result.position - old.position) * t
            result.radius = old.radius + (result.radius - old.radius) * t
        }
        return result
    }

    private func place(
        _ particle: Particle, on sample: ArtworkSample?, pose: Pose, screen: SIMD2<Float>
    ) -> (position: SIMD2<Float>, radius: Float) {
        guard let sample else {
            return ((particle.cloud + 0.5) * screen, 0.8 + particle.speed * 0.7)
        }
        let index = min(Int(particle.order * Float(sample.points.count)), sample.points.count - 1)
        return (pose.center + sample.points[index] * pose.scale, max(sample.radii[index] * pose.scale, 0.7))
    }

    /// Moves a particle from one pose to the next, along a curve.
    func travel(
        _ particle: Particle, from: Pose, to: Pose, progress: Float, screen: SIMD2<Float>
    ) -> (position: SIMD2<Float>, radius: Float, direction: SIMD2<Float>, flight: Float) {
        let start = rest(particle, in: from, screen: screen)
        guard progress > 0 else { return (start.position, start.radius, .zero, 0) }
        let end = rest(particle, in: to, screen: screen)
        let t = Self.progress(progress, delay: particle.delay)
        let flight = sin(t * .pi)
        let path = end.position - start.position
        let normal = SIMD2(-path.y, path.x)
        let position = start.position + path * t + normal * (particle.bend * 0.28 * flight)
        return (position, start.radius + (end.radius - start.radius) * t, path, flight)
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
