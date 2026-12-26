import CoreGraphics

/// Where the artwork sits. Shared by the particle stage and the text above it, so they never collide.
struct StageLayout: Equatable {
    /// The whole screen.
    var container: CGSize
    /// The area between the top and bottom controls.
    var content: CGRect
    var alignment: IntroTheme.Alignment = .leading
    var isRightToLeft = false
    /// Gives large text more of the screen.
    var prefersText = false

    static let margin: CGFloat = 28
    static let maximumTextWidth: CGFloat = 560

    /// Artwork beside the text rather than above it.
    /// Judged by the whole screen, because the keyboard also makes `content` short.
    var isWide: Bool { container.width > container.height * 1.1 }

    /// The logo on the splash.
    var mark: CGRect {
        let side = min(min(container.width, container.height) * 0.42, 260)
        return CGRect(x: container.width / 2 - side / 2, y: container.height * 0.44 - side / 2, width: side, height: side)
    }

    /// The height kept free above a step's text.
    func reservedHeight(for placement: IntroStep.Placement) -> CGFloat {
        if isWide { return 0 }
        return switch placement {
        case .hero: content.height * (prefersText ? 0.3 : 0.58)
        case .compact: prefersText ? 76 : min(132, content.height * 0.26)
        case .dispersed: 0
        }
    }

    /// The width kept free beside a step's text.
    func reservedWidth(for placement: IntroStep.Placement) -> CGFloat {
        isWide && placement != .dispersed ? content.width * 0.46 : 0
    }

    /// `nil` when the particles are spread across the screen.
    func artwork(for placement: IntroStep.Placement) -> CGRect? {
        guard placement != .dispersed else { return nil }
        if isWide {
            let width = reservedWidth(for: placement)
            let side = min(width * 0.72, content.height * 0.8, 440) * (placement == .compact ? 0.7 : 1)
            let center = CGPoint(x: isRightToLeft ? content.maxX - width / 2 : content.minX + width / 2, y: content.midY)
            return square(side, around: center)
        }
        let height = reservedHeight(for: placement)
        switch placement {
        case .hero:
            let side = min(content.width * 0.74, height * 0.84, 460)
            return square(side, around: CGPoint(x: content.midX, y: content.minY + height * 0.5))
        case .compact:
            let side = height * 0.72
            let inset = Self.sideMargin(for: content.width) + side / 2
            let x = switch alignment {
            case .center: content.midX
            case .leading: isRightToLeft ? content.maxX - inset : content.minX + inset
            }
            return square(side, around: CGPoint(x: x, y: content.minY + height * 0.5))
        case .dispersed:
            return nil
        }
    }

    /// The whole room a scene has: the full width above the text, or the leading side on a wide screen.
    var scene: CGRect {
        guard isWide else { return CGRect(x: 0, y: content.minY, width: container.width, height: reservedHeight(for: .hero)) }
        let width = reservedWidth(for: .hero)
        return CGRect(x: isRightToLeft ? content.maxX - width : content.minX, y: content.minY, width: width, height: content.height)
    }

    /// The distance from the screen edge to the text column.
    static func sideMargin(for width: CGFloat) -> CGFloat { max(margin, (width - maximumTextWidth) / 2) }

    private func square(_ side: CGFloat, around center: CGPoint) -> CGRect {
        CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }
}
