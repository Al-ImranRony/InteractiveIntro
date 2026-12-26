import InteractiveIntro
import SwiftUI

/// A pair of brand colors to try every flow in.
struct Look: Identifiable, Equatable {
    let id: String
    let name: String
    /// `nil` shows each flow as it was designed.
    let colors: IntroColors?

    static let original = Look(id: "original", name: "As designed", colors: nil)

    static let all: [Look] = [
        original,
        pair("orange-black", "Orange on black", 0xFF9500, 0x000000),
        pair("blue-white", "Blue on white", 0x0A66FF, 0xFFFFFF),
        pair("lime-navy", "Lime on navy", 0xC6F135, 0x0C1533),
        pair("yellow-white", "Yellow on white", 0xFFD400, 0xFFFFFF),
        pair("red-cream", "Red on cream", 0xD7261E, 0xFFF5E4),
        pair("mint-plum", "Mint on plum", 0x7CF0C5, 0x34113F),
        pair("white-purple", "White on purple", 0xFFFFFF, 0x6D28D9)
    ]

    private static func pair(_ id: String, _ name: String, _ accent: UInt32, _ background: UInt32) -> Look {
        Look(id: id, name: name, colors: IntroColors(accent: Color(hex: accent), background: Color(hex: background)))
    }
}

/// Picks the colors for the whole gallery: a few pairs, or any two of your own.
struct LookBar: View {
    @Binding var look: Look
    @State private var accent = Color(hex: 0xFF5A1F)
    @State private var background = Color(hex: 0x101418)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(look.name).font(.subheadline.weight(.semibold)).contentTransition(.opacity)
                Spacer()
                if look.id == "yours" {
                    ColorPicker("Accent", selection: $accent, supportsOpacity: false)
                    ColorPicker("Background", selection: $background, supportsOpacity: false)
                }
            }
            .labelsHidden()
            .frame(height: 30)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(Look.all) { item in
                        swatch(item, accent: item.colors?.accent, background: item.colors?.background)
                    }
                    swatch(yours, accent: accent, background: background)
                }
                .padding(3)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
        .frame(maxWidth: 460)
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
        .onChange(of: [accent, background]) { look = yours }
    }

    private var yours: Look { Look(id: "yours", name: "Your colors", colors: IntroColors(accent: accent, background: background)) }

    private func swatch(_ item: Look, accent: Color?, background: Color?) -> some View {
        Button {
            withAnimation(.smooth(duration: 0.4)) { look = item }
        } label: {
            ZStack {
                if let accent, let background {
                    background
                    accent.frame(width: 18, height: 18).clipShape(Circle())
                } else {
                    AngularGradient(colors: [.red, .yellow, .green, .blue, .purple, .red], center: .center)
                }
                if item.id == "yours" { Image(systemName: "eyedropper").font(.caption2.weight(.bold)).foregroundStyle(background ?? .black) }
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())
            .overlay { Circle().strokeBorder(.primary.opacity(0.16)) }
            .padding(3)
            .overlay { Circle().stroke(.primary, lineWidth: 2).opacity(look.id == item.id ? 1 : 0) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(look.id == item.id ? .isSelected : [])
        .accessibilityIdentifier("look.\(item.id)")
    }
}
