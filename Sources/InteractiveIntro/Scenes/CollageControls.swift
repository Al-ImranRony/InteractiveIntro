import SwiftUI

/// Pulls the photos together, then changes their layout.
struct ArrangeControls: View {
    let collage: IntroCollage
    let context: IntroStepContext
    let dragHint: LocalizedStringResource
    let tapHint: LocalizedStringResource
    let description: LocalizedStringResource
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { hint }
            // Nothing drifts with Reduce Motion, so the photos start out together.
            .onChange(of: reduceMotion && !collage.isEmpty, initial: true) { _, isStill in
                if isStill { _ = collage.gather() }
            }
            .onTapGesture { if collage.isGathered { collage.nextLayout() } }
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged {
                        collage.finger = $0.location
                        collage.pulled(by: hypot($0.translation.width, $0.translation.height))
                    }
                    .onEnded { _ in collage.released() },
                // Once gathered, a swipe belongs to the pager.
                including: collage.isGathered || collage.isEmpty ? .subviews : .all
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(description))
            .accessibilityAddTraits(.isImage)
            .accessibilityAction(named: Text(tapHint)) { if !collage.gather() { collage.nextLayout() } }
            .accessibilityIdentifier("intro.scene")
            .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.7), trigger: collage.landed) { old, new in
                context.isActive && context.theme.haptics && new > old
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: collage.layout) { _, _ in context.theme.haptics }
    }

    private var hint: some View {
        Text(collage.isGathered ? tapHint : dragHint)
            .font(context.theme.typography.caption)
            .foregroundStyle(context.palette.ink)
            .contentTransition(.opacity)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(context.palette.surface.opacity(0.92), in: Capsule())
            // The layout hint has done its job after the first tap.
            .opacity(collage.isEmpty || collage.pull > 0 || collage.layout > 0 ? 0 : 1)
            .animation(.smooth(duration: 0.35), value: collage.isGathered)
            .animation(.smooth(duration: 0.25), value: collage.pull > 0)
            .animation(.smooth(duration: 0.25), value: collage.layout)
    }
}

/// Swipes through the posts. An empty scroll view gives them the system's own feel, and hands the swipe on
/// to the pager at either end.
struct PostControls: View {
    let collage: IntroCollage
    let description: LocalizedStringResource
    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { _ in Color.clear.contentShape(Rectangle()).frame(width: proxy.size.width) }
                }
                .onGeometryChange(for: Double.self) { [layoutDirection, width = proxy.size.width] content in
                    let frame = content.frame(in: .scrollView(axis: .horizontal))
                    guard width > 0 else { return 0 }
                    return Double((layoutDirection == .rightToLeft ? frame.maxX - width : -frame.minX) / width)
                } action: { collage.page = $0 }
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(description))
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("intro.scene")
    }
}

struct YoursControls: View {
    let collage: IntroCollage
    let isCarousel: () -> Bool
    let description: LocalizedStringResource

    var body: some View {
        if isCarousel() {
            PostControls(collage: collage, description: description)
        } else {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { collage.nextLayout() }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(description))
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("intro.scene")
        }
    }
}
