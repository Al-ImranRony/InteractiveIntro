import SwiftUI

/// One screen of the flow.
public struct IntroStep: Identifiable, Sendable {
    /// How the particle stage takes part in a step.
    public enum Placement: Sendable {
        /// Large, above the text.
        case hero
        /// Small, leaving room for controls.
        case compact
        /// The particles spread out and dim behind the content.
        case dispersed
    }

    enum Kind: Sendable {
        case page
        case choice(options: [IntroOption], selection: IntroSelection, layout: IntroOptionLayout)
        case text(placeholder: LocalizedStringResource, morphsToInitial: Bool, isValid: @Sendable (String) -> Bool)
        case number(range: ClosedRange<Double>, step: Double, initial: Double, label: @Sendable (Double) -> String)
        case permission(request: @MainActor @Sendable () async -> Bool)
        case scene(SceneStep)
        case custom(showsControls: Bool, content: @MainActor @Sendable (IntroStepContext) -> AnyView)
    }

    public let id: String
    var kind: Kind
    public var title: LocalizedStringResource?
    public var message: LocalizedStringResource?
    public var artwork: IntroArtwork?
    public var placement: Placement
    public var isRequired: Bool
    /// `nil` uses the flow's own labels.
    public var buttonLabel: LocalizedStringResource?
    /// `nil` uses the theme's palette.
    public var palette: IntroPalette?
    public var colorScheme: ColorScheme?
    /// `nil` uses the theme's backdrop.
    public var backdrop: IntroBackdrop?
    /// Whether Skip is offered here, if the flow allows skipping at all.
    var isSkippable = true
    /// `nil` always shows the step.
    var condition: (@MainActor @Sendable (IntroResult) -> Bool)?
    /// The options of a choice step, and empty for any other.
    public var options: [IntroOption] {
        get { if case .choice(let options, _, _) = kind { options } else { [] } }
        set { if case .choice(_, let selection, let layout) = kind { kind = .choice(options: newValue, selection: selection, layout: layout) } }
    }

    /// Artwork, a headline and a sentence or two.
    public static func page(
        _ id: String,
        artwork: IntroArtwork?,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil
    ) -> IntroStep {
        IntroStep(id: id, kind: .page, title: title, message: message, artwork: artwork,
                  placement: artwork == nil ? .dispersed : .hero, isRequired: false)
    }

    /// A question with options. While an option with a symbol is selected, the stage takes its shape.
    public static func choice(
        _ id: String,
        artwork: IntroArtwork? = nil,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        options: [IntroOption],
        selection: IntroSelection = .single,
        layout: IntroOptionLayout = .list,
        isRequired: Bool = true
    ) -> IntroStep {
        IntroStep(id: id, kind: .choice(options: options, selection: selection, layout: layout), title: title,
                  message: message, artwork: artwork, placement: .compact, isRequired: isRequired)
    }

    /// A one-line text question.
    ///
    /// - Parameters:
    ///   - morphsToInitial: Shapes the stage into the first letter typed.
    ///   - isValid: Receives the trimmed text and decides whether the person can continue.
    public static func text(
        _ id: String,
        artwork: IntroArtwork? = nil,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        placeholder: LocalizedStringResource,
        morphsToInitial: Bool = true,
        isRequired: Bool = true,
        isValid: @escaping @Sendable (String) -> Bool = { !$0.isEmpty }
    ) -> IntroStep {
        IntroStep(id: id, kind: .text(placeholder: placeholder, morphsToInitial: morphsToInitial, isValid: isValid),
                  title: title, message: message, artwork: artwork, placement: .compact, isRequired: isRequired)
    }

    /// A number chosen with a slider. The stage is the number, and changes shape as the slider moves.
    ///
    /// Read the answer with ``IntroResult/number(_:)``.
    ///
    /// - Parameters:
    ///   - initial: Where the slider starts. Continuing without touching it gives this answer.
    ///   - label: How a value looks on the stage. Keep it to a few characters, such as "7" or "$50".
    public static func number(
        _ id: String,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        in range: ClosedRange<Double>,
        step: Double = 1,
        initial: Double,
        label: @escaping @Sendable (Double) -> String = { $0.formatted() }
    ) -> IntroStep {
        let initial = min(max(initial, range.lowerBound), range.upperBound)
        return IntroStep(id: id, kind: .number(range: range, step: step, initial: initial, label: label),
                         title: title, message: message, placement: .hero, isRequired: false)
    }

