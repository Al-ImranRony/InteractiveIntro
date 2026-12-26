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

    @Test(arguments: [IntroParticles.Arrangement.scattered, .halftone])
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

    @Test func travelStartsAndEndsExactlyOnTheShapes() throws {
        let sample = try #require(ArtworkSampler.sample(circle(), count: 400, arrangement: .scattered, prefersMask: true))
        let field = ParticleField(count: 400, colorCount: 2)
        let screen = SIMD2<Float>(390, 844)
        let cloud = ParticleField.Pose(sample: nil, center: screen / 2, scale: 1)
        let shape = ParticleField.Pose(sample: sample, center: SIMD2(200, 300), scale: 200)
        for particle in field.particles {
            let start = field.travel(particle, from: cloud, to: shape, progress: 0, screen: screen).position
            let end = field.travel(particle, from: cloud, to: shape, progress: 1, screen: screen).position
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
