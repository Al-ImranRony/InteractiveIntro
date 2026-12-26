import SwiftUI

/// One page of the pager. The artwork is drawn by the stage behind it, so this leaves room for it.
struct StepView: View {
    let model: IntroModel
    let step: IntroStep
    let progress: StageProgress

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var theme: IntroTheme { model.configuration.theme }
    private var palette: IntroPalette { model.palette(for: step) }

    var body: some View {
        let layout = StageLayout(progress, theme: theme, layoutDirection: layoutDirection, dynamicTypeSize: dynamicTypeSize)
        if case .custom(_, let content) = step.kind {
            content(context)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, layout.reservedHeight(for: step.placement))
                .padding(.leading, layout.reservedWidth(for: step.placement))
        } else {
            VStack(spacing: 0) {
                Color.clear.frame(height: layout.reservedHeight(for: step.placement))
                GeometryReader { proxy in
                    ScrollView(.vertical) {
                        StepBody(model: model, step: step, theme: theme, palette: palette)
                            .padding(.horizontal, StageLayout.sideMargin(for: proxy.size.width))
                            .padding(.top, 8)
                            .padding(.bottom, 16)
                            // Without artwork above it, text sits low, where backdrops are darkest.
                            .frame(minHeight: layout.isWide || step.placement == .dispersed ? proxy.size.height : 0,
                                   alignment: layout.isWide ? .center : .bottom)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .mask {
                        VStack(spacing: 0) {
                            Color.black
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 16)
                        }
                    }
                }
            }
            .padding(.leading, layout.reservedWidth(for: step.placement))
            .overlay(alignment: .topLeading) {
                if case .scene(let part) = step.kind {
                    part.controls(context).frame(width: layout.scene.width, height: layout.scene.height)
                }
            }
        }
    }

    private var context: IntroStepContext {
        IntroStepContext(
            isActive: model.phase != .splash && model.currentStep?.id == step.id,
            theme: theme,
            palette: palette,
            answer: Binding(get: { model.answers[step.id] }, set: { model.setAnswer($0, for: step) }),
            answers: model.answersSoFar,
            advance: { Task { await model.advance() } }
        )
    }
}

private struct StepBody: View {
    let model: IntroModel
    let step: IntroStep
    let theme: IntroTheme
    let palette: IntroPalette

    private var isCentered: Bool { theme.alignment == .center }

    var body: some View {
        VStack(alignment: isCentered ? .center : .leading, spacing: 14) {
            if let title = step.title {
                Text(title)
                    .font(theme.typography.title)
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("intro.title.\(step.id)")
                    .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
                    .drifting(60)
            }
            if let message = step.message {
                Text(message)
                    .font(theme.typography.body)
                    .foregroundStyle(palette.secondaryInk)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
                    .drifting(120)
            }
            switch step.kind {
            case .choice(let options, let selection, let layout):
                ChoiceList(model: model, step: step, options: options, selection: selection, layout: layout, theme: theme, palette: palette)
                    .padding(.top, 10)
            case .text(let placeholder, _, _):
                AnswerField(model: model, step: step, placeholder: placeholder, theme: theme, palette: palette)
                    .padding(.top, 10)
            case .number(let range, let stride, _, let label):
                NumberSlider(model: model, step: step, range: range, stride: stride, label: label, theme: theme, palette: palette)
                    .padding(.top, 10)
            case .page, .permission, .scene, .custom:
                EmptyView()
            }
        }
        .multilineTextAlignment(isCentered ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ChoiceList: View {
    let model: IntroModel
    let step: IntroStep
    let options: [IntroOption]
    let selection: IntroSelection
    let layout: IntroOptionLayout
    let theme: IntroTheme
    let palette: IntroPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let columns = layout == .grid && !dynamicTypeSize.isAccessibilitySize ? 2 : 1
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
            ForEach(options) { option in
                Button { model.toggle(option, in: step) } label: {
                    OptionLabel(option: option, isSelected: isSelected(option), isTile: columns == 2, theme: theme, palette: palette)
                }
                .buttonStyle(OptionButtonStyle())
                .accessibilityAddTraits(isSelected(option) ? .isSelected : [])
                .accessibilityIdentifier("intro.option.\(option.id)")
            }
        }
    }

    private func isSelected(_ option: IntroOption) -> Bool {
        if case .choice(let ids) = model.answers[step.id] { ids.contains(option.id) } else { false }
    }
}

private struct OptionLabel: View {
    let option: IntroOption
    let isSelected: Bool
    let isTile: Bool
    let theme: IntroTheme
    let palette: IntroPalette

