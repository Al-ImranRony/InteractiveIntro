import Observation
import SwiftUI

/// The state machine behind a flow. It knows nothing about animation or layout.
@MainActor
@Observable
final class IntroModel {
    enum Phase: Equatable { case splash, steps, leaving, done }

    let configuration: IntroConfiguration
    /// Every step this launch could show. Empty for a splash on its own.
    let allSteps: [IntroStep]
    let showsSplash: Bool

    private(set) var phase: Phase
    private(set) var currentIndex = 0
    private(set) var answers: [String: IntroAnswer] = [:]
    private(set) var isRequestingPermission = false
    /// Steps passed over with Skip. They no longer block the way.
    private var skipped: Set<String> = []

    @ObservationIgnored var onEvent: (IntroEvent) -> Void = { _ in }
    @ObservationIgnored var onFinish: (IntroResult) -> Void = { _ in }

    init(_ configuration: IntroConfiguration) {
        self.configuration = configuration
        assert(Set(configuration.steps.map(\.id)).count == configuration.steps.count, "Intro step ids must be unique")

        let needsSteps = !configuration.steps.isEmpty
            && configuration.persistence.needsToShow(configuration.id, version: configuration.version)
        allSteps = needsSteps ? configuration.steps : []
        showsSplash = switch configuration.splash?.frequency {
        case nil: false
        case .everyLaunch: true
        case .withSteps: needsSteps
        }
        phase = showsSplash ? .splash : needsSteps ? .steps : .done
    }

    // MARK: Reading

    /// The app's own content waits for a first run to end, so it does not start work underneath it.
    var mountsContent: Bool { steps.isEmpty || phase == .leaving || phase == .done }

    /// The steps the answers so far lead to.
    var steps: [IntroStep] {
        guard allSteps.contains(where: { $0.condition != nil }) else { return allSteps }
        let answers = answersSoFar
        return allSteps.filter { $0.condition?(answers) ?? true }
    }

    var answersSoFar: IntroResult { IntroResult(outcome: .completed, answers: answers) }

    /// True while a scene wants swipes for itself.
    var isHeld: Bool {
        if case .scene(let part) = currentStep?.kind { part.isHeld() } else { false }
    }

    var currentStep: IntroStep? { steps.indices.contains(currentIndex) ? steps[currentIndex] : nil }

    var isLastStep: Bool { currentIndex == steps.count - 1 }

    /// The steps that can be swiped to: everything up to and including the first unanswered gate.
    var reachableSteps: [IntroStep] {
        guard let gate = steps.firstIndex(where: { !isSatisfied($0) }) else { return steps }
        // Never drop the step on screen, for example when a required answer is cleared after going back.
        return Array(steps[...max(gate, currentIndex)])
    }

    var canContinue: Bool {
        guard let step = currentStep, !isRequestingPermission else { return false }
        if case .permission = step.kind { return true }
        return isSatisfied(step)
    }

    var canSkip: Bool {
        guard configuration.allowsSkipping, let step = currentStep, step.isSkippable, !isLastStep else { return false }
        // Once a permission has been explained, the system prompt has to follow.
        if case .permission = step.kind { return false }
        return isSatisfied(step)
    }

    func isSatisfied(_ step: IntroStep) -> Bool {
        if skipped.contains(step.id) { return true }
        if case .permission = step.kind { return answers[step.id] != nil }
        guard step.isRequired else { return true }
        switch (step.kind, answers[step.id]) {
        case (.text(_, _, let isValid), .text(let text)): return isValid(text)
        case (.choice, .choice(let ids)): return !ids.isEmpty
        case (.custom, .some): return true
        default: return false
        }
    }

    /// The step's artwork, or the shape its current answer turns it into.
    func artwork(for step: IntroStep) -> IntroArtwork? {
        switch (step.kind, answers[step.id]) {
        case (.choice(let options, _, _), .choice(let ids)):
            // With several selected, show the last in the list so the stage still reacts.
            if let symbol = options.last(where: { ids.contains($0.id) && $0.symbol != nil })?.symbol {
                return .symbol(symbol)
            }
        case (.text(_, true, _), .text(let text)):
            if let initial = text.first { return .text(String(initial).uppercased()) }
        case (.number(_, _, _, let label), _):
            return .text(label(number(for: step) ?? 0))
        default: break
        }
        return step.artwork
    }

