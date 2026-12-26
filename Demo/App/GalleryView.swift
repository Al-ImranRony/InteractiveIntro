import InteractiveIntro
import SwiftUI

/// Lists the example brands.
struct GalleryView: View {
    @State private var playing: Brand?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("One module, four apps")
                    .font(.largeTitle.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("Each is a single configuration. Tap one to play it from the start.")
                    .foregroundStyle(IntroTheme.studio.palette.secondaryInk)
                    .padding(.bottom, 10)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 14)], spacing: 14) {
                    ForEach(Brand.all) { brand in
                        Button { playing = brand } label: { BrandTile(brand: brand) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("brand.\(brand.id)")
                    }
                }
            }
            .padding(20)
        }
        .foregroundStyle(IntroTheme.studio.palette.ink)
        .background(IntroTheme.studio.palette.background)
        .environment(\.colorScheme, .light)
        .fullScreenCover(item: $playing) { brand in
            BrandPlayer(brand: brand) { playing = nil }
        }
    }
}

private struct BrandTile: View {
    let brand: Brand

    var body: some View {
        let theme = brand.configuration.theme
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(brand.name).font(theme.typography.wordmark).foregroundStyle(theme.palette.ink)
                Text(brand.summary).font(theme.typography.caption).foregroundStyle(theme.palette.secondaryInk)
            }
            .layoutPriority(1)
            Spacer(minLength: 0)
            IntroArtworkView(brand.artwork, theme: theme, isSmall: true).frame(width: 118, height: 118).frame(maxHeight: .infinity)
        }
        .padding(20)
        .frame(minHeight: 158)
        .background(theme.palette.background, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Plays one brand, then shows what the flow handed back.
struct BrandPlayer: View {
    let brand: Brand
    var close: (() -> Void)?

    @State private var run = 0
    @State private var result: IntroResult?
    @State private var events: [String] = []

    var body: some View {
        IntroFlow(brand.configuration, onEvent: { events.append($0.summary) }, onFinish: { result = $0 }) {
            ResultView(brand: brand, result: result, events: events, close: close) {
                events = []
                result = nil
                run += 1
            }
        }
        .id(run)
    }
}

private struct ResultView: View {
    let brand: Brand
    let result: IntroResult?
    let events: [String]
    let close: (() -> Void)?
    let replay: () -> Void

    var body: some View {
        let theme = brand.configuration.theme
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Your app starts here")
                    .font(theme.typography.title)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("result.title")
                section("Outcome", [result?.outcome == .skipped ? "Skipped" : "Completed"])
                if let answers = result?.answers, !answers.isEmpty {
                    section("Answers", answers.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value.summary)" })
                }
                section("Events", events)
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                Button(action: replay) { Text("Replay").frame(maxWidth: .infinity) }
                    .buttonStyle(IntroButtonStyle(theme: theme))
                    .accessibilityIdentifier("result.replay")
                if let close {
                    Button("Back to gallery", action: close)
                        .font(theme.typography.caption.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("result.close")
                }
            }
            .frame(maxWidth: 504)
            .padding(.horizontal, 28)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(theme.palette.background)
        }
        .foregroundStyle(theme.palette.ink)
        .background(theme.palette.background)
        .preferredColorScheme(theme.colorScheme)
    }

    private func section(_ title: LocalizedStringKey, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(brand.configuration.theme.typography.button)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(verbatim: line).font(.callout.monospaced()).foregroundStyle(brand.configuration.theme.palette.secondaryInk)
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
