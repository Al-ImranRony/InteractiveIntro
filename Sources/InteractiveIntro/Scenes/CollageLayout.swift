import CoreGraphics

/// Where a collage's photos go. Layouts are in units of a third of the collage's width.
struct CollageLayout: Equatable {
    let area: CGRect

    static let maximumCount = 6

    // MARK: Shapes

    /// Square layouts, 3 by 3.
    static func squares(_ count: Int) -> [[CGRect]] {
        switch min(count, maximumCount) {
        case ...0: []
        case 1: [[r(0, 0, 3, 3)]]
        case 2: [[r(0, 0, 1.5, 3), r(1.5, 0, 1.5, 3)], [r(0, 0, 3, 1.5), r(0, 1.5, 3, 1.5)]]
        case 3: [[r(0, 0, 2, 3), r(2, 0, 1, 1.5), r(2, 1.5, 1, 1.5)], [r(0, 0, 3, 1.7), r(0, 1.7, 1.5, 1.3), r(1.5, 1.7, 1.5, 1.3)]]
        case 4: [[r(0, 0, 2, 3), r(2, 0, 1, 1), r(2, 1, 1, 1), r(2, 2, 1, 1)],
                 [r(0, 0, 1.5, 1.5), r(1.5, 0, 1.5, 1.5), r(0, 1.5, 1.5, 1.5), r(1.5, 1.5, 1.5, 1.5)]]
        case 5: [[r(0, 0, 2, 2), r(2, 0, 1, 1), r(2, 1, 1, 1), r(0, 2, 1.5, 1), r(1.5, 2, 1.5, 1)],
                 [r(0, 0, 1.5, 1.5), r(1.5, 0, 1.5, 1.5), r(0, 1.5, 1, 1.5), r(1, 1.5, 1, 1.5), r(2, 1.5, 1, 1.5)]]
        default: [
            [r(0, 0, 2, 2), r(2, 0, 1, 1), r(2, 1, 1, 1), r(0, 2, 1, 1), r(1, 2, 1, 1), r(2, 2, 1, 1)],
            [r(1, 0, 1, 1), r(0, 0, 1, 2), r(2, 0, 1, 2), r(0, 2, 1, 1), r(1, 1, 1, 2), r(2, 2, 1, 1)],
            [r(0, 0, 3, 1.2), r(0, 1.2, 1.5, 0.9), r(1.5, 1.2, 1.5, 0.9), r(0, 2.1, 1, 0.9), r(1, 2.1, 1, 0.9), r(2, 2.1, 1, 0.9)]
        ]
        }
    }

    /// Three posts side by side, each 1 by 1.25. Some photos run across a cut.
    static func strip(_ count: Int) -> [CGRect] {
        switch min(count, maximumCount) {
        case ...0: []
        case 1: [r(0, 0, 3, 1.25)]
        case 2: [r(0, 0, 1.6, 1.25), r(1.6, 0, 1.4, 1.25)]
        case 3: [r(0, 0, 1.4, 1.25), r(1.4, 0, 0.75, 1.25), r(2.15, 0, 0.85, 1.25)]
        case 4: [r(0, 0, 1.4, 1.25), r(1.4, 0, 0.75, 1.25), r(2.15, 0, 0.85, 0.6), r(2.15, 0.6, 0.85, 0.65)]
        case 5: [r(0, 0, 1.4, 0.75), r(0, 0.75, 1.4, 0.5), r(1.4, 0, 0.75, 1.25), r(2.15, 0, 0.85, 0.6), r(2.15, 0.6, 0.85, 0.65)]
        default: [r(0, 0, 1.4, 0.75), r(0, 0.75, 0.7, 0.5), r(1.4, 0, 0.75, 1.25), r(0.7, 0.75, 0.7, 0.5), r(2.15, 0, 0.85, 0.6), r(2.15, 0.6, 0.85, 0.65)]
        }
    }

    private static func r(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }

    // MARK: On screen

    /// Room under the collage for a hint or the page dots.
    static let footer: CGFloat = 40
    var middle: CGPoint { CGPoint(x: area.midX, y: area.midY - Self.footer / 2) }
    /// The width of a square collage.
    var width: CGFloat { max(min(area.width - 40, area.height - Self.footer - 8, 520), 30) }

    private func width(of shape: IntroCollage.Shape) -> CGFloat {
        shape == .tall ? min(width, max(area.height - Self.footer - 8, 45) / 1.5) : width
    }

    /// Where a photo belongs. `cut` 0 is the collage, and by `cut` 0.45 it has become one wide strip.
    func slot(_ index: Int, of count: Int, layout: Int, shape: IntroCollage.Shape, cut: Double) -> CGRect {
        let layouts = Self.squares(count)
        guard !layouts.isEmpty, index < min(count, Self.maximumCount) else { return CGRect(origin: middle, size: .zero) }
        let unit = width(of: shape) / 3, stretch = shape == .tall ? 1.5 : 1
        let square = layouts[layout % layouts.count][index], strip = Self.strip(count)[index]
        let toStrip = Self.ease(cut / 0.45), stripUnit = width / 3
        func between(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * toStrip }
        return CGRect(
            x: middle.x + between((square.minX - 1.5) * unit, (strip.minX - 1.5) * stripUnit),
            y: middle.y + between((square.minY - 1.5) * unit * stretch, (strip.minY - 0.625) * stripUnit),
            width: between(square.width * unit, strip.width * stripUnit),
            height: between(square.height * unit * stretch, strip.height * stripUnit)
        )
    }

    /// How far the posts have come apart, 0 to 1.
    static func zoom(_ cut: Double) -> Double { min(max((cut - 0.45) / 0.55, 0), 1) }

    /// The frame of a post. With `zoom` 0 the three join into the strip.
    func post(_ index: Int, zoom: Double, page: Double) -> CGRect {
        let full = max(min(width * 0.78, (area.height - Self.footer - 8) / 1.25), width / 3)
        let post = width / 3 + (full - width / 3) * zoom, gap = 14 * zoom
        let joined = middle.x - width / 2, apart = middle.x - post / 2 - page * (post + gap)
        let left = joined + (apart - joined) * zoom
        return CGRect(x: left + CGFloat(index) * (post + gap), y: middle.y - post * 0.625, width: post, height: post * 1.25)
    }

    static func ease(_ value: Double) -> Double { let t = min(max(value, 0), 1); return t * t * (3 - 2 * t) }
}
