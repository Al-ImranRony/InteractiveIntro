import CoreGraphics
import Foundation
import Testing
@testable import InteractiveIntro

@MainActor
struct SceneTests {
    static let area = CGRect(x: 0, y: 114, width: 402, height: 372)

    static func photo(_ width: Int = 60, _ height: Int = 80) -> CGImage {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
    }

    static func model(_ steps: [IntroStep]) -> IntroModel {
        let model = IntroModel(IntroConfiguration(id: "test", steps: steps, persistence: .none))
        model.start()
        return model
    }

    // MARK: Layouts

    @Test(arguments: 1...6)
    func layoutsFillTheirFrameWithoutOverlap(count: Int) {
        for shape in [CollageLayout.squares(count), [CollageLayout.strip(count)]].joined() {
            #expect(shape.count == count)
            let frame = shape.reduce(CGRect.null) { $0.union($1) }
            #expect(abs(frame.minX) < 0.001 && abs(frame.minY) < 0.001 && abs(frame.width - 3) < 0.001)
            let covered = shape.reduce(0) { $0 + $1.width * $1.height }
            #expect(abs(covered - frame.width * frame.height) < 0.001, "gaps or overlaps with \(count) photos")
            for (index, one) in shape.enumerated() {
                for other in shape.dropFirst(index + 1) {
                    let shared = one.intersection(other)
                    #expect(shared.isNull || shared.width * shared.height < 0.001)
                }
            }
        }
    }

    @Test func postsJoinIntoOneStripWhenTheyAreNotCutApart() {
        let layout = CollageLayout(area: Self.area)
        let joined = (0..<3).map { layout.post($0, zoom: 0, page: 0) }
        #expect(abs(joined[0].maxX - joined[1].minX) < 0.001 && abs(joined[1].maxX - joined[2].minX) < 0.001)
        let apart = (0..<3).map { layout.post($0, zoom: 1, page: 1) }
        #expect(apart[1].minX - apart[0].maxX > 8)
        #expect(abs(apart[1].midX - Self.area.midX) < 0.001, "the post in view is centered")
        #expect(apart[1].height < Self.area.height)
    }

    // MARK: Motion

    private func settle(_ motion: CollageMotion, _ input: CollageMotion.Input, seconds: Double = 4) {
        for _ in 0..<Int(seconds * 60) { motion.advance(by: 1 / 60, input) }
    }

    private func expectOnLayout(_ motion: CollageMotion, _ input: CollageMotion.Input) {
        for index in motion.tiles.indices {
            let slot = CollageLayout(area: input.area).slot(index, of: motion.tiles.count, layout: input.layout, shape: input.shape, cut: input.cut)
            let tile = motion.tiles[index]
            #expect(abs(tile.center.x - slot.midX) < 0.5 && abs(tile.center.y - slot.midY) < 0.5)
            #expect(abs(tile.size.width - slot.width) < 0.5 && abs(tile.size.height - slot.height) < 0.5)
            #expect(abs(tile.angle) < 0.1)
        }
    }

    @Test func gatheredPhotosEndExactlyOnTheLayout() {
        let motion = CollageMotion(count: 6)
        var input = CollageMotion.Input(area: Self.area)
        settle(motion, input)
        #expect(!motion.isSettled, "loose photos drift")
        input.gather = 1
        settle(motion, input)
        expectOnLayout(motion, input)
        #expect(motion.isSettled)
        #expect(motion.landed == 6)
    }

    @Test func cuttingRunsBackwardToTheSamePlace() {
        let motion = CollageMotion(count: 5)
        var input = CollageMotion.Input(area: Self.area, gather: 1)
        settle(motion, input)
        input.cut = 1
        settle(motion, input)
        expectOnLayout(motion, input)
        input.cut = 0
        settle(motion, input)
        expectOnLayout(motion, input)
    }

    @Test func survivesInterruption() {
        let motion = CollageMotion(count: 6)
        var input = CollageMotion.Input(area: Self.area)
        for step in 0..<40 {
            input.gather = step.isMultiple(of: 2) ? 1 : 0
            input.cut = step.isMultiple(of: 3) ? 1 : 0
            input.layout = step
            input.finger = step.isMultiple(of: 4) ? CGPoint(x: 20, y: 700) : nil
            settle(motion, input, seconds: 0.07)
        }
        input = CollageMotion.Input(area: Self.area, gather: 1, layout: 1)
        settle(motion, input)
        expectOnLayout(motion, input)
    }

