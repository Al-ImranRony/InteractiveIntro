import CoreGraphics
import Foundation

/// Artwork broken down into particle positions, plus the sharp original.
struct ArtworkSample: @unchecked Sendable { // CGImage is immutable.
    /// Offsets from the center. The longer side of the artwork spans -0.5 to 0.5.
    let points: [SIMD2<Float>]
    /// Particle radii in the same unit as `points`.
    let radii: [Float]
    /// The artwork cropped to its visible area.
    let image: CGImage
    /// Whether `image` is a mask to be filled with the theme's ink.
    let isMask: Bool

    var aspect: CGSize {
        let longest = CGFloat(max(image.width, image.height))
        return CGSize(width: CGFloat(image.width) / longest, height: CGFloat(image.height) / longest)
    }
}

enum ArtworkSampler {
    /// Cells along the longer side of the grid that coverage is measured on.
    private static let resolution = 192

    static func sample(
        _ source: CGImage,
        count: Int,
        arrangement: IntroParticles.Arrangement,
        prefersMask: Bool
    ) -> ArtworkSample? {
        guard let raster = Raster(source), let cropped = raster.cropped() else { return nil }
        let grid = CoverageGrid(cropped, resolution: resolution)

        var points: [SIMD2<Float>]
        var radii: [Float]
        switch arrangement {
        case .halftone:
            let spacing = fittingSpacing(grid, count: count, threshold: 0.14, staggered: false)
            let cells = grid.cells(spacing: spacing, threshold: 0.14, staggered: false)
            points = cells.map(\.position)
            radii = cells.map { spacing * 0.47 * $0.coverage.squareRoot() }

        case .mosaic:
            let spacing = fittingSpacing(grid, count: count, threshold: 0.42, staggered: false)
            let cells = grid.cells(spacing: spacing, threshold: 0.42, staggered: false)
            points = cells.map(\.position)
            radii = cells.map { _ in spacing * 0.44 }

        case .scattered:
            // Particles along the outline keep thin or detailed artwork readable.
            var random = SeededRandom(seed: 7)
            let edges = grid.edgePoints()
            let edgeCount = min(count * 2 / 5, edges.count)
            let spacing = fittingSpacing(grid, count: count - edgeCount, threshold: 0.5, staggered: true)
            let cells = grid.cells(spacing: spacing, threshold: 0.5, staggered: true)
            points = cells.map {
                $0.position + SIMD2(random.next(in: -0.3...0.3), random.next(in: -0.3...0.3)) * spacing
            }
            radii = cells.map { _ in spacing * random.next(in: 0.2...0.46) }
            for index in 0..<edgeCount {
                points.append(edges[index * edges.count / edgeCount])
                radii.append(spacing * random.next(in: 0.14...0.26))
            }
        }
        guard !points.isEmpty else { return nil }

        // Neighbors in this order are neighbors on screen, so shapes flow into each other.
        let order = points.indices.sorted { flowKey(points[$0]) < flowKey(points[$1]) }
        points = order.map { points[$0] }
        radii = order.map { radii[$0] }

        let isMask = prefersMask || raster.isOpaque
        guard let image = isMask ? cropped.maskImage() : cropped.crop(of: source) else { return nil }
        return ArtworkSample(points: points, radii: radii, image: image, isMask: isMask)
    }

    /// Orders points in vertical strips, top to bottom.
    static func flowKey(_ point: SIMD2<Float>) -> Float {
        ((point.x + 0.5) * 16).rounded(.down) * 4 + point.y
    }

    /// The tightest spacing that needs no more than `count` cells.
    private static func fittingSpacing(_ grid: CoverageGrid, count: Int, threshold: Float, staggered: Bool) -> Float {
        var low: Float = 0.006, high: Float = 0.25
        for _ in 0..<12 {
            let middle = (low + high) / 2
            if grid.cells(spacing: middle, threshold: threshold, staggered: staggered).count > count { low = middle } else { high = middle }
        }
        return high
    }
}

/// How much of the artwork each pixel covers, from 0 to 255.
private struct Raster {
    let width: Int
    let height: Int
    var coverage: [UInt8]
    let isOpaque: Bool
    /// Where this raster sits in the image it came from.
    var origin = (x: 0, y: 0)

    init?(_ image: CGImage) {
        let width = image.width, height = image.height
        guard width > 0, height > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let isDrawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard isDrawn else { return nil }

        let total = width * height
        let opaqueCount = (0..<total).count { pixels[$0 * 4 + 3] > 250 }
        let isOpaque = Double(opaqueCount) > Double(total) * 0.98
        self.width = width
        self.height = height
        self.isOpaque = isOpaque
        coverage = (0..<total).map { index in
            let pixel = index * 4
            guard isOpaque else { return pixels[pixel + 3] }
            let luminance = (Int(pixels[pixel]) * 54 + Int(pixels[pixel + 1]) * 183 + Int(pixels[pixel + 2]) * 19) >> 8
            return UInt8(clamping: 255 - luminance)
        }
    }

