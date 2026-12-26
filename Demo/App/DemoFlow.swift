import InteractiveIntro
import SwiftUI

/// Anything the demo can play: a preset, or the complete Carousel onboarding.
struct DemoFlow: Identifiable {
    enum Content {
        case preset(IntroPreset)
        case carousel
    }

    let id: String
    let name: String
    let summary: String
    let artwork: IntroArtwork
    let content: Content

    init(_ preset: IntroPreset) {
        id = preset.id
        name = preset.name
        summary = preset.summary
        artwork = preset.artwork
        content = .preset(preset)
    }

    private init() {
        id = "carousel"
        name = "Carousel"
        summary = "A whole onboarding for photo apps. Make a collage, then swipe it into posts."
        artwork = .symbol("rectangle.split.3x1.fill")
        content = .carousel
    }

    static let carousel = DemoFlow()

    @MainActor
    static func all(in category: IntroCategory?) -> [DemoFlow] {
        var flows = (category.map(IntroPreset.presets) ?? IntroPreset.all).map { DemoFlow($0) }
        // A graphics app like the ones it sits next to.
        if category == nil || category == .graphicsAndDesign {
            flows.insert(carousel, at: (flows.firstIndex { $0.id == IntroPreset.photoEditing.id } ?? flows.count - 1) + 1)
        }
        return flows
    }

    /// Carousel keeps its own colors, as a finished app would.
    @MainActor
    func theme(colors: IntroColors?) -> IntroTheme {
        switch content {
        case .preset(let preset): IntroConfiguration.preset(preset, name: "", colors: colors).theme
        case .carousel: CarouselFlow.theme
        }
    }
}

/// Plays a flow full screen.
struct FlowPlayer: View {
    let flow: DemoFlow
    let colors: IntroColors?
    var usesFootage = false
    let close: () -> Void

    var body: some View {
        switch flow.content {
        case .preset(let preset): PresetPlayer(preset: preset, colors: colors, usesFootage: usesFootage, close: close)
        case .carousel: CarouselPlayer(close: close)
        }
    }
}
