import InteractiveIntro
import SwiftUI

/// One stage for every flow. A swipe reshapes it into the next one, and the screen takes that flow's colors.
struct HomeView: View {
    @State var look: Look
    @State private var category: IntroCategory?
    @State private var selection: String?
    @State private var playing: DemoFlow?
    @State private var showsAll = false
    @State private var showsColors = false
    @GestureState private var touch: CGPoint?
    @Environment(\.verticalSizeClass) private var height

    private var flows: [DemoFlow] { DemoFlow.all(in: category) }

    var body: some View {
        let flows = flows
        let index = flows.firstIndex { $0.id == selection } ?? 0
        let flow = flows[index]
        let theme = flow.theme(colors: look.colors)
        let palette = theme.palette
        let layout = height == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))

        VStack(spacing: 0) {
            Group {
                bar(palette)
                categories(palette)
            }
            // On its side a phone has no room for big headers.
            .dynamicTypeSize(...(height == .compact ? DynamicTypeSize.large : .accessibility3))
            layout {
                stage(flows, flow, palette)
                details(flows, index, theme)
            }
        }
        .foregroundStyle(palette.ink)
        .background { palette.background.ignoresSafeArea() }
        .animation(.smooth(duration: 0.45), value: flow.id)
        .animation(.smooth(duration: 0.45), value: look.id)
        .preferredColorScheme(theme.colorScheme)
        .sensoryFeedback(.selection, trigger: flow.id)
        .fullScreenCover(item: $playing) { flow in FlowPlayer(flow: flow, colors: look.colors) { playing = nil } }
        .sheet(isPresented: $showsAll) {
            GalleryView(flows: flows, colors: look.colors) { selection = $0.id; showsAll = false }
        }
        .sheet(isPresented: $showsColors) {
            LookBar(look: $look)
                .padding(.top, 14)
                .presentationDetents([.height(150)])
                .presentationDragIndicator(.visible)
                .presentationBackgroundInteraction(.enabled)
        }
    }

    // MARK: Pieces

    private func bar(_ palette: IntroPalette) -> some View {
        HStack(spacing: 4) {
            Text("Interactive Intro").font(.headline).accessibilityAddTraits(.isHeader)
            Spacer()
            button("Colors", "paintpalette") { showsColors = true }.accessibilityIdentifier("home.colors")
            button("All flows", "square.grid.2x2") { showsAll = true }.accessibilityIdentifier("home.all")
        }
        .padding(.leading, 24)
        .padding(.trailing, 12)
    }

    private func button(_ name: LocalizedStringKey, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(name, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .buttonStyle(.plain)
    }

    private func categories(_ palette: IntroPalette) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 22) {
                chip("All", nil, palette)
                ForEach(IntroCategory.allCases) { chip($0.rawValue, $0, palette) }
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ name: String, _ value: IntroCategory?, _ palette: IntroPalette) -> some View {
        let isSelected = category == value
        return Button {
            category = value
            selection = nil
        } label: {
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? palette.ink : palette.secondaryInk)
                .frame(minHeight: 44)
                .overlay(alignment: .bottom) {
                    Capsule().fill(palette.accent).frame(height: 3).padding(.bottom, 6).opacity(isSelected ? 1 : 0)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("category.\(name)")
    }

    /// The particles stay where they are. Only the empty pages over them scroll.
    private func stage(_ flows: [DemoFlow], _ flow: DemoFlow, _ palette: IntroPalette) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(flows) { _ in
                    Color.clear.contentShape(Rectangle()).containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: Binding(get: { flow.id }, set: { if let id = $0 { selection = id } }))
        .id(category)
        .onTapGesture { playing = flow }
        .background {
            IntroArtworkView(flow.artwork, theme: IntroTheme(palette: palette, particles: IntroParticles(count: 1800)), touch: touch)
                .padding(24)
                .frame(maxWidth: 460)
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0).updating($touch) { value, state, _ in
                state = CGPoint(x: value.location.x - 24, y: value.location.y - 24)
            }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: flow.name))
        .accessibilityValue(Text(verbatim: flow.summary))
        .accessibilityAdjustableAction { direction in
            step(direction == .increment ? 1 : -1, in: flows)
        }
        .accessibilityIdentifier("home.stage")
    }

    private func details(_ flows: [DemoFlow], _ index: Int, _ theme: IntroTheme) -> some View {
        let flow = flows[index]
        return VStack(spacing: 10) {
            Text(verbatim: flow.name)
                .font(theme.typography.title)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .id(flow.id)
                .transition(.opacity)
                .accessibilityIdentifier("home.name.\(flow.id)")
            Text(verbatim: flow.summary)
                .font(.body)
                .foregroundStyle(theme.palette.secondaryInk)
                .multilineTextAlignment(.center)
                .lineLimit(3, reservesSpace: height != .compact)
                .minimumScaleFactor(0.7)
            HStack(spacing: 6) {
                button("Previous flow", "chevron.backward") { step(-1, in: flows) }
                    .disabled(index == 0).opacity(index == 0 ? 0.3 : 1).accessibilityIdentifier("home.previous")
                Text(verbatim: "\(index + 1) / \(flows.count)")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(theme.palette.secondaryInk)
                    .contentTransition(.numericText(value: Double(index)))
                    .frame(minWidth: 56)
                button("Next flow", "chevron.forward") { step(1, in: flows) }
                    .disabled(index == flows.count - 1).opacity(index == flows.count - 1 ? 0.3 : 1).accessibilityIdentifier("home.next")
            }
            Button { playing = flow } label: { Text("Play").frame(maxWidth: .infinity) }
                .buttonStyle(IntroButtonStyle(theme: theme))
                .accessibilityIdentifier("home.play")
        }
        .frame(maxWidth: 460)
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func step(_ offset: Int, in flows: [DemoFlow]) {
        let index = (flows.firstIndex { $0.id == selection } ?? 0) + offset
        if flows.indices.contains(index) { withAnimation(.smooth(duration: 0.5)) { selection = flows[index].id } }
    }
}