    private init(width: Int, height: Int, coverage: [UInt8], isOpaque: Bool, origin: (x: Int, y: Int)) {
        (self.width, self.height, self.coverage, self.isOpaque, self.origin) = (width, height, coverage, isOpaque, origin)
    }

    func cropped() -> Raster? {
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            for x in 0..<width where coverage[y * width + x] > 40 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }
        let rows = (minY...maxY).flatMap { y in coverage[(y * width + minX)...(y * width + maxX)] }
        return Raster(width: maxX - minX + 1, height: maxY - minY + 1, coverage: rows, isOpaque: isOpaque, origin: (minX, minY))
    }

    func crop(of source: CGImage) -> CGImage? {
        source.cropping(to: CGRect(x: origin.x, y: origin.y, width: width, height: height))
    }

    func maskImage() -> CGImage? {
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        for index in coverage.indices { pixels[index * 4 + 3] = coverage[index] }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}

/// Coverage at a fixed low resolution, in normalized coordinates.
private struct CoverageGrid {
    let columns: Int
    let rows: Int
    let values: [Float]
    /// The normalized size of one cell.
    let cell: Float
    var halfSize: SIMD2<Float> { SIMD2(Float(columns), Float(rows)) * cell / 2 }

    init(_ raster: Raster, resolution: Int) {
        let scale = Double(max(raster.width, raster.height)) / Double(resolution)
        let columns = max(1, Int((Double(raster.width) / scale).rounded()))
        let rows = max(1, Int((Double(raster.height) / scale).rounded()))
        var values = [Float](repeating: 0, count: columns * rows)
        for row in 0..<rows {
            let y0 = row * raster.height / rows, y1 = max(y0 + 1, (row + 1) * raster.height / rows)
            for column in 0..<columns {
                let x0 = column * raster.width / columns, x1 = max(x0 + 1, (column + 1) * raster.width / columns)
                var sum = 0
                for y in y0..<y1 { for x in x0..<x1 { sum += Int(raster.coverage[y * raster.width + x]) } }
                values[row * columns + column] = Float(sum) / Float((y1 - y0) * (x1 - x0) * 255)
            }
        }
        (self.columns, self.rows, self.values) = (columns, rows, values)
        cell = 1 / Float(resolution)
    }

    func cells(spacing: Float, threshold: Float, staggered: Bool) -> [(position: SIMD2<Float>, coverage: Float)] {
        let half = halfSize
        let across = Int((half.x * 2 / spacing).rounded(.up)), down = Int((half.y * 2 / spacing).rounded(.up))
        var result: [(SIMD2<Float>, Float)] = []
        for row in 0...down {
            for column in 0...across {
                let shift: Float = staggered && row % 2 == 1 ? 0.5 : 0
                let position = SIMD2(Float(column) + shift - Float(across) / 2, Float(row) - Float(down) / 2) * spacing
                let coverage = average(around: position, reach: spacing / 2)
                if coverage > threshold { result.append((position, coverage)) }
            }
        }
        return result
    }

    private func average(around position: SIMD2<Float>, reach: Float) -> Float {
        let center = (position + halfSize) / cell
        let radius = reach / cell
        let x0 = Int((center.x - radius).rounded()), x1 = max(x0, Int((center.x + radius).rounded()) - 1)
        let y0 = Int((center.y - radius).rounded()), y1 = max(y0, Int((center.y + radius).rounded()) - 1)
        var sum: Float = 0
        for y in max(0, y0)...max(0, y1) where y < rows {
            for x in max(0, x0)...max(0, x1) where x < columns { sum += values[y * columns + x] }
        }
        return sum / Float((x1 - x0 + 1) * (y1 - y0 + 1))
    }

    /// Filled cells that touch an empty one.
    func edgePoints() -> [SIMD2<Float>] {
        func isFilled(_ x: Int, _ y: Int) -> Bool {
            x >= 0 && y >= 0 && x < columns && y < rows && values[y * columns + x] > 0.5
        }
        var result: [SIMD2<Float>] = []
        for y in 0..<rows {
            for x in 0..<columns where isFilled(x, y) {
                if !isFilled(x - 1, y) || !isFilled(x + 1, y) || !isFilled(x, y - 1) || !isFilled(x, y + 1) {
                    result.append(SIMD2(Float(x) + 0.5, Float(y) + 0.5) * cell - halfSize)
                }
            }
        }
        return result
    }
}

/// Repeatable randomness, so a flow looks the same every time.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func next(in range: ClosedRange<Float>) -> Float { Float.random(in: range, using: &self) }
}
