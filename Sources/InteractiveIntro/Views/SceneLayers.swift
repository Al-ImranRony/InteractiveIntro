import SwiftUI

/// Every scene in the flow, driven by the stage position. They stay mounted, so none is built mid-swipe.
struct SceneLayers: View, Animatable {
    let runs: [SceneRun]
    let area: CGRect
    let answers: IntroResult
    let theme: IntroTheme
    let isPaused: Bool
    var position: Double

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        ForEach(runs) { run in
            // The first two stops of the stage belong to the splash.
            let progress = position - 2 - Double(run.steps.lowerBound)
            let isVisible = progress > -1 && progress < Double(run.steps.count)
            // One step away it is drawn once, next to invisibly, so its pictures reach the GPU while nothing moves.
            let isNext = progress == -1
            run.scene.content(IntroSceneContext(
                progress: progress, lastStep: run.steps.count - 1, area: area, answers: answers, isPaused: isPaused || !isVisible, theme: theme
            ))
            .opacity(isVisible || isNext ? 1 : 0)
        }
    }
}
