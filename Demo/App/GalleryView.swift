import InteractiveIntro
import SwiftUI

/// The flows of a category side by side. Picking one brings it to the stage.
struct GalleryView: View {
    let flows: [DemoFlow]
    let colors: IntroColors?
    let pick: (DemoFlow) -> Void

    @State private var filmed: DemoFlow?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12)], spacing: 12) {
                    ForEach(flows) { flow in tile(flow) }
                }
                .padding(16)
            }
            .navigationTitle("All flows")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .fullScreenCover(item: $filmed) { flow in FlowPlayer(flow: flow, colors: colors, usesFootage: true) { filmed = nil } }
    }

    private func tile(_ flow: DemoFlow) -> some View {
        Button { pick(flow) } label: { FlowTile(flow: flow, colors: colors) }
            .buttonStyle(.plain)
            .accessibilityIdentifier("flow.\(flow.id)")
            .contextMenu {
                if case .preset(let preset) = flow.content {
                    Button("Copy Swift code", systemImage: "doc.on.doc") { UIPasteboard.general.string = preset.code(colors: colors) }
                    if preset.id == IntroPreset.shortVideo.id {
                        Button("Play with sample videos", systemImage: "film") { filmed = flow }
                    }
                }
            }
    }
}

private struct FlowTile: View {
    let flow: DemoFlow
    let colors: IntroColors?

    var body: some View {
        let theme = flow.theme(colors: colors)
        VStack(alignment: .leading, spacing: 3) {
            IntroArtworkView(flow.artwork, theme: theme, isSmall: true)
                .frame(maxWidth: .infinity)
                .frame(height: 118)
                .padding(.bottom, 14)
            Text(verbatim: flow.name).font(theme.typography.button.weight(.bold)).foregroundStyle(theme.palette.ink)
            Text(verbatim: flow.summary)
                .font(.caption)
                .foregroundStyle(theme.palette.secondaryInk)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
        }
        .padding(16)
        .background(theme.palette.background, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(theme.palette.ink.opacity(0.08)) }
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}
