import SwiftUI

/// The app's name under the logo.
struct SplashTitle: View {
    let splash: IntroSplash
    let theme: IntroTheme
    let isShown: Bool
    let progress: StageProgress

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = StageLayout(container: progress.container.size, content: .zero)
        VStack(spacing: 10) {
            if let title = splash.title {
                RevealedText(text: title, reveal: reduceMotion ? .fade : splash.titleReveal, cursor: theme.palette.accent, isShown: isShown)
                    .font(theme.typography.wordmark)
                    .foregroundStyle(theme.palette.ink)
            }
            if let tagline = splash.tagline {
                Text(tagline)
                    .font(theme.typography.caption)
                    .foregroundStyle(theme.palette.secondaryInk)
                    .opacity(isShown ? 1 : 0)
                    .animation(.easeOut(duration: 0.6).delay(0.5), value: isShown)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, StageLayout.margin)
        .padding(.top, layout.mark.maxY + 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct RevealedText: View {
    let text: LocalizedStringResource
    let reveal: IntroSplash.TitleReveal
    let cursor: Color
    let isShown: Bool

    var body: some View {
        switch reveal {
        case .fade:
            Text(text).opacity(isShown ? 1 : 0).animation(.easeOut(duration: 0.5), value: isShown)
        case .sweep:
            // A mask, unlike animating letters one by one, leaves kerning and joined scripts intact.
            Text(text)
                .mask {
                    GeometryReader { proxy in
                        LinearGradient(stops: [.init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: proxy.size.width * 1.4)
                            .offset(x: isShown ? 0 : -proxy.size.width * 1.4)
                    }
                }
                .animation(.smooth(duration: 0.9), value: isShown)
        case .typewriter:
            Typewriter(text: String(localized: text), cursor: cursor, isShown: isShown)
        }
    }
}

private struct Typewriter: View {
    let text: String
    let cursor: Color
    let isShown: Bool
    @State private var count = 0

    var body: some View {
        // The full text holds the space, so the line does not shift while typing.
        Text(verbatim: text)
            .hidden()
            .overlay(alignment: .leading) {
                Text(verbatim: String(text.prefix(count)))
                    .fixedSize()
                    .overlay(alignment: .trailing) {
                        TimelineView(.periodic(from: .now, by: 0.45)) { timeline in
                            let isLit = count < text.count || Int(timeline.date.timeIntervalSinceReferenceDate / 0.45) % 2 == 0
                            Capsule().fill(cursor).frame(width: 3).padding(.vertical, 4).opacity(isShown && isLit ? 1 : 0)
                        }
                        .offset(x: 7)
                    }
            }
            .accessibilityLabel(Text(verbatim: text))
            .task(id: isShown) {
                guard isShown else { return }
                for index in 0...text.count {
                    count = index
                    try? await Task.sleep(for: .milliseconds(55))
                }
            }
    }
}
