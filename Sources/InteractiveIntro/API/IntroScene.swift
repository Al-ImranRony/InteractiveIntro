import SwiftUI

/// A small, playable version of your product, drawn behind the steps that show it.
///
/// Neighboring steps with the same scene share one live view, so swiping from one to the next can scrub
/// a change instead of turning a page. Everything follows `IntroSceneContext.progress`.
public struct IntroScene: Identifiable, Sendable {
    public let id: String
    let prepare: @MainActor @Sendable () async -> Void
    let content: @MainActor @Sendable (IntroSceneContext) -> AnyView

    /// - Parameters:
    ///   - prepare: Loads what the scene needs. It runs behind the splash.
    ///   - content: Fills the screen. It is called for every frame of a swipe, so keep it light.
    public init(
        id: String,
        prepare: @escaping @MainActor @Sendable () async -> Void = {},
        @ViewBuilder content: @escaping @MainActor @Sendable (IntroSceneContext) -> some View
    ) {
        self.id = id
        self.prepare = prepare
        self.content = { AnyView(content($0)) }
    }
}

/// What a scene needs to draw itself.
@MainActor
public struct IntroSceneContext {
    /// 0 on the scene's first step, 1 on its second, and so on. It runs from -1 to 0 as the scene arrives,
    /// and one past its last step as it leaves. At exactly -1 the scene is still out of sight, and drawing its
    /// pictures almost transparently then keeps the arrival smooth.
    public let progress: Double
    /// The index of the scene's last step.
    public let lastStep: Int
    /// The room above the text, or beside it on a wide screen, in the scene's own coordinates.
    public let area: CGRect
    /// The answers so far.
    public let answers: IntroResult
    /// True while the scene is off screen or the app is in the background.
    public let isPaused: Bool
    public let theme: IntroTheme
}

/// How one step takes part in a scene.
struct SceneStep: Sendable {
    var scene: IntroScene
    /// While true a swipe belongs to the scene, not to the pager.
    var isHeld: @MainActor @Sendable () -> Bool = { false }
    /// Runs when the main button is tapped. Returns true if the scene used the tap itself.
    var proceed: @MainActor @Sendable () -> Bool = { false }
    /// Laid over the scene's area: gestures, hints and the description for VoiceOver.
    var controls: @MainActor @Sendable (IntroStepContext) -> AnyView = { _ in AnyView(EmptyView()) }
}

extension IntroStep {
    /// A step whose picture is a playable scene.
    ///
    /// - Parameters:
    ///   - isHeld: While true, swipes belong to the scene and do not turn the page.
    ///   - proceed: Runs when the main button is tapped. Return true if the scene used the tap, so that
    ///     people who miss a gesture still see what it does.
    ///   - controls: Lies over the scene's area. Put gestures and an accessibility label here.
    public static func scene(
        _ id: String,
        _ scene: IntroScene,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        isHeld: @escaping @MainActor @Sendable () -> Bool = { false },
        proceed: @escaping @MainActor @Sendable () -> Bool = { false },
        @ViewBuilder controls: @escaping @MainActor @Sendable (IntroStepContext) -> some View
    ) -> IntroStep {
        let part = SceneStep(scene: scene, isHeld: isHeld, proceed: proceed) { AnyView(controls($0)) }
        return IntroStep(id: id, kind: .scene(part), title: title, message: message, artwork: nil, placement: .hero, isRequired: false)
    }
}

/// Neighboring steps that share a scene.
struct SceneRun: Identifiable {
    let scene: IntroScene
    let steps: ClosedRange<Int>
    var id: String { scene.id }

    static func runs(of steps: [IntroStep]) -> [SceneRun] {
        steps.indices.reduce(into: []) { runs, index in
            guard case .scene(let part) = steps[index].kind else { return }
            if let last = runs.last, last.id == part.scene.id, last.steps.upperBound == index - 1 {
                runs[runs.count - 1] = SceneRun(scene: last.scene, steps: last.steps.lowerBound...index)
            } else {
                runs.append(SceneRun(scene: part.scene, steps: index...index))
            }
        }
    }
}
