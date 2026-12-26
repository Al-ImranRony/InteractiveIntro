import SwiftUI

/// The steps with their controls.
struct StepsView: View {
    let model: IntroModel
    let progress: StageProgress
    /// Until the splash animation has landed, the pager leaves the stage alone.
    let isHandedOver: Bool
    /// False behind the splash.
    let isReadable: Bool

    private var theme: IntroTheme { model.configuration.theme }
    private var palette: IntroPalette { model.palette(for: model.currentStep) }

    var body: some View {
        VStack(spacing: 0) {
            controls(IntroHeader(model: model, progress: progress, palette: palette))
            StepPager(model: model, progress: progress, isHandedOver: isHandedOver)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { progress.content = $0 }
            controls(IntroFooter(model: model, progress: progress, palette: palette))
        }
        .readable(isReadable)
        .animation(.smooth(duration: 0.35), value: model.currentIndex)
        .sensoryFeedback(.selection, trigger: model.currentIndex) { _, _ in theme.haptics }
        .sensoryFeedback(.impact(weight: .light), trigger: model.answers) { _, _ in
            // Only for options and sliders. Typing already has the keyboard's own feedback.
            switch model.currentStep?.kind {
            case .choice, .number: theme.haptics
            default: false
            }
        }
    }

    /// Behind the splash the buttons only hold their place. UI tests can find even a button that is hidden
    /// from accessibility, and would tap it before it is there.
    @ViewBuilder
    private func controls(_ content: some View) -> some View {
        if isReadable { content } else { content.hidden() }
    }
}

private struct StepPager: View {
    let model: IntroModel
    let progress: StageProgress
    let isHandedOver: Bool
    @State private var page = 0.0

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(model.reachableSteps) { step in
                        StepView(model: model, step: step, progress: progress)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .readable(step.id == model.currentStep?.id)
                    }
                }
                .scrollTargetLayout()
                .onGeometryChange(for: Double.self) { [layoutDirection, width = proxy.size.width] content in
                    let frame = content.frame(in: .scrollView(axis: .horizontal))
                    guard width > 0 else { return 0 }
                    return Double((layoutDirection == .rightToLeft ? frame.maxX - width : -frame.minX) / width)
                } action: { newPage in
                    page = newPage
                    if isHandedOver { progress.position = position(for: newPage) }
                }
            }
            .onChange(of: isHandedOver) {
                // Continue may have been tapped while the splash animation was still landing.
                let target = position(for: page)
                if abs(target - progress.position) > 0.01 { withAnimation(.smooth(duration: 0.6)) { progress.position = target } }
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .scrollPosition(id: Binding(get: { model.currentStep?.id }, set: { if let id = $0 { model.moved(to: id) } }))
            .animation(reduceMotion ? nil : .smooth(duration: 0.65), value: model.currentIndex)
            .scrollDisabled(!isHandedOver || model.isRequestingPermission || model.isHeld)
        }
    }

    /// Pulling back past the first step only hints at the logo behind it.
    private func position(for page: Double) -> Double {
        2 + (page < 0 ? page * 0.4 : min(page, Double(model.steps.count - 1)))
    }
}

private struct IntroHeader: View {
    let model: IntroModel
    let progress: StageProgress
    let palette: IntroPalette

    private var configuration: IntroConfiguration { model.configuration }

    var body: some View {
        HStack(spacing: 12) {
            Button { model.back() } label: {
                Image(systemName: "chevron.backward").font(.body.weight(.semibold)).dynamicTypeSize(...DynamicTypeSize.accessibility1).frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel(Text(configuration.labels.back))
            .accessibilityIdentifier("intro.back")
            .shown(model.currentIndex > 0)

            Group {
                switch configuration.theme.progress {
                case .bar:
                    BarProgress(count: model.steps.count, progress: progress, palette: palette).introProgressAccessibility(model)
                case .counter:
                    Text(verbatim: "\(model.currentIndex + 1)/\(model.steps.count)")
                        .font(configuration.theme.typography.caption.monospacedDigit())
                        .contentTransition(.numericText())
                        .introProgressAccessibility(model)
                // The footer has the dots.
                case .dots: Color.clear.frame(height: 1)
                case .none: Color.clear.frame(height: 1).introProgressAccessibility(model)
                }
            }
            .frame(maxWidth: .infinity)

            Button { model.skip() } label: {
                Text(configuration.labels.skip)
                    .font(configuration.theme.typography.caption.weight(.semibold))
                    .lineLimit(1)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("intro.skip")
            .shown(model.canSkip)
        }
        .buttonStyle(.plain)
        .foregroundStyle(palette.ink)
        .padding(.leading, 12)
        .padding(.trailing, 20)
        .frame(minHeight: 52)
    }
}

private struct IntroFooter: View {
    let model: IntroModel
    let progress: StageProgress
    let palette: IntroPalette

    private var configuration: IntroConfiguration { model.configuration }

    private var showsButton: Bool {
        if case .custom(showsControls: false, _) = model.currentStep?.kind { false } else { true }
    }

    private var label: LocalizedStringResource {
        // A permission step leads to the system prompt, so it always reads as a step forward.
        if case .permission = model.currentStep?.kind { return model.currentStep?.buttonLabel ?? configuration.labels.next }
        return model.currentStep?.buttonLabel ?? (model.isLastStep ? configuration.labels.finish : configuration.labels.next)
    }

    var body: some View {
        VStack(spacing: 18) {
            if case .dots = configuration.theme.progress {
                DotProgress(count: model.steps.count, progress: progress, palette: palette).introProgressAccessibility(model)
            }
            Button { Task { await model.advance() } } label: {
                Text(label).contentTransition(.opacity).frame(maxWidth: .infinity)
            }
            .buttonStyle(IntroButtonStyle(theme: configuration.theme, palette: palette))
            .disabled(!model.canContinue)
            .keyboardShortcut(.defaultAction)
            .accessibilityIdentifier("intro.continue")
            .shown(showsButton)
        }
        .frame(maxWidth: StageLayout.maximumTextWidth)
        .padding(.horizontal, StageLayout.margin)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity)
    }
}
