import SwiftUI

/// A finished flow for one kind of app: colors, type, motion, steps and wording.
///
/// ```swift
/// HomeView().introFlow(.preset(.invoicing, name: "Your App", logo: .image("Logo")))
/// ```
///
/// Read the wording before you ship it. It describes a typical app of its kind, and yours has to do what it says.
public struct IntroPreset: Identifiable, Sendable {
    /// What a preset can ask the person for. Your app makes the request, and adds the usage description.
    public enum Permission: String, Sendable { case notifications, location, camera, photos }

    public let id: String
    public let name: String
    /// The apps it suits, in a few words.
    public let summary: String
    public let categories: [IntroCategory]
    /// The permission its last step explains, if you supply a request.
    public let permission: Permission?
    /// Stands in for a logo.
    public let artwork: IntroArtwork
    public let theme: IntroTheme
    let titleReveal: IntroSplash.TitleReveal
    let steps: @Sendable (PermissionStep) -> [IntroStep]

    init(
        _ id: String, _ name: String, _ summary: String, in categories: [IntroCategory], asksFor permission: Permission? = nil,
        artwork: IntroArtwork, theme: IntroTheme, titleReveal: IntroSplash.TitleReveal = .sweep,
        steps: @escaping @Sendable (PermissionStep) -> [IntroStep]
    ) {
        self.id = id
        self.name = name
        self.summary = summary
        self.categories = categories
        self.permission = permission
        self.artwork = artwork
        self.theme = theme
        self.titleReveal = titleReveal
        self.steps = steps
    }

    /// The presets made for a category, the closest fit first.
    public static func presets(in category: IntroCategory) -> [IntroPreset] {
        all.filter { $0.categories.contains(category) }
            .sorted { $0.categories.firstIndex(of: category)! < $1.categories.firstIndex(of: category)! }
    }
}

/// Makes a preset's permission step, or nothing when the app has not said how to ask.
struct PermissionStep {
    let request: (@MainActor @Sendable () async -> Bool)?

    func callAsFunction(_ id: String, _ symbol: String, _ title: LocalizedStringResource, _ message: LocalizedStringResource) -> [IntroStep] {
        guard let request else { return [] }
        return [.permission(id, artwork: .symbol(symbol), title: title, message: message, request: request)]
    }
}

extension IntroConfiguration {
    /// A finished flow for one kind of app, under your name and in your colors.
    ///
    /// - Parameters:
    ///   - id: Identifies this flow when remembering that it has been seen.
    ///   - name: Your app's name, shown on the splash.
    ///   - logo: `nil` uses a symbol that suits the preset.
    ///   - colors: `nil` keeps the preset's own colors.
    ///   - footage: Your own videos, played behind the preset's pages in order. They replace the pages' artwork.
    ///   - permission: Shows the system prompt for the preset's ``IntroPreset/permission`` and returns whether it was
    ///     granted. `nil` leaves that step out.
    public static func preset(
        _ preset: IntroPreset,
        id: String = "welcome",
        name: LocalizedStringResource,
        logo: IntroArtwork? = nil,
        tagline: LocalizedStringResource? = nil,
        colors: IntroColors? = nil,
        footage: [URL] = [],
        permission: (@MainActor @Sendable () async -> Bool)? = nil
    ) -> IntroConfiguration {
        var steps = preset.steps(PermissionStep(request: permission))
        let pages = steps.indices.filter { if case .page = steps[$0].kind { true } else { false } }
        for (index, url) in zip(pages, footage) {
            steps[index].artwork = nil
            steps[index].placement = .dispersed
            steps[index].palette = nil
            steps[index].colorScheme = nil
            steps[index].backdrop = .video(url, dimming: 0.1)
        }
        let configuration = IntroConfiguration(
            id: id, theme: preset.theme,
            splash: IntroSplash(mark: logo ?? preset.artwork, title: name, tagline: tagline, titleReveal: preset.titleReveal),
            steps: steps
        )
        return colors.map(configuration.recolored) ?? configuration
    }