    @ScaledMetric(relativeTo: .title3) private var iconSize = 30.0

    var body: some View {
        let stack = isTile ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 14))
        stack {
            if let symbol = option.symbol {
                Image(systemName: symbol).font(.title3.weight(.semibold)).frame(width: iconSize, height: iconSize, alignment: isTile ? .leading : .center)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(option.title).font(theme.typography.button)
                if let detail = option.detail {
                    Text(detail).font(theme.typography.caption).foregroundStyle(isSelected ? palette.onAccent : palette.secondaryInk)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(isSelected ? palette.onAccent : palette.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, isTile ? 16 : 13)
        .frame(minHeight: 60)
        .background(isSelected ? palette.accent : palette.surface, in: theme.controlShape.rowShape)
        .contentShape(theme.controlShape.rowShape)
        .animation(.smooth(duration: 0.25), value: isSelected)
    }
}

private struct OptionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

private struct AnswerField: View {
    let model: IntroModel
    let step: IntroStep
    let placeholder: LocalizedStringResource
    let theme: IntroTheme
    let palette: IntroPalette

    /// Kept separately because the model trims its copy, which would swallow spaces while typing.
    @State private var draft = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(text: $draft) { Text(placeholder).foregroundStyle(palette.secondaryInk) }
            .textFieldStyle(.plain)
            .font(theme.typography.button)
            .foregroundStyle(palette.ink)
            .tint(palette.accent)
            .submitLabel(.continue)
            .focused($isFocused)
            .padding(.horizontal, 18)
            .frame(minHeight: 60)
            .background(palette.surface, in: theme.controlShape.rowShape)
            .overlay { theme.controlShape.rowShape.stroke(palette.accent, lineWidth: 2).opacity(isFocused ? 1 : 0) }
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
            .onChange(of: draft) { model.setAnswer(.text(draft), for: step) }
            .onChange(of: model.currentIndex) { isFocused = false }
            .onSubmit { if model.canContinue { Task { await model.advance() } } }
            .accessibilityIdentifier("intro.field.\(step.id)")
    }
}

/// The slider under a number. The number itself is drawn by the stage.
private struct NumberSlider: View {
    let model: IntroModel
    let step: IntroStep
    let range: ClosedRange<Double>
    let stride: Double
    let label: @Sendable (Double) -> String
    let theme: IntroTheme
    let palette: IntroPalette

    var body: some View {
        let value = Binding(
            get: { model.number(for: step) ?? range.lowerBound },
            set: { if $0 != model.number(for: step) { model.setNumber($0, for: step) } }
        )
        VStack(spacing: 6) {
            Slider(value: value, in: range, step: stride) { step.title.map { Text($0) } }
                .tint(palette.accent)
                .accessibilityValue(Text(verbatim: label(value.wrappedValue)))
                .accessibilityIdentifier("intro.slider.\(step.id)")
            HStack {
                Text(verbatim: label(range.lowerBound))
                Spacer()
                Text(verbatim: label(range.upperBound))
            }
            .font(theme.typography.caption.monospacedDigit())
            .foregroundStyle(palette.secondaryInk)
            .accessibilityHidden(true)
        }
    }
}

private struct Drifting: ViewModifier {
    let distance: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.visualEffect { [distance, reduceMotion] effect, proxy in
            let width = proxy.bounds(of: .scrollView(axis: .horizontal))?.width ?? 1
            let middle = proxy.frame(in: .scrollView(axis: .horizontal)).midX
            let offset = width > 0 ? (middle - width / 2) / width : 0
            // Text beside the artwork is off-center at rest, so ignore small offsets.
            let distanceAway = max(0, abs(offset) - 0.25) / 0.75
            return effect
                .offset(x: reduceMotion ? 0 : (offset < 0 ? -1 : 1) * distanceAway * distance)
                .opacity(1 - distanceAway * 1.5)
        }
    }
}

private extension View {
    /// Trails behind the page as it scrolls, so lines of text separate and fade.
    func drifting(_ distance: CGFloat) -> some View { modifier(Drifting(distance: distance)) }
}
