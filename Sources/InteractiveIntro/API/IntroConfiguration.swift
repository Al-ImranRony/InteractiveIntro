import SwiftUI

/// Everything one splash → intro → onboarding sequence needs.
///
/// Describe the flow once, then attach it with ``SwiftUICore/View/introFlow(_:onEvent:onFinish:)``
/// or wrap your root view in ``IntroFlow``.
public struct IntroConfiguration: Sendable {
    /// Identifies this flow when remembering that it has been seen.
    public var id: String
    /// Raise this to show the steps again to people who have already seen them.
    public var version: Int
    public var theme: IntroTheme
    /// `nil` starts directly with the first step.
    public var splash: IntroSplash?
    /// Leave empty for a splash on its own.
    public var steps: [IntroStep]
    /// Shows a Skip button on steps that can be skipped.
    public var allowsSkipping: Bool
    public var labels: IntroLabels
    public var persistence: IntroPersistence

    public init(
        id: String,
        version: Int = 1,
        theme: IntroTheme = IntroTheme(),
        splash: IntroSplash? = nil,
        steps: [IntroStep] = [],
        allowsSkipping: Bool = true,
        labels: IntroLabels = IntroLabels(),
        persistence: IntroPersistence = .standard
    ) {
        self.id = id
        self.version = version
        self.theme = theme
        self.splash = splash
        self.steps = steps
        self.allowsSkipping = allowsSkipping
        self.labels = labels
        self.persistence = persistence
    }
}

/// The opening moment, where particles gather into the app's logo.
public struct IntroSplash: Sendable {
    public enum TitleReveal: Sendable {
        /// A soft edge wipes across the title.
        case sweep
        /// The title types itself, with a cursor.
        case typewriter
        case fade
    }

    public enum Frequency: Sendable {
        case everyLaunch
        /// Only when the steps are also shown.
        case withSteps
    }

    public var mark: IntroArtwork
    public var title: LocalizedStringResource?
    public var tagline: LocalizedStringResource?
    public var titleReveal: TitleReveal
    public var frequency: Frequency
    /// Swaps the gathered particles for the real, sharp logo once they have arrived.
    public var resolvesToArtwork: Bool
    /// The splash stays at least this long.
    public var minimumDuration: Duration
    /// The splash never waits for `prepare` longer than this.
    public var maximumDuration: Duration
    /// Launch work to finish behind the splash, such as restoring a session.
    /// If it is still running at `maximumDuration` it carries on in the background.
    public var prepare: (@MainActor @Sendable () async -> Void)?

    public init(
        mark: IntroArtwork,
        title: LocalizedStringResource? = nil,
        tagline: LocalizedStringResource? = nil,
        titleReveal: TitleReveal = .sweep,
        frequency: Frequency = .everyLaunch,
        resolvesToArtwork: Bool = true,
        minimumDuration: Duration = .seconds(2.2),
        maximumDuration: Duration = .seconds(8),
        prepare: (@MainActor @Sendable () async -> Void)? = nil
    ) {
        self.mark = mark
        self.title = title
        self.tagline = tagline
        self.titleReveal = titleReveal
        self.frequency = frequency
        self.resolvesToArtwork = resolvesToArtwork
        self.minimumDuration = minimumDuration
        self.maximumDuration = maximumDuration
        self.prepare = prepare
    }
}

/// The module's own wording. The defaults are looked up in your app's string catalog, so they can be
/// translated there or replaced here.
public struct IntroLabels: Sendable {
    public var next: LocalizedStringResource
    public var finish: LocalizedStringResource
    public var skip: LocalizedStringResource
    public var back: LocalizedStringResource
    /// Read by VoiceOver for the progress indicator, with the current step and the total.
    public var progress: @Sendable (Int, Int) -> LocalizedStringResource

    public init(
        next: LocalizedStringResource = "Continue",
        finish: LocalizedStringResource = "Get started",
        skip: LocalizedStringResource = "Skip",
        back: LocalizedStringResource = "Back",
        progress: @escaping @Sendable (Int, Int) -> LocalizedStringResource = { "Step \($0) of \($1)" }
    ) {
        self.next = next
        self.finish = finish
        self.skip = skip
        self.back = back
        self.progress = progress
    }
}