    // MARK: Changing steps

    /// This flow with one step changed.
    ///
    /// ```swift
    /// .preset(.invoicing, name: "Your App").editing("send") { $0.title = "Quote, invoice, done" }
    /// ```
    public func editing(_ id: String, _ change: (inout IntroStep) -> Void) -> IntroConfiguration {
        guard let index = steps.firstIndex(where: { $0.id == id }) else {
            assertionFailure("There is no step called \(id)")
            return self
        }
        var copy = self
        change(&copy.steps[index])
        return copy
    }

    /// This flow without some of its steps.
    public func removing(_ ids: String...) -> IntroConfiguration {
        var copy = self
        copy.steps.removeAll { ids.contains($0.id) }
        return copy
    }

    /// This flow with a step of your own, after an existing one or at the start.
    public func inserting(_ step: IntroStep, after id: String? = nil) -> IntroConfiguration {
        var copy = self
        let index = id.flatMap { id in steps.firstIndex { $0.id == id } }.map { $0 + 1 }
        assert(id == nil || index != nil, "There is no step called \(id ?? "")")
        copy.steps.insert(step, at: index ?? 0)
        return copy
    }
}

// MARK: - Building blocks

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension IntroPalette {
    /// Surfaces and secondary text follow from the rest.
    init(_ background: UInt32, ink: UInt32, accent: UInt32, onAccent: UInt32? = nil, particles: UInt32...) {
        self.init(
            background: Color(hex: background), ink: Color(hex: ink), accent: Color(hex: accent),
            onAccent: onAccent.map { Color(hex: $0) }, particles: particles.map { Color(hex: $0) }
        )
    }

    var isDark: Bool { Tone(ink).lightness > Tone(background).lightness }
}

extension IntroTheme {
    /// A theme whose status bar follows its palette.
    static func preset(
        _ palette: IntroPalette, _ typography: IntroTypography, _ particles: IntroParticles, backdrop: IntroBackdrop = .plain,
        alignment: Alignment = .leading, progress: ProgressStyle = .dots, controls: ControlShape = .capsule
    ) -> IntroTheme {
        IntroTheme(
            palette: palette.readable(over: backdrop), typography: typography, particles: particles, backdrop: backdrop, alignment: alignment,
            progress: progress, controlShape: controls, colorScheme: palette.isDark ? .dark : .light
        )
    }
}

extension IntroTypography {
    /// One family for every role.
    static func family(
        _ design: Font.Design = .default, _ weight: Font.Weight, width: Font.Width = .standard, title: Font.TextStyle = .largeTitle,
        glyph: Font.Weight = .black, italic: Bool = false
    ) -> IntroTypography {
        func styled(_ font: Font) -> Font { italic ? font.width(width).italic() : font.width(width) }
        return IntroTypography(
            wordmark: styled(.system(.largeTitle, design: design, weight: weight)),
            title: styled(.system(title, design: design, weight: weight)),
            body: .system(design == .serif ? .title3 : .body, design: design),
            button: .system(.headline, design: design),
            caption: .system(.subheadline, design: design),
            glyph: styled(.system(size: 240, weight: glyph, design: design))
        )
    }
}

extension IntroStep {
    static func page(_ id: String, _ symbol: String, _ title: LocalizedStringResource, _ message: LocalizedStringResource) -> IntroStep {
        .page(id, artwork: .symbol(symbol, weight: .bold), title: title, message: message)
    }

    /// A step in a color world of its own.
    func mood(_ palette: IntroPalette, backdrop: IntroBackdrop = .plain) -> IntroStep {
        self.palette(palette.readable(over: backdrop), colorScheme: palette.isDark ? .dark : .light).backdrop(backdrop)
    }
}

extension IntroOption {
    init(_ id: String, _ title: LocalizedStringResource, _ symbol: String, _ detail: LocalizedStringResource? = nil) {
        self.init(id, title: title, detail: detail, symbol: symbol)
    }
}
