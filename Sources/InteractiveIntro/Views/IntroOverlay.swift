import SwiftUI

/// Values that change on every frame, kept apart from the model so only the layers that need them redraw.
@MainActor
@Observable
final class StageProgress {
    /// 0 is dust, 1 the logo, 2 the first step.
    var position: Double = 0
    var exit: Double = 0
    /// The full-screen area, in global coordinates.
    var container = CGRect.zero
    /// The area between the controls, in global coordinates.
    var content = CGRect.zero

    /// The pager's own progress: 0 is the first step.
    var stepProgress: Double { max(0, position - 2) }
}

/// Everything drawn on top of the app while a flow is playing.
struct IntroOverlay: View {
    let model: IntroModel

    @State private var progress = StageProgress()
    @State private var library: ArtworkLibrary
    @State private var showsTitle = false
    @State private var isHandedOver = false
    /// Set once the first step has started to fade in, so VoiceOver never lands on something invisible.
    @State private var isReadable = false
    /// Set a moment after the flow ends, once the app's own screen has been built.
    @State private var isFlyingApart = false
    @GestureState private var touch: CGPoint?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: IntroModel) {
        self.model = model
        _library = State(initialValue: ArtworkLibrary(theme: model.configuration.theme))
    }

    private var configuration: IntroConfiguration { model.configuration }

    var body: some View {
        ZStack {
            if let splash = configuration.splash, model.showsSplash, model.phase == .splash {
                SplashTitle(splash: splash, theme: configuration.theme, isShown: showsTitle, progress: progress)
                    .transition(.opacity.animation(.easeOut(duration: 0.3)))
            }
            if !model.steps.isEmpty {
                // Built behind the splash before anything moves. Built at the handover, it would hold up the particles.
                let isShown = model.phase == .steps || (model.phase == .leaving && !isFlyingApart)
                StepsView(model: model, progress: progress, isHandedOver: isHandedOver,
                          isReadable: isReadable)
                    .opacity(isShown ? 1 : 0)
                    .animation(isShown ? .easeOut(duration: 0.6).delay(0.35) : .easeOut(duration: 0.25), value: isShown)
                    .allowsHitTesting(model.phase == .steps)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            StageBackground(model: model, progress: progress, library: library, touch: touch)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { progress.container = $0 }
                .ignoresSafeArea()
        }
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .updating($touch) { value, state, _ in state = value.location },
            including: respondsToTouch ? .all : .subviews
        )
        .allowsHitTesting(model.phase != .leaving)
        .task { await play() }
        .task(id: currentArtwork?.key) {
            // Answers can turn the stage into shapes that no step declares.
            if let artwork = currentArtwork, let step = model.currentStep { await library.load(artwork, step.detail) }
        }
        .task(id: model.phase == .leaving) {
            if model.phase == .leaving { await leave() }
        }
    }

    /// Off where there may be a slider: on iOS 18 this gesture takes touches away from native controls.
    private var respondsToTouch: Bool {
        if model.phase == .steps {
            switch model.currentStep?.kind {
            case .custom, .scene, .number: return false
            default: break
            }
        }
        return configuration.theme.particles.respondsToTouch
    }

    private var currentArtwork: IntroArtwork? { model.currentStep.flatMap(model.artwork(for:)) }

    private func play() async {
        model.start()
        guard model.showsSplash, let splash = configuration.splash else {
            withAnimation(.smooth(duration: reduceMotion ? 0.3 : 1.2)) { progress.position = 2 }
            isReadable = true
            isHandedOver = true
            await loadSteps()
            await loadOptions()
            return
        }

        async let hold: Void = SplashHold.wait(
            minimum: splash.minimumDuration, maximum: splash.maximumDuration, prepare: splash.prepare
        )
        await library.load(splash.mark, .full)
        withAnimation(.smooth(duration: reduceMotion ? 0.4 : 1.3)) { progress.position = 1 }
        async let artwork: Void = loadSteps()
        try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 0.75))
        showsTitle = true
        await hold
        await artwork
        guard !Task.isCancelled else { return }

        model.finishSplash()
        guard model.phase == .steps else { return }
        withAnimation(.smooth(duration: reduceMotion ? 0.3 : 1.2)) { progress.position = 2 }
        try? await Task.sleep(for: .seconds(0.36))
        isReadable = true
        if !reduceMotion { try? await Task.sleep(for: .seconds(0.54)) }
        isHandedOver = true
        await loadOptions()
    }

    private func loadSteps() async {
        for run in SceneRun.runs(of: model.allSteps) { await run.scene.prepare() }
        for step in model.allSteps {
            if let artwork = model.artwork(for: step) { await library.load(artwork, step.detail) }
        }
    }

    /// Shapes that answers can bring up are sampled ahead of time, so the stage reacts at once.
    private func loadOptions() async {
        for step in model.steps {
            switch step.kind {
            case .choice(let options, _, _):
                for symbol in options.compactMap(\.symbol) { await library.load(.symbol(symbol), step.detail, scale: 2) }
            case .number(let range, let stride, _, let label):
                let values = Array(Swift.stride(from: range.lowerBound, through: range.upperBound, by: stride))
                // Longer sliders are sampled as they move.
                guard values.count <= 31 else { continue }
                for value in values { await library.load(.text(label(value)), step.detail, scale: 2) }
            default: break
            }
        }
    }

    private func leave() async {
        // The app's screen is being built right now. Wait for that, so it cannot hold up the animation.
        try? await Task.sleep(for: .milliseconds(50))
        isFlyingApart = true
        let duration = reduceMotion ? 0.35 : 0.9
        withAnimation(reduceMotion ? .easeOut(duration: duration) : .easeIn(duration: duration)) { progress.exit = 1 }
        try? await Task.sleep(for: .seconds(duration))
        model.finishLeaving()
    }
}
