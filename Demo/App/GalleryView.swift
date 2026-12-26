import InteractiveIntro
import SwiftUI

/// Every preset, by App Store category, in any colors.
struct GalleryView: View {
    @State var look: Look
    @State private var category: IntroCategory?
    @State private var playing: Playing?

    private struct Playing: Identifiable {
        let preset: IntroPreset
        var usesFootage = false
        var id: String { preset.id }
    }

    private var presets: [IntroPreset] { category.map(IntroPreset.presets) ?? IntroPreset.all }
    private let palette = IntroTheme.studio.palette

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("A first impression for every kind of app")
                        .font(.largeTitle.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick a category, try your colors, then tap to play.")
                        .foregroundStyle(palette.secondaryInk)
                }
                .padding(.horizontal, 20)
                categories
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12)], spacing: 12) {
                    ForEach(presets) { preset in tile(preset) }
                }
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 20)
        }
        .foregroundStyle(palette.ink)
        .background(palette.background)
        .safeAreaInset(edge: .bottom) { LookBar(look: $look) }
        .environment(\.colorScheme, .light)
        .fullScreenCover(item: $playing) { item in
            PresetPlayer(preset: item.preset, colors: look.colors, usesFootage: item.usesFootage) { playing = nil }
        }
    }

    private var categories: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                chip("All", nil)
                ForEach(IntroCategory.allCases) { chip($0.rawValue, $0) }
            }
            .padding(.horizontal, 20)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ name: String, _ value: IntroCategory?) -> some View {
        let isSelected = category == value
        return Button {
            withAnimation(.smooth(duration: 0.35)) { category = value }
        } label: {
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? palette.background : palette.ink)
                .padding(.horizontal, 15)
                .frame(minHeight: 44)
                .background(isSelected ? palette.ink : palette.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("category.\(name)")
    }

    private func tile(_ preset: IntroPreset) -> some View {
        Button { playing = Playing(preset: preset) } label: { PresetTile(preset: preset, colors: look.colors) }
            .buttonStyle(.plain)
            .accessibilityIdentifier("preset.\(preset.id)")
            .contextMenu {
                Button("Copy Swift code", systemImage: "doc.on.doc") { UIPasteboard.general.string = preset.code(colors: look.colors) }
                if preset.id == IntroPreset.shortVideo.id {
                    Button("Play with sample videos", systemImage: "film") { playing = Playing(preset: preset, usesFootage: true) }
                }
            }
    }
}

private struct PresetTile: View {
    let preset: IntroPreset
    let colors: IntroColors?

    var body: some View {
        let theme = IntroConfiguration.preset(preset, name: "", colors: colors).theme
        VStack(alignment: .leading, spacing: 3) {
            IntroArtworkView(preset.artwork, theme: theme, isSmall: true)
                .frame(maxWidth: .infinity)
                .frame(height: 118)
                .padding(.bottom, 14)
            Text(preset.name).font(theme.typography.button.weight(.bold)).foregroundStyle(theme.palette.ink)
            Text(preset.summary)
                .font(.caption)
                .foregroundStyle(theme.palette.secondaryInk)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
        }
        .padding(16)
        .background(theme.palette.background, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}
