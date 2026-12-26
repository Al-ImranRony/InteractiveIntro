import SwiftUI

/// Plays a splash, intro and onboarding, then reveals your app.
///
/// On a first run your content is created when the flow ends. When only the splash shows, it is
/// created straight away so it can load behind it.
public struct IntroFlow<Content: View>: View {
    @State private var model: IntroModel
    private let onEvent: @MainActor (IntroEvent) -> Void
    private let onFinish: @MainActor (IntroResult) -> Void
    private let content: Content

    public init(
        _ configuration: IntroConfiguration,
        onEvent: @escaping @MainActor (IntroEvent) -> Void = { _ in },
        onFinish: @escaping @MainActor (IntroResult) -> Void = { _ in },
        @ViewBuilder content: () -> Content
    ) {
        _model = State(initialValue: IntroModel(configuration))
        self.onEvent = onEvent
        self.onFinish = onFinish
        self.content = content()
    }

    public var body: some View {
        ZStack {
            if model.mountsContent {
                content.accessibilityHidden(model.phase != .done && model.phase != .leaving)
            }
            if model.phase != .done {
                IntroOverlay(model: model)
                    .preferredColorScheme(model.currentStep?.colorScheme ?? model.configuration.theme.colorScheme)
            }
        }
        .onAppear {
            model.onEvent = onEvent
            model.onFinish = onFinish
        }
    }
}

extension View {
    /// Plays an intro flow before this view.
    ///
    /// ```swift
    /// WindowGroup {
    ///     HomeView().introFlow(.myApp) { result in
    ///         profile.goals = result.choices("goals")
    ///     }
    /// }
    /// ```
    public func introFlow(
        _ configuration: IntroConfiguration,
        onEvent: @escaping @MainActor (IntroEvent) -> Void = { _ in },
        onFinish: @escaping @MainActor (IntroResult) -> Void = { _ in }
    ) -> some View {
        IntroFlow(configuration, onEvent: onEvent, onFinish: onFinish) { self }
    }
}