    /// Explains why a permission helps, then calls `request` when the person continues.
    ///
    /// There is deliberately no "Not now" button: App Review rejects screens that explain a permission
    /// and then let the person put off the system prompt. The flow moves on whatever they answer.
    ///
    /// - Parameter request: Shows the system prompt and returns whether access was granted.
    public static func permission(
        _ id: String,
        artwork: IntroArtwork,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        request: @escaping @MainActor @Sendable () async -> Bool
    ) -> IntroStep {
        IntroStep(id: id, kind: .permission(request: request), title: title, message: message,
                  artwork: artwork, placement: .hero, isRequired: false)
    }

    /// Your own view, such as a sign-in form or a paywall.
    ///
    /// - Parameters:
    ///   - isRequired: Blocks the flow until the view sets `context.answer`.
    ///   - showsControls: Set to `false` when your view calls `context.advance()` itself.
    public static func custom<Content: View>(
        _ id: String,
        artwork: IntroArtwork? = nil,
        placement: Placement = .dispersed,
        isRequired: Bool = false,
        showsControls: Bool = true,
        @ViewBuilder content: @escaping @MainActor @Sendable (IntroStepContext) -> Content
    ) -> IntroStep {
        IntroStep(id: id, kind: .custom(showsControls: showsControls) { AnyView(content($0)) },
                  artwork: artwork, placement: placement, isRequired: isRequired)
    }

    // MARK: Adjustments

    public func placement(_ placement: Placement) -> IntroStep { with { $0.placement = placement } }

    public func buttonLabel(_ label: LocalizedStringResource) -> IntroStep { with { $0.buttonLabel = label } }

    /// Recolors the flow while this step is shown.
    ///
    /// - Parameter colorScheme: Set this when the step's background is light and the theme's is dark, or
    ///   the reverse, so the status bar stays readable.
    public func palette(_ palette: IntroPalette, colorScheme: ColorScheme? = nil) -> IntroStep {
        with {
            $0.palette = palette
            $0.colorScheme = colorScheme
        }
    }

    /// Leaves Skip out on this step, for example on a question that comes after the introduction.
    public func skippable(_ isSkippable: Bool) -> IntroStep { with { $0.isSkippable = isSkippable } }

    /// Shows the step only if the answers so far call for it. Until then it is not counted in the progress.
    public func shown(when condition: @escaping @MainActor @Sendable (_ answers: IntroResult) -> Bool) -> IntroStep { with { $0.condition = condition } }

    public func backdrop(_ backdrop: IntroBackdrop) -> IntroStep { with { $0.backdrop = backdrop } }

    private func with(_ change: (inout IntroStep) -> Void) -> IntroStep {
        var copy = self
        change(&copy)
        return copy
    }
}

public struct IntroOption: Identifiable, Sendable {
    public let id: String
    public var title: LocalizedStringResource
    public var detail: LocalizedStringResource?
    /// An SF Symbol name.
    public var symbol: String?

    public init(_ id: String, title: LocalizedStringResource, detail: LocalizedStringResource? = nil, symbol: String? = nil) {
        self.id = id
        self.title = title
        self.detail = detail
        self.symbol = symbol
    }
}

public enum IntroSelection: Sendable, Equatable {
    case single
    /// Any number of options, up to `limit` if given.
    case multiple(limit: Int? = nil)
}

public enum IntroOptionLayout: Sendable {
    case list
    /// Two columns. Becomes a list at accessibility text sizes.
    case grid
}

/// What a custom step can see and do.
@MainActor
public struct IntroStepContext {
    /// Whether this is the step on screen.
    public let isActive: Bool
    public let theme: IntroTheme
    /// The colors for this step.
    public let palette: IntroPalette
    /// This step's answer. Setting it satisfies a required step.
    @Binding public var answer: IntroAnswer?
    /// All answers so far.
    public let answers: IntroResult
    /// Moves to the next step, or ends the flow from the last one.
    public let advance: @MainActor () -> Void
}