    /// The value a number step shows, which is its starting value until someone changes it.
    func number(for step: IntroStep) -> Double? {
        guard case .number(_, _, let initial, _) = step.kind else { return nil }
        if case .text(let text) = answers[step.id], let value = Double(text) { return value }
        return initial
    }

    // MARK: Changing

    func start() {
        if phase == .splash { onEvent(.splashShown) } else if phase == .steps { reportStep() }
    }

    func finishSplash() {
        guard phase == .splash else { return }
        if steps.isEmpty {
            phase = .leaving
        } else {
            phase = .steps
            reportStep()
        }
    }

    /// Called by the pager when a swipe or a programmatic scroll settles on a step.
    func moved(to id: String) {
        guard phase == .steps, let index = reachableSteps.firstIndex(where: { $0.id == id }), index != currentIndex else { return }
        acceptNumbers(before: index)
        currentIndex = index
        reportStep()
    }

    func setAnswer(_ answer: IntroAnswer?, for step: IntroStep) {
        guard phase == .steps else { return }
        if case .text(let text) = answer {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            answers[step.id] = trimmed.isEmpty ? nil : .text(trimmed)
        } else {
            answers[step.id] = answer
        }
    }

    func toggle(_ option: IntroOption, in step: IntroStep) {
        guard case .choice(_, let selection, _) = step.kind else { return }
        var ids: Set<String> = if case .choice(let current) = answers[step.id] { current } else { [] }
        switch selection {
        case .single:
            ids = ids == [option.id] && !step.isRequired ? [] : [option.id]
        case .multiple(let limit):
            if ids.remove(option.id) == nil {
                guard ids.count < limit ?? .max else { return }
                ids.insert(option.id)
            }
        }
        setAnswer(ids.isEmpty ? nil : .choice(ids), for: step)
    }

    /// The main button. Asks for the permission first when the step has one.
    func advance() async {
        guard phase == .steps, canContinue, let step = currentStep else { return }
        if case .scene(let part) = step.kind, part.proceed() { return }
        if case .permission(let request) = step.kind, answers[step.id] == nil {
            isRequestingPermission = true
            let granted = await request()
            guard phase == .steps else { return isRequestingPermission = false }
            answers[step.id] = .permission(granted: granted)
            onEvent(.permissionAnswered(id: step.id, granted: granted))
            // The next step may only exist now. The pager needs a moment to lay it out before it can go there.
            if !isLastStep { try? await Task.sleep(for: .milliseconds(60)) }
            isRequestingPermission = false
            guard phase == .steps else { return }
        }
        acceptNumbers(before: currentIndex + 1)
        if isLastStep {
            leave(.completed)
        } else {
            currentIndex += 1
            reportStep()
        }
    }

    func back() {
        guard phase == .steps, currentIndex > 0, !isRequestingPermission else { return }
        currentIndex -= 1
        reportStep()
    }

    /// Goes to the next question that must be answered, or ends the flow if there is none.
    func skip() {
        guard phase == .steps, canSkip, let step = currentStep else { return }
        onEvent(.skipped(id: step.id))
        guard let target = steps.indices.first(where: { $0 > currentIndex && steps[$0].isRequired && !isSatisfied(steps[$0]) }) else {
            leave(.skipped)
            return
        }
        skipped.formUnion(steps[currentIndex..<target].filter { !isSatisfied($0) }.map(\.id))
        currentIndex = target
        reportStep()
    }

    func finishLeaving() {
        if phase == .leaving { phase = .done }
    }

    /// Moving on from an untouched slider accepts the value it shows. Skipping it does not.
    private func acceptNumbers(before index: Int) {
        guard index > currentIndex else { return }
        for step in steps[currentIndex..<index] where answers[step.id] == nil {
            if let value = number(for: step) { setNumber(value, for: step) }
        }
    }

    func setNumber(_ value: Double, for step: IntroStep) {
        setAnswer(.text(value == value.rounded() ? String(Int(value)) : String(value)), for: step)
    }

    private func leave(_ outcome: IntroResult.Outcome) {
        configuration.persistence.setSeenVersion(configuration.id, configuration.version)
        let result = IntroResult(outcome: outcome, answers: answers)
        phase = .leaving
        onEvent(.finished(result))
        onFinish(result)
    }

    private func reportStep() {
        if let step = currentStep { onEvent(.stepViewed(id: step.id, index: currentIndex)) }
    }
}
