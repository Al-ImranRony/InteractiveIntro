import Foundation
import os
import Testing
@testable import InteractiveIntro

@MainActor
struct IntroModelTests {
    /// Thread-safe storage standing in for UserDefaults.
    final class Store: Sendable {
        private let versions = OSAllocatedUnfairLock(initialState: [String: Int]())
        var persistence: IntroPersistence {
            IntroPersistence(
                seenVersion: { id in self.versions.withLock { $0[id] } },
                setSeenVersion: { id, version in self.versions.withLock { $0[id] = version } }
            )
        }
        subscript(_ id: String) -> Int? { versions.withLock { $0[id] } }
    }

    let options = [IntroOption("a", title: "A", symbol: "star.fill"), IntroOption("b", title: "B", symbol: "moon.fill"), IntroOption("c", title: "C")]

    func page(_ id: String) -> IntroStep { .page(id, artwork: .symbol("star.fill"), title: "Title") }

    func model(
        _ steps: [IntroStep], splash: IntroSplash? = nil, version: Int = 1, allowsSkipping: Bool = true, persistence: IntroPersistence = .none
    ) -> IntroModel {
        IntroModel(IntroConfiguration(
            id: "test", version: version, splash: splash, steps: steps, allowsSkipping: allowsSkipping, persistence: persistence
        ))
    }

    @Test func aStepCanLeaveSkipOut() {
        let model = model([page("1"), page("2").skippable(false), page("3")])
        #expect(model.canSkip)
        model.moved(to: "2")
        #expect(!model.canSkip)
    }

    // MARK: Starting

    @Test func firstRunShowsSplashThenSteps() {
        let model = model([page("1")], splash: IntroSplash(mark: .symbol("star")))
        #expect(model.phase == .splash)
        #expect(!model.mountsContent)
        model.finishSplash()
        #expect(model.phase == .steps)
    }

    @Test func laterLaunchShowsOnlyTheSplash() {
        let store = Store()
        store.persistence.setSeenVersion("test", 1)
        let model = model([page("1")], splash: IntroSplash(mark: .symbol("star")), persistence: store.persistence)
        #expect(model.phase == .splash)
        #expect(model.steps.isEmpty)
        #expect(model.mountsContent, "the app should load behind a splash on its own")
        model.finishSplash()
        #expect(model.phase == .leaving)
    }

    @Test func splashCanBeLimitedToFirstRun() {
        let store = Store()
        store.persistence.setSeenVersion("test", 1)
        let model = model([page("1")], splash: IntroSplash(mark: .symbol("star"), frequency: .withSteps), persistence: store.persistence)
        #expect(model.phase == .done)
    }

    @Test func raisingTheVersionShowsStepsAgain() {
        let store = Store()
        store.persistence.setSeenVersion("test", 1)
        #expect(model([page("1")], version: 1, persistence: store.persistence).phase == .done)
        #expect(model([page("1")], version: 2, persistence: store.persistence).phase == .steps)
    }

    @Test func emptyFlowIsDoneImmediately() {
        #expect(model([]).phase == .done)
    }

    // MARK: Moving

    @Test func advancingThroughPagesCompletes() async {
        let store = Store()
        let model = model([page("1"), page("2")], persistence: store.persistence)
        var result: IntroResult?
        model.onFinish = { result = $0 }
        await model.advance()
        #expect(model.currentStep?.id == "2")
        #expect(store["test"] == nil, "leaving halfway must not count as seen")
        await model.advance()
        #expect(result?.outcome == .completed)
        #expect(store["test"] == 1)
        #expect(model.phase == .leaving)
        model.finishLeaving()
        #expect(model.phase == .done)
    }

    @Test func requiredQuestionBlocksSwipingUntilAnswered() {
        let question = IntroStep.choice("q", title: "?", options: options)
        let model = model([page("1"), question, page("3")])
        #expect(model.reachableSteps.map(\.id) == ["1", "q"])
        model.moved(to: "3")
        #expect(model.currentIndex == 0)
        model.moved(to: "q")
        #expect(!model.canContinue)
        model.toggle(options[0], in: question)
        #expect(model.canContinue)
        #expect(model.reachableSteps.count == 3)
    }

    @Test func clearingAnEarlierAnswerNeverRemovesTheCurrentStep() {
        let question = IntroStep.choice("q", title: "?", options: options, selection: .multiple())
        let model = model([question, page("2"), page("3")])
        model.toggle(options[0], in: question)
        model.moved(to: "2")
        model.toggle(options[0], in: question)
        #expect(model.reachableSteps.map(\.id) == ["q", "2"])
    }

    @Test func backStopsAtTheFirstStep() async {
        let model = model([page("1"), page("2")])
        await model.advance()
        model.back()
        model.back()
        #expect(model.currentIndex == 0)
    }

    // MARK: Skipping