    /// A stall must not make the springs overshoot, and 60 and 120 Hz must look the same.
    @Test func motionDoesNotDependOnTheFrameRate() {
        func position(after seconds: Double, rate: Double) -> CGPoint {
            let motion = CollageMotion(count: 6)
            let input = CollageMotion.Input(area: Self.area, gather: 1)
            for _ in 0..<Int(seconds * rate) { motion.advance(by: 1 / rate, input) }
            return motion.tiles[0].center
        }
        let slow = position(after: 0.2, rate: 60), fast = position(after: 0.2, rate: 120)
        #expect(hypot(slow.x - fast.x, slow.y - fast.y) < 3)
        let motion = CollageMotion(count: 6)
        motion.advance(by: 30, CollageMotion.Input(area: Self.area, gather: 1))
        #expect(motion.tiles.allSatisfy { $0.center.x.isFinite && abs($0.center.x) < 2000 })
    }

    @Test func reduceMotionPlacesPhotosAtOnce() {
        let motion = CollageMotion(count: 6)
        let input = CollageMotion.Input(area: Self.area, reduceMotion: true)
        motion.advance(by: 1 / 60, input)
        expectOnLayout(motion, input)
        #expect(motion.isSettled)
    }

    // MARK: In a flow

    @Test func continueGathersFirstAndMovesOnSecond() async {
        let collage = IntroCollage { [Self.photo(), Self.photo()] }
        await collage.load()
        let model = Self.model([collage.arrange("grid", title: "Grid"), collage.carousel("carousel", title: "Carousel")])
        #expect(model.isHeld, "a swipe should gather the photos, not turn the page")
        await model.advance()
        #expect(collage.isGathered)
        #expect(!model.isHeld)
        #expect(model.currentStep?.id == "grid")
        await model.advance()
        #expect(model.currentStep?.id == "carousel")
    }

    @Test func aCollageWithoutPhotosHoldsNobodyUp() async {
        let collage = IntroCollage { [] }
        await collage.load()
        let model = Self.model([collage.arrange("grid", title: "Grid"), .page("next", artwork: nil, title: "Next")])
        #expect(!model.isHeld)
        await model.advance()
        #expect(model.currentStep?.id == "next")
    }

    @Test func neighboringStepsShareOneScene() {
        let collage = IntroCollage { [] }, other = IntroCollage { [] }
        let runs = SceneRun.runs(of: [
            collage.arrange("grid", title: "Grid"), collage.carousel("carousel", title: "Carousel"),
            .page("page", artwork: nil, title: "Page"), other.yours("yours", title: "Yours") { _ in .square }
        ])
        #expect(runs.map(\.steps) == [0...1, 3...3])
    }

    // MARK: Steps that depend on answers

    private func photoFlow(_ yours: IntroCollage, granted: Bool) -> IntroModel {
        Self.model([
            .permission("photos", artwork: .symbol("photo"), title: "Photos", message: "Why") {
                if granted { await yours.load() }
                return granted
            },
            yours.yours("yours", title: "Yours") { _ in .carousel }.shown { $0.isGranted("photos") == true && !yours.isEmpty }
        ])
    }

    @Test func grantedAccessLeadsToTheirPhotos() async {
        let model = photoFlow(IntroCollage { [Self.photo()] }, granted: true)
        #expect(model.steps.count == 1, "not promised before it is certain")
        #expect(model.isLastStep)
        await model.advance()
        #expect(model.currentStep?.id == "yours")
        #expect(model.phase == .steps)
        await model.advance()
        #expect(model.phase == .leaving)
    }

    @Test func refusedAccessEndsTheFlow() async {
        let model = photoFlow(IntroCollage { [Self.photo()] }, granted: false)
        await model.advance()
        #expect(model.phase == .leaving)
    }

    @Test func anEmptyLibraryEndsTheFlow() async {
        let model = photoFlow(IntroCollage { [] }, granted: true)
        await model.advance()
        #expect(model.phase == .leaving)
        #expect(model.answers["photos"] == .permission(granted: true))
    }
}
