import InteractiveIntro
import SwiftUI

/// Plays one preset, then shows what the flow handed back.
struct PresetPlayer: View {
    let preset: IntroPreset
    var colors: IntroColors?
    var usesFootage = false
    var close: (() -> Void)?

    @State private var run = 0
    @State private var result: IntroResult?
    @State private var events: [String] = []

    var body: some View {
        let configuration = configuration
        IntroFlow(configuration, onEvent: { events.append($0.summary) }, onFinish: { result = $0 }) {
            ResultView(theme: configuration.theme, code: preset.code(colors: colors), result: result, events: events, close: close) {
                events = []
                result = nil
                run += 1
            }
        }
        .id(run)
    }

    private var configuration: IntroConfiguration {
        // Sample videos from the first version of this project. They are for this demo only.
        let footage = usesFootage ? ["iv1", "iv2", "iv3"].compactMap { Bundle.main.url(forResource: $0, withExtension: "mp4") } : []
        let permission = preset.permission
        var configuration = IntroConfiguration.preset(
            preset, name: LocalizedStringResource(stringLiteral: preset.name), colors: colors, footage: footage,
            permission: { await SystemPrompt.request(permission) }
        )
        configuration.persistence = .none
        return configuration
    }
}

extension IntroPreset {
    /// The code that gives your app this flow.
    func code(colors: IntroColors?) -> String {
        func literal(_ color: Color) -> String {
            let value = color.resolve(in: EnvironmentValues())
            let parts = [("red", value.red), ("green", value.green), ("blue", value.blue)]
            return "Color(" + parts.map { "\($0): \($1.formatted(.number.precision(.fractionLength(0...3)).locale(Locale(identifier: "en_US"))))" }.joined(separator: ", ") + ")"
        }
        var lines = [".preset(", "    .\(swiftName),", "    name: \"Your App\",", "    logo: .image(\"Logo\")"]
        if let colors {
            let background = colors.background.map { ", background: \(literal($0))" } ?? ""
            lines[3] += ","
            lines.append("    colors: IntroColors(accent: \(literal(colors.accent))\(background))")
        }
        if let permission {
            lines[lines.count - 1] += ","
            lines.append("    permission: { await yourRequest() } // \(permission.rawValue)")
        }
        return "YourRootView().introFlow(\n    " + (lines + [")"]).joined(separator: "\n    ") + "\n)"
    }

    private var swiftName: String {
        let words = id.split(separator: "-")
        return words[0] + words.dropFirst().map(\.capitalized).joined()
    }
}

private struct ResultView: View {
    let theme: IntroTheme
    let code: String
    let result: IntroResult?
    let events: [String]
    let close: (() -> Void)?
    let replay: () -> Void
    @State private var isCopied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Your app starts here")
                    .font(theme.typography.title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("result.title")
                VStack(alignment: .leading, spacing: 10) {
                    Text(verbatim: code).font(.footnote.monospaced()).textSelection(.enabled)
                    Button(isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "doc.on.doc") {
                        UIPasteboard.general.string = code
                        isCopied = true
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("result.copy")
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                if let result {
                    section(result.outcome == .skipped ? "Skipped" : "Completed", result.answers.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value.summary)" })
                }
                section("Events", events)
            }
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(28)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                Button("Replay", action: replay)
                    .buttonStyle(IntroButtonStyle(theme: theme))
                    .accessibilityIdentifier("result.replay")
                if let close {
                    Button("Back to gallery", action: close)
                        .font(theme.typography.button)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("result.close")
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 10)
            .background(theme.palette.background)
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.palette.ink)
        .background(theme.palette.background)
        .preferredColorScheme(theme.colorScheme)
    }

    private func section(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(theme.typography.button)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line).font(theme.typography.caption).foregroundStyle(theme.palette.secondaryInk)
            }
        }
    }
}

private extension IntroAnswer {
    var summary: String {
        switch self {
        case .choice(let ids): ids.sorted().joined(separator: ", ")
        case .text(let text): text
        case .permission(let granted): granted ? "granted" : "denied"
        }
    }
}

private extension IntroEvent {
    var summary: String {
        switch self {
        case .splashShown: "splash shown"
        case .stepViewed(let id, let index): "viewed \(index) \(id)"
        case .permissionAnswered(let id, let granted): "\(id) \(granted ? "granted" : "denied")"
        case .skipped(let id): "skipped at \(id)"
        case .finished: "finished"
        }
    }
}
