import CoreGraphics
import SwiftUI
import Testing
@testable import InteractiveIntro

@MainActor
struct StageTests {
    /// A filled circle, offset inside a larger canvas.
    func circle(background: CGColor? = nil) -> CGImage {
        let context = CGContext(
            data: nil, width: 400, height: 300, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        if let background {
            context.setFillColor(background)
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
        }
        context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        context.fillEllipse(in: CGRect(x: 200, y: 50, width: 160, height: 160))
        return context.makeImage()!
    }

    @Test(arguments: [IntroParticles.Arrangement.scattered, .halftone, .mosaic])
    func samplingFillsTheShape(arrangement: IntroParticles.Arrangement) throws {
        let sample = try #require(ArtworkSampler.sample(circle(), count: 1000, arrangement: arrangement, prefersMask: true))
        #expect(sample.points.count <= 1000)
        #expect(sample.points.count > 700, "most of the particles should be used")
        #expect(sample.points.count == sample.radii.count)
        // Cropped and centered, whatever the padding around it.
        for point in sample.points { #expect((point * point).sum().squareRoot() < 0.54) }
        let mean = sample.points.reduce(.zero, +) / Float(sample.points.count)
        #expect(abs(mean.x) < 0.02 && abs(mean.y) < 0.02)
        #expect(abs(sample.image.width - 160) <= 2 && abs(sample.image.height - 160) <= 2)
    }

    @Test func darkLogoOnWhiteIsKeyedOut() throws {
        let image = circle(background: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        let sample = try #require(ArtworkSampler.sample(image, count: 500, arrangement: .scattered, prefersMask: false))
        #expect(sample.isMask)
        #expect(abs(sample.image.width - 160) <= 2)
    }

    /// A square with no transparency, like any app icon: a mark on a ground that shades from top to bottom.
    private func icon(ground: (CGFloat, CGFloat, CGFloat), mark: (CGFloat, CGFloat, CGFloat)) -> CGImage {
        let context = CGContext(
            data: nil, width: 300, height: 300, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        for row in 0..<300 {
            let shade = 1 - CGFloat(row) / 300 * 0.35
            context.setFillColor(CGColor(red: ground.0 * shade, green: ground.1 * shade, blue: ground.2 * shade, alpha: 1))
            context.fill(CGRect(x: 0, y: row, width: 300, height: 1))
        }
        context.setFillColor(CGColor(red: mark.0, green: mark.1, blue: mark.2, alpha: 1))
        context.fillEllipse(in: CGRect(x: 90, y: 90, width: 120, height: 120))
        return context.makeImage()!
    }

    @Test(arguments: [
        ((0.14, 0.22, 0.36), (0.97, 0.94, 0.89)), // Ivory on navy
        ((0.02, 0.02, 0.02), (1, 0.55, 0)), // Orange on black
        ((1, 0.42, 0.27), (1, 1, 1)), // White on coral
        ((1, 1, 1), (0.1, 0.45, 0.95)) // Blue on white
    ] as [((CGFloat, CGFloat, CGFloat), (CGFloat, CGFloat, CGFloat))])
    func appIconKeepsItsColorsAndItsMark(ground: (CGFloat, CGFloat, CGFloat), mark: (CGFloat, CGFloat, CGFloat)) throws {
        let sample = try #require(ArtworkSampler.sample(icon(ground: ground, mark: mark), count: 600, arrangement: .scattered, prefersMask: false))
        #expect(!sample.isMask, "an icon is shown in its own colors")
        #expect(sample.image.width == 300 && sample.image.height == 300, "and whole")
        #expect(sample.points.count > 400)
        // The mark spans 120 of 300 points, so its radius is 0.2.
        for point in sample.points { #expect((point * point).sum().squareRoot() < 0.23, "particles form the mark, not the ground") }
    }

    @Test func tintedIconIsDrawnFromItsMark() throws {
        let image = icon(ground: (0.14, 0.22, 0.36), mark: (0.97, 0.94, 0.89))
        let sample = try #require(ArtworkSampler.sample(image, count: 600, arrangement: .scattered, prefersMask: true))
        #expect(sample.isMask)
        #expect(abs(sample.image.width - 120) <= 4, "only the mark is left")
    }

    @Test func opaqueImageWithoutAGroundIsShownAsItIs() throws {
        // Stripes to every edge, as in a photo.
        let context = CGContext(
            data: nil, width: 300, height: 200, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        for column in 0..<30 {
            context.setFillColor(CGColor(red: column % 2 == 0 ? 0.8 : 0.1, green: 0.3, blue: CGFloat(column) / 30, alpha: 1))
            context.fill(CGRect(x: column * 10, y: 0, width: 10, height: 200))
        }
        let sample = try #require(ArtworkSampler.sample(context.makeImage()!, count: 600, arrangement: .scattered, prefersMask: false))
        #expect(!sample.isMask)
        #expect(sample.image.width == 300 && sample.image.height == 200)
        #expect(sample.points.count > 400)
    }

    @Test func emptyArtworkHasNoSample() {
        let context = CGContext(
            data: nil, width: 50, height: 50, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        #expect(ArtworkSampler.sample(context.makeImage()!, count: 500, arrangement: .scattered, prefersMask: true) == nil)
    }

    @Test func libraryDrawsSymbolsLettersAndViews() async {
        let library = ArtworkLibrary(theme: IntroTheme())
        let artworks: [IntroArtwork] = [.symbol("star.fill"), .text("R"), .view(id: "dot") { Circle().frame(width: 80, height: 80) }]
        for artwork in artworks {
            await library.load(artwork, .full)
            #expect(library[artwork, .full] != nil, "\(artwork.key)")
        }
        await library.load(.symbol("this.symbol.does.not.exist"), .full)
        #expect(library[.symbol("this.symbol.does.not.exist"), .full] == nil)
    }

    @Test(arguments: [IntroParticles.Motion.arc, .swirl, .burst, .rise, .fall, .grid])
    func travelStartsAndEndsExactlyOnTheShapes(motion: IntroParticles.Motion) throws {
        let sample = try #require(ArtworkSampler.sample(circle(), count: 400, arrangement: .scattered, prefersMask: true))
        let field = ParticleField(count: 400, colorCount: 2)
        let screen = SIMD2<Float>(390, 844)
        let cloud = ParticleField.Pose(sample: nil, center: screen / 2, scale: 1)
        let shape = ParticleField.Pose(sample: sample, center: SIMD2(200, 300), scale: 200)
        for particle in field.particles {
            let start = field.travel(particle, from: cloud, to: shape, progress: 0, screen: screen, motion: motion).position
            let end = field.travel(particle, from: cloud, to: shape, progress: 1, screen: screen, motion: motion).position
            let gapStart = start - field.rest(particle, in: cloud, screen: screen).position
            let gapEnd = end - field.rest(particle, in: shape, screen: screen).position
            #expect((gapStart * gapStart).sum() < 0.01)
            #expect((gapEnd * gapEnd).sum() < 0.01)
        }
    }

    @Test func touchPushesOnlyNearbyParticlesAway() {
        let touch = SIMD2<Float>(100, 100)
        #expect(ParticleField.repel(SIMD2(110, 100), from: touch, strength: 1, reach: 100).x > 110)
        #expect(ParticleField.repel(SIMD2(300, 100), from: touch, strength: 1, reach: 100) == SIMD2(300, 100))
        #expect(ParticleField.repel(touch, from: touch, strength: 1, reach: 100) == touch)
    }

    /// A finger can hold a transition anywhere, so nothing may leap from one frame to the next.
    @Test(arguments: [IntroParticles.Motion.arc, .swirl, .burst, .rise, .fall, .grid])
    func travelIsContinuous(motion: IntroParticles.Motion) throws {
        let sample = try #require(ArtworkSampler.sample(circle(), count: 200, arrangement: .scattered, prefersMask: true))
        let field = ParticleField(count: 200, colorCount: 2)
        let screen = SIMD2<Float>(390, 844)
        let cloud = ParticleField.Pose(sample: nil, center: screen / 2, scale: 1)
        let shape = ParticleField.Pose(sample: sample, center: SIMD2(200, 300), scale: 200)
        for particle in field.particles {
            var last = field.travel(particle, from: cloud, to: shape, progress: 0, screen: screen, motion: motion).position
            for frame in 1...200 {
                let next = field.travel(particle, from: cloud, to: shape, progress: Float(frame) / 200, screen: screen, motion: motion).position
                let step = next - last
                #expect((step * step).sum().squareRoot() < 45)
                last = next
            }
        }
    }

    /// Tapping a second option while the first shape is still forming must not make anything jump.
    @Test func anInterruptedShapeStartsFromWhereItIs() throws {
        let sample = try #require(ArtworkSampler.sample(circle(), count: 200, arrangement: .scattered, prefersMask: true))
        let field = ParticleField(count: 200, colorCount: 2)
        let screen = SIMD2<Float>(390, 844)
        let halfway = (0..<200).map { SIMD3<Float>(Float($0), 40, 2) }
        var pose = ParticleField.Pose(sample: sample, previous: halfway, replacement: 0, center: SIMD2(200, 300), scale: 200)
        for particle in field.particles {
            let start = field.rest(particle, in: pose, screen: screen, motion: .swirl)
            #expect(SIMD3(start.position.x, start.position.y, start.radius) == halfway[particle.index])
        }
        pose.replacement = 1
        let settled = ParticleField.Pose(sample: sample, center: SIMD2(200, 300), scale: 200)
        for particle in field.particles {
            #expect(field.rest(particle, in: pose, screen: screen, motion: .swirl) == field.rest(particle, in: settled, screen: screen))
        }
    }

    @Test(arguments: [IntroParticles.Touch.push, .pull, .swirl, .ripple])
    func touchLeavesDistantParticlesAlone(response: IntroParticles.Touch) {
        let far = ParticleField.respond(SIMD2(300, 100), radius: 2, to: SIMD2(100, 100), as: response, strength: 1, reach: 100, time: 0.3)
        #expect(far.position == SIMD2(300, 100) && far.radius == 2)
        let near = ParticleField.respond(SIMD2(130, 100), radius: 2, to: SIMD2(100, 100), as: response, strength: 1, reach: 100, time: 0.3)
        #expect(near.position != SIMD2(130, 100))
    }

    @Test func repeatedBackdropsAreDrawnOnce() {
        func item(_ backdrop: IntroBackdrop) -> BackdropLayers.Item { .init(color: .black, backdrop: backdrop) }
        let runs = BackdropLayers.runs(of: [item(.plain), item(.plain), item(.grid(.red)), item(.grid(.red)), item(.plain)])
        #expect(runs.map(\.stops) == [0...1, 2...3, 4...4])
        #expect(BackdropLayers.visible(runs, at: 0.5).map(\.id) == [0])
        #expect(BackdropLayers.visible(runs, at: 1.5).map(\.id) == [0, 2])
        #expect(BackdropLayers.visible(runs, at: 2.5).map(\.id) == [2])
        #expect(BackdropLayers.visible(runs, at: 4).map(\.id) == [4])
    }

    // MARK: Layout

    @Test func keyboardDoesNotSwitchToTheWideLayout() {
        let layout = StageLayout(container: CGSize(width: 393, height: 852), content: CGRect(x: 0, y: 110, width: 393, height: 300))
        #expect(!layout.isWide)
    }

    nonisolated static let screens: [(String, CGSize)] = [
        ("small phone", CGSize(width: 320, height: 568)), ("phone", CGSize(width: 393, height: 852)),
        ("landscape", CGSize(width: 852, height: 393)), ("iPad", CGSize(width: 1024, height: 1366)),
        ("iPad landscape", CGSize(width: 1366, height: 1024))
    ]

    @Test(arguments: screens) func artworkStaysInsideItsReservedSpace(name: String, size: CGSize) {
        for alignment in [IntroTheme.Alignment.leading, .center] {
            for isRightToLeft in [false, true] {
                for prefersText in [false, true] {
                    let content = CGRect(x: 0, y: 100, width: size.width, height: size.height - 230)
                    let layout = StageLayout(container: size, content: content, alignment: alignment, isRightToLeft: isRightToLeft, prefersText: prefersText)
                    for placement in [IntroStep.Placement.hero, .compact] {
                        guard let rect = layout.artwork(for: placement) else { Issue.record("no rect"); continue }
                        #expect(content.contains(rect), "\(name) \(placement)")
                        if layout.isWide {
                            let middle = content.midX
                            #expect(isRightToLeft ? rect.minX > middle : rect.maxX < middle)
                        } else {
                            #expect(rect.maxY <= content.minY + layout.reservedHeight(for: placement))
                        }
                    }
                    #expect(layout.artwork(for: .dispersed) == nil)
                }
            }
        }
    }
}
