import InteractiveIntro
import Photos
import SwiftUI

/// A whole onboarding built around what one app does best: people make a collage before they have
/// signed up for anything, then see it made from their own photos.
@MainActor
enum CarouselFlow {
    /// The scenes hold what people have done so far, so every run needs new ones.
    static func configuration() -> IntroConfiguration {
        let samples = IntroCollage { await IntroCollage.thumbnails(of: sampleFiles) }
        let own = IntroCollage { await recentPhotos() }

        return IntroConfiguration(
            id: "carousel",
            theme: theme,
            splash: IntroSplash(mark: .symbol("rectangle.split.3x1.fill"), title: "Carousel", tagline: "Collages and carousels"),
            steps: [
                samples.arrange("grid", title: "Layouts that fit", message: "Your photos arrange themselves around each other."),
                samples.carousel("carousel", title: "Carousels that swipe", message: "One picture cut across three posts, lined up as people swipe."),
                .choice("kind", title: "What do you make most?", message: "So the first thing you see is something you'd use.", options: [
                    IntroOption("carousels", title: "Instagram Carousels", symbol: "rectangle.stack.fill"),
                    IntroOption("reels", title: "TikTok / Reels", symbol: "play.rectangle.fill"),
                    IntroOption("pinterest", title: "Pinterest Boards", symbol: "square.grid.2x2.fill"),
                    IntroOption("fun", title: "Just for fun", symbol: "sparkles")
                ], isRequired: false),
                .permission("photos", artwork: .symbol("photo.on.rectangle.angled"), title: "Now with your photos",
                            message: "See one made from your most recent pictures. Nothing leaves your phone.") {
                    guard await SystemPrompt.request(.photos) else { return false }
                    await own.load()
                    return true
                }
                .buttonLabel("Choose Photos"),
                own.yours("preview", title: "Here's yours", message: "Three taps from here to a finished one.") { answers in
                    switch answers.choices("kind").first {
                    case "carousels": .carousel
                    case "reels", "pinterest": .tall
                    default: .square
                    }
                }
                // Refused, or nothing to show: go straight on.
                .shown { $0.isGranted("photos") == true && !own.isEmpty }
            ],
            labels: IntroLabels(finish: "Continue"),
            persistence: .none
        )
    }

    static let theme = IntroTheme(
        palette: IntroPalette(
            background: Color(hex: 0x14203A), surface: Color(hex: 0x24375C), ink: Color(hex: 0xF6EFE2),
            secondaryInk: Color(hex: 0xC4CBD6), accent: Color(hex: 0x85CED1), onAccent: Color(hex: 0x0E182D),
            particles: [Color(hex: 0x85CED1), Color(hex: 0xF6EFE2)]
        ),
        typography: IntroTypography(
            wordmark: .system(.largeTitle, design: .rounded, weight: .bold), title: .system(.largeTitle, design: .rounded, weight: .bold)
        ),
        backdrop: .aurora([Color(hex: 0x24375C), Color(hex: 0x1B4A5E)]),
        alignment: .center,
        colorScheme: .dark
    )

    private static var sampleFiles: [URL] {
        (1...6).compactMap { Bundle.main.url(forResource: "carousel\($0)", withExtension: "jpg") }
    }

    /// The newest photos, small and off the main thread.
    private static func recentPhotos() async -> [CGImage] {
        // Without the system prompt there is no access, so tests see the samples.
        if UserDefaults.standard.string(forKey: "prompts") == "off" { return await IntroCollage.thumbnails(of: sampleFiles.reversed()) }
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 6
        let found = PHAsset.fetchAssets(with: .image, options: options)
        var images: [CGImage] = []
        for index in 0..<found.count {
            if let image = await thumbnail(of: found.object(at: index)) { images.append(image) }
        }
        return images
    }

    private static func thumbnail(of asset: PHAsset) async -> CGImage? {
        struct Box: @unchecked Sendable { let image: CGImage? } // CGImage is immutable.
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat // One answer, already at this size.
        options.resizeMode = .exact
        return await withCheckedContinuation { (answer: CheckedContinuation<Box, Never>) in
            PHImageManager.default().requestImage(
                for: asset, targetSize: CGSize(width: 720, height: 720), contentMode: .aspectFit, options: options
            ) { @Sendable image, _ in
                // A CGImage does not know which way up it is, so turn the photo first.
                let upright = image.map { photo in
                    photo.imageOrientation == .up ? photo : UIGraphicsImageRenderer(size: photo.size).image { _ in photo.draw(at: .zero) }
                }
                answer.resume(returning: Box(image: upright?.cgImage))
            }
        }.image
    }
}

/// Plays the flow, then stands in for the app behind it.
struct CarouselPlayer: View {
    var close: (() -> Void)?
    @State private var run = 0

    var body: some View {
        CarouselRun(close: close) { run += 1 }.id(run)
    }
}

private struct CarouselRun: View {
    let close: (() -> Void)?
    let replay: () -> Void
    @State private var configuration = CarouselFlow.configuration()
    @State private var outcome: IntroResult.Outcome?

    var body: some View {
        IntroFlow(configuration, onFinish: { outcome = $0.outcome }) {
            VStack(spacing: 14) {
                Text("Your app takes over here")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .accessibilityIdentifier("result.title")
                Text(outcome == .skipped ? "Skipped, so the app opens straight away." : "A paywall or the first screen comes next.")
                    .foregroundStyle(Color(hex: 0xC4CBD6))
                Button("Replay", action: replay)
                    .buttonStyle(IntroButtonStyle(theme: configuration.theme))
                    .padding(.top, 20)
                    .accessibilityIdentifier("result.replay")
                if let close {
                    Button("Back to gallery", action: close).frame(minHeight: 44).accessibilityIdentifier("result.close")
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color(hex: 0xF6EFE2))
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(hex: 0x14203A))
            .preferredColorScheme(.dark)
        }
    }
}
