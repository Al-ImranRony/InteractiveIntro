import SwiftUI

/// The module's main button. Use it in custom steps to match the rest of the flow.
public struct IntroButtonStyle: ButtonStyle {
    let theme: IntroTheme
    let palette: IntroPalette
    @Environment(\.isEnabled) private var isEnabled

    public init(theme: IntroTheme, palette: IntroPalette? = nil) {
        self.theme = theme
        self.palette = palette ?? theme.palette
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.typography.button)
            .multilineTextAlignment(.center)
            .foregroundStyle(isEnabled ? palette.onAccent : palette.ink.opacity(0.55))
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .frame(minHeight: 56)
            .background(isEnabled ? palette.accent : palette.ink.opacity(0.12), in: theme.controlShape.shape)
            .contentShape(theme.controlShape.shape)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
            .animation(.smooth(duration: 0.25), value: isEnabled)
    }
}

extension IntroTheme.ControlShape {
    var shape: AnyShape {
        switch self {
        case .capsule: AnyShape(Capsule())
        case .rounded(let radius): AnyShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        case .rectangle: AnyShape(Rectangle())
        }
    }

    /// The same character at the size of an option row, where a capsule would look odd.
    var rowShape: AnyShape {
        if case .capsule = self { AnyShape(RoundedRectangle(cornerRadius: 22, style: .continuous)) } else { shape }
    }
}

extension IntroTheme.ProgressStyle {
    var isInFooter: Bool {
        switch self {
        case .dots, .none: true
        case .bar, .counter: false
        }
    }
}

/// Dots that hand their width to each other as the finger moves.
struct DotProgress: View {
    let count: Int
    let progress: StageProgress
    let palette: IntroPalette

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                let nearness = max(0, 1 - abs(progress.stepProgress - Double(index)))
                Capsule()
                    .fill(palette.ink.opacity(0.22 + 0.78 * nearness))
                    .frame(width: 7 + 17 * nearness, height: 7)
            }
        }
    }
}

struct BarProgress: View {
    let count: Int
    let progress: StageProgress
    let palette: IntroPalette

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { index in
                let fill = min(max(progress.stepProgress - Double(index) + 1, 0), 1)
                Capsule()
                    .fill(palette.ink.opacity(0.2))
                    .overlay {
                        Capsule().fill(palette.ink).scaleEffect(x: fill, anchor: .leading)
                    }
                    .clipShape(Capsule())
                    .frame(height: 4)
            }
        }
    }
}

extension View {
    /// Keeps a control's space while hiding it from sight, touch and VoiceOver.
    func shown(_ isShown: Bool) -> some View {
        opacity(isShown ? 1 : 0).disabled(!isShown).modifier(Readable(isReadable: isShown))
    }

    /// Hides a view from VoiceOver, and everything in it that uses `readable` or `shown`.
    func readable(_ isReadable: Bool) -> some View { modifier(Readable(isReadable: isReadable)) }

    @MainActor
    func introProgressAccessibility(_ model: IntroModel) -> some View {
        accessibilityElement(children: .ignore)
            // As tall as a control, so it is easy to land on.
            .contentShape(.accessibility, Rectangle().inset(by: -19))
            .accessibilityLabel(Text(model.configuration.labels.progress(model.currentIndex + 1, model.steps.count)))
            .accessibilityIdentifier("intro.progress")
    }
}

/// An inner `accessibilityHidden(false)` wins over an outer `true`, so views pass the answer down instead.
private struct Readable: ViewModifier {
    let isReadable: Bool
    @Environment(\.isReadable) private var isParentReadable

    func body(content: Content) -> some View {
        let result = isReadable && isParentReadable
        content.accessibilityHidden(!result).environment(\.isReadable, result)
    }
}

private struct ReadableKey: EnvironmentKey { static let defaultValue = true }

private extension EnvironmentValues {
    var isReadable: Bool {
        get { self[ReadableKey.self] }
        set { self[ReadableKey.self] = newValue }
    }
}
