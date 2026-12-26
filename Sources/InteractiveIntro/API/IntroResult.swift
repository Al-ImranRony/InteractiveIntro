/// A person's answer to one step.
public enum IntroAnswer: Sendable, Equatable {
    case choice(Set<String>)
    case text(String)
    case permission(granted: Bool)
}

/// What a finished flow hands back.
public struct IntroResult: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable { case completed, skipped }

    public let outcome: Outcome
    /// Answers by step id.
    public let answers: [String: IntroAnswer]

    public init(outcome: Outcome, answers: [String: IntroAnswer]) {
        self.outcome = outcome
        self.answers = answers
    }

    /// The selected option ids, or an empty set if the question was not answered.
    public func choices(_ stepID: String) -> Set<String> {
        if case .choice(let ids) = answers[stepID] { ids } else { [] }
    }

    public func text(_ stepID: String) -> String? {
        if case .text(let text) = answers[stepID] { text } else { nil }
    }

    /// The answer to a number step. Also reads any text answer that is a plain number.
    public func number(_ stepID: String) -> Double? { text(stepID).flatMap(Double.init) }

    /// `nil` if the permission was never requested.
    public func isGranted(_ stepID: String) -> Bool? {
        if case .permission(let granted) = answers[stepID] { granted } else { nil }
    }
}

/// Moments worth sending to analytics.
public enum IntroEvent: Sendable, Equatable {
    case splashShown
    case stepViewed(id: String, index: Int)
    case permissionAnswered(id: String, granted: Bool)
    /// Skip was tapped on this step.
    case skipped(id: String)
    case finished(IntroResult)
}