    @Test func skipEndsTheFlowWhenNothingIsRequired() {
        let model = model([page("1"), page("2"), page("3")])
        var outcome: IntroResult.Outcome?
        model.onFinish = { outcome = $0.outcome }
        model.skip()
        #expect(outcome == .skipped)
    }

    @Test func skipStopsAtTheNextRequiredQuestion() {
        let permission = IntroStep.permission("p", artwork: .symbol("bell"), title: "", message: "") { true }
        let model = model([page("1"), permission, .choice("q", title: "?", options: options), page("4")])
        model.skip()
        #expect(model.currentStep?.id == "q")
        #expect(model.reachableSteps.map(\.id) == ["1", "p", "q"], "a skipped permission no longer blocks the way")
        #expect(!model.canSkip)
    }

    @Test func skipIsHiddenOnTheLastStepAndWhenDisallowed() async {
        #expect(!model([page("1")]).canSkip)
        #expect(!model([page("1"), page("2")], allowsSkipping: false).canSkip)
    }

    // MARK: Answers

    @Test func singleChoiceReplacesAndMultipleRespectsItsLimit() {
        let single = IntroStep.choice("s", title: "", options: options)
        let multiple = IntroStep.choice("m", title: "", options: options, selection: .multiple(limit: 2))
        let model = model([single, multiple])
        model.toggle(options[0], in: single)
        model.toggle(options[1], in: single)
        #expect(model.answers["s"] == .choice(["b"]))
        options.forEach { model.toggle($0, in: multiple) }
        #expect(model.answers["m"] == .choice(["a", "b"]))
        model.toggle(options[0], in: multiple)
        #expect(model.answers["m"] == .choice(["b"]))
    }

    @Test func textIsTrimmedAndValidated() {
        let step = IntroStep.text("name", title: "", placeholder: "") { $0.count >= 3 }
        let model = model([step])
        model.setAnswer(.text("  Al "), for: step)
        #expect(model.answers["name"] == .text("Al"))
        #expect(!model.canContinue)
        model.setAnswer(.text("Ali"), for: step)
        #expect(model.canContinue)
        model.setAnswer(.text("   "), for: step)
        #expect(model.answers["name"] == nil)
    }

    @Test func artworkFollowsTheAnswer() {
        let choice = IntroStep.choice("c", artwork: .symbol("circle"), title: "", options: options)
        let text = IntroStep.text("t", title: "", placeholder: "")
        let model = model([choice, text])
        #expect(model.artwork(for: choice) == .symbol("circle"))
        model.toggle(options[1], in: choice)
        #expect(model.artwork(for: choice) == .symbol("moon.fill"))
        model.toggle(options[2], in: choice)
        #expect(model.artwork(for: choice) == .symbol("circle"), "an option without a symbol keeps the step's artwork")
        model.setAnswer(.text("rony"), for: text)
        #expect(model.artwork(for: text) == .text("R"))
    }

    // MARK: Permissions

    @Test(arguments: [true, false]) func permissionMovesOnWhateverTheAnswer(granted: Bool) async {
        let permission = IntroStep.permission("p", artwork: .symbol("bell"), title: "", message: "") { granted }
        let model = model([permission, page("2")])
        #expect(model.reachableSteps.count == 1)
        #expect(!model.canSkip)
        var events: [IntroEvent] = []
        model.onEvent = { events.append($0) }
        await model.advance()
        #expect(model.currentStep?.id == "2")
        #expect(events == [.permissionAnswered(id: "p", granted: granted), .stepViewed(id: "2", index: 1)])
    }

    @Test func permissionIsRequestedOnlyOnce() async {
        let calls = OSAllocatedUnfairLock(initialState: 0)
        let permission = IntroStep.permission("p", artwork: .symbol("bell"), title: "", message: "") { calls.withLock { $0 += 1 }; return true }
        let model = model([permission, page("2")])
        await model.advance()
        model.back()
        await model.advance()
        #expect(calls.withLock { $0 } == 1)
        #expect(model.currentStep?.id == "2")
    }

    @Test func resultReadsBackEachKindOfAnswer() {
        let result = IntroResult(outcome: .completed, answers: ["c": .choice(["a"]), "t": .text("Hi"), "p": .permission(granted: false)])
        #expect(result.choices("c") == ["a"])
        #expect(result.choices("missing").isEmpty)
        #expect(result.text("t") == "Hi")
        #expect(result.isGranted("p") == false)
        #expect(result.isGranted("missing") == nil)
    }

    @Test func userDefaultsPersistenceRoundTrips() {
        let suite = "InteractiveIntroTests.\(UUID().uuidString)"
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let persistence = IntroPersistence.userDefaults(suiteName: suite)
        #expect(persistence.needsToShow("x", version: 1))
        persistence.setSeenVersion("x", 1)
        #expect(!persistence.needsToShow("x", version: 1))
        #expect(persistence.needsToShow("x", version: 2))
        persistence.reset("x")
        #expect(persistence.needsToShow("x", version: 1))
    }
}
