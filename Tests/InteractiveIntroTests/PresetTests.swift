import Foundation
import SwiftUI
import Testing
@testable import InteractiveIntro

@MainActor
struct PresetTests {
    nonisolated static func full(_ preset: IntroPreset) -> IntroConfiguration { .preset(preset, name: "Name") { true } }

    @Test(arguments: IntroCategory.allCases) func everyCategoryHasAPreset(category: IntroCategory) {
        #expect(!IntroPreset.presets(in: category).isEmpty)
        // At least one made for it first of all, not only as a second use.
        #expect(IntroPreset.all.contains { $0.categories.first == category })
    }

    @Test func thereAreTwentySevenCategories() { #expect(IntroCategory.allCases.count == 27) }

    @Test func idsAreUnique() { #expect(Set(IntroPreset.all.map(\.id)).count == IntroPreset.all.count) }

    @Test(arguments: IntroPreset.all) func flowsAreComplete(preset: IntroPreset) {
        let steps = Self.full(preset).steps
        #expect((3...6).contains(steps.count))
        #expect(Set(steps.map(\.id)).count == steps.count)
        #expect(steps.contains { if case .choice = $0.kind { true } else { false } }, "each asks at least one question")
        for step in steps {
            #expect(step.title != nil)
            #expect(Set(step.options.map(\.id)).count == step.options.count)
        }
    }

    @Test(arguments: IntroPreset.all) func permissionStepsNeedARequest(preset: IntroPreset) {
        func asks(_ configuration: IntroConfiguration) -> Bool {
            configuration.steps.contains { if case .permission = $0.kind { true } else { false } }
        }
        #expect(!asks(.preset(preset, name: "Name")))
        #expect(asks(Self.full(preset)) == (preset.permission != nil))
    }

    @Test func childrenAreAskedForNothingPersonal() {
        #expect(IntroPreset.storytime.permission == nil)
        #expect(!Self.full(.storytime).steps.contains { if case .text = $0.kind { true } else { false } })
    }

    /// Numbers in sample copy read as claims about someone's app.
    @Test(arguments: IntroPreset.all) func copyMakesNoClaims(preset: IntroPreset) {
        for step in Self.full(preset).steps {
            let copy = [step.title, step.message].compactMap { $0 }.map { String(localized: $0) }.joined(separator: " ")
            #expect(!copy.contains { $0.isNumber }, "\(copy)")
            for word in ["guarantee", "best", "million", "thousand", "%", "cure", "proven", "doctor-approved"] {
                #expect(!copy.lowercased().contains(word), "\(copy)")
            }
        }
    }

    /// Each symbol once, however many presets share it.
    @Test func everySymbolDraws() async {
        let library = ArtworkLibrary(theme: IntroTheme(particles: IntroParticles(count: 300)))
        let artworks = IntroPreset.all.flatMap { preset in
            let steps = Self.full(preset).steps
            return [preset.artwork] + steps.compactMap(\.artwork) + steps.flatMap(\.options).compactMap(\.symbol).map { .symbol($0) }
        }
        let unique = Dictionary(artworks.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first }).values
        await withTaskGroup(of: Void.self) { group in
            for artwork in unique { group.addTask { await library.load(artwork, .compact, scale: 1) } }
        }
        for artwork in unique { #expect(library[artwork, .compact] != nil, "\(artwork.key)") }
    }

    @Test func footageReplacesPageArtworkInOrder() {
        let urls = [URL(filePath: "/a.mp4"), URL(filePath: "/b.mp4")]
        let steps = IntroConfiguration.preset(.shortVideo, name: "Name", footage: urls).steps
        #expect(steps[0].backdrop == .video(urls[0], dimming: 0.1))
        #expect(steps[1].backdrop == .video(urls[1], dimming: 0.1) && steps[1].artwork == nil && steps[1].palette == nil)
        #expect(steps[2].backdrop != nil && steps[2].backdrop != steps[1].backdrop, "without a third clip the page keeps its own backdrop")
    }

    @Test func stepsCanBeChanged() {
        let step = IntroStep.page("extra", artwork: nil, title: "Extra")
        let flow = IntroConfiguration.preset(.invoicing, name: "Name")
            .editing("send") { $0.title = "Changed" }
            .editing("trade") { $0.options.removeLast() }
            .removing("terms")
            .inserting(step, after: "send")
            .inserting(.page("first", artwork: nil, title: "First"))
        #expect(flow.steps.map(\.id) == ["first", "send", "extra", "track", "trade"])
        #expect(flow.steps[1].title.map { String(localized: $0) } == "Changed")
        #expect(flow.steps[4].options.count == 3)
    }

    // MARK: Number questions

    func model(_ steps: [IntroStep]) -> IntroModel { IntroModel(IntroConfiguration(id: "test", steps: steps, persistence: .none)) }
    let number = IntroStep.number("days", title: "Days", in: 1...7, initial: 3) { "\(Int($0))d" }

    @Test func numbersShapeTheStage() {
        let model = model([number])
        #expect(model.artwork(for: number) == .text("3d"))
        model.setNumber(5, for: number)
        #expect(model.artwork(for: number) == .text("5d"))
        #expect(model.answers["days"] == .text("5"))
    }

    @Test func continuingAcceptsTheNumberShown() async {
        var result: IntroResult?
        let model = model([number])
        model.onFinish = { result = $0 }
        await model.advance()
        #expect(result?.number("days") == 3)
    }

    @Test func swipingPastAcceptsButSkippingDoesNot() {
        let page = IntroStep.page("end", artwork: nil, title: "End")
        let swiped = model([number, page])
        swiped.moved(to: "end")
        #expect(swiped.answers["days"] == .text("3"))

        var result: IntroResult?
        let skipped = model([number, page])
        skipped.onFinish = { result = $0 }
        skipped.skip()
        #expect(result?.outcome == .skipped && result?.number("days") == nil)
    }

    @Test func startingValueStaysInRange() {
        let step = IntroStep.number("n", title: "N", in: 1...7, initial: 40)
        #expect(model([step]).number(for: step) == 7)
    }
}
