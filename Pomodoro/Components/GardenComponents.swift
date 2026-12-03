import SwiftUI

// MARK: - Plant

/// One tomato plant, drawn by hand in a `Canvas` (cheap even for a hundred of them).
/// The `stage` decides how big it is and whether it blooms or carries fruit.
struct PlantView: View {
    let stage: GardenStage
    /// 0…1, gives every plant its own height, sway and fruit.
    let seed: Double

    var body: some View {
        Canvas(renderer: PlantPainter.renderer(stage: stage, seed: seed))
            .accessibilityHidden(true)
    }
}

/// Drawing code is `nonisolated`: SwiftUI may run `Canvas` renderers on its
/// async render thread, where main-actor code would trap.
private nonisolated struct PlantPainter {
    static func renderer(stage: GardenStage, seed: Double) -> @Sendable (inout GraphicsContext, CGSize) -> Void {
        { context, size in
            PlantPainter(stage: stage, seed: seed, size: size).draw(in: &context)
        }
    }

    let stage: GardenStage
    let seed: Double
    let size: CGSize

    private var w: CGFloat { size.width }
    private var h: CGFloat { size.height }

    private var heightFactor: CGFloat {
        let base: CGFloat = switch stage {
        case .sprouting: 0.3
        case .growing: 0.56
        case .blooming: 0.74
        case .fruiting: 0.84
        }
        return base * (0.9 + 0.14 * seed)
    }

    private var base: CGPoint { CGPoint(x: w / 2, y: h * 0.98) }
    private var sway: CGFloat { (seed - 0.5) * w * 0.28 }

    /// Point on the stem at `t` (0 = ground, 1 = top).
    private func stemPoint(_ t: CGFloat) -> CGPoint {
        let top = h * heightFactor
        // Quadratic bend – the stem leans a little to one side.
        let x = base.x + sway * (2 * t * (1 - t) * 0.9 + t * t * 0.6)
        return CGPoint(x: x, y: base.y - top * t)
    }

    func draw(in context: inout GraphicsContext) {
        drawStem(in: &context)
        drawLeaves(in: &context)
        if stage >= .blooming { drawFlowers(in: &context) }
        if stage == .fruiting { drawFruit(in: &context) }
    }

    private func drawStem(in context: inout GraphicsContext) {
        var stem = Path()
        stem.move(to: stemPoint(0))
        for step in 1...12 {
            stem.addLine(to: stemPoint(CGFloat(step) / 12))
        }
        let width = max(1.4, w * (stage == .sprouting ? 0.045 : 0.06))
        context.stroke(
            stem,
            with: .linearGradient(
                Gradient(colors: [Theme.leafDeep, Theme.leaf]),
                startPoint: base,
                endPoint: stemPoint(1)
            ),
            style: StrokeStyle(lineWidth: width, lineCap: .round)
        )
    }

    private func drawLeaves(in context: inout GraphicsContext) {
        let positions: [CGFloat] = switch stage {
        case .sprouting: [1.0]
        case .growing: [0.45, 0.85]
        case .blooming, .fruiting: [0.3, 0.58, 0.85]
        }
        for (index, t) in positions.enumerated() {
            let attach = stemPoint(t)
            let isCotyledon = stage == .sprouting
            let length = w * (isCotyledon ? 0.3 : 0.42 - 0.06 * t)
            let leafSize = CGSize(width: length, height: length * (isCotyledon ? 0.62 : 0.5))
            // Alternate sides, the cotyledons get a symmetric pair.
            let sides: [CGFloat] = isCotyledon ? [-1, 1] : [index.isMultiple(of: 2) == (seed > 0.5) ? -1 : 1, 0]
            for side in sides where side != 0 {
                var leafContext = context
                leafContext.translateBy(x: attach.x, y: attach.y)
                leafContext.scaleBy(x: side, y: 1)
                leafContext.rotate(by: .degrees(-28 - 14 * seed))
                let rect = CGRect(x: 0, y: -leafSize.height / 2, width: leafSize.width, height: leafSize.height)
                let shade = t < 0.5 ? Theme.leafDeep : Theme.leaf
                leafContext.fill(
                    LeafShape(curl: 0.25).path(in: rect),
                    with: .linearGradient(
                        Gradient(colors: [shade, Theme.unripe]),
                        startPoint: CGPoint(x: 0, y: 0),
                        endPoint: CGPoint(x: leafSize.width, y: 0)
                    )
                )
                if leafSize.width > 10 {
                    leafContext.stroke(
                        LeafMidribShape(curl: 0.25).path(in: rect),
                        with: .color(Theme.leafDeep.opacity(0.45)),
                        lineWidth: 0.6
                    )
                }
            }
        }
    }

    private func drawFlowers(in context: inout GraphicsContext) {
        let count = stage == .fruiting ? 1 : 2
        let radius = w * 0.075
        for index in 0..<count {
            let t: CGFloat = index == 0 ? 0.98 : 0.7
            let point = stemPoint(t)
            let center = CGPoint(x: point.x + (index == 0 ? 0 : -w * 0.14), y: point.y - radius * 0.6)
            for petal in 0..<5 {
                let angle = Double(petal) / 5 * 2 * .pi + seed
                let petalCenter = CGPoint(
                    x: center.x + cos(angle) * radius * 0.75,
                    y: center.y + sin(angle) * radius * 0.75
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: petalCenter.x - radius * 0.55, y: petalCenter.y - radius * 0.55,
                                           width: radius * 1.1, height: radius * 1.1)),
                    with: .color(Color(red: 1, green: 0.84, blue: 0.25))
                )
            }
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - radius * 0.4, y: center.y - radius * 0.4,
                                       width: radius * 0.8, height: radius * 0.8)),
                with: .color(Theme.orange)
            )
        }
    }

    private func drawFruit(in context: inout GraphicsContext) {
        let count = 1 + Int(seed * 2.99)
        let radius = w * 0.13
        let anchors: [(t: CGFloat, dx: CGFloat)] = [(0.5, 0.2), (0.72, -0.2), (0.32, -0.18)]
        for index in 0..<count {
            let anchor = anchors[index]
            let point = stemPoint(anchor.t)
            let center = CGPoint(x: point.x + anchor.dx * w, y: point.y + radius * 0.9)
            let ripeness = min(1, 0.55 + seed * 0.5 - Double(index) * 0.2)
            let color = Theme.ripeColor(ripeness)

            // Tiny stalk from the stem to the fruit.
            var stalk = Path()
            stalk.move(to: point)
            stalk.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius),
                               control: CGPoint(x: center.x, y: point.y))
            context.stroke(stalk, with: .color(Theme.leafDeep), lineWidth: 1)

            let rect = CGRect(x: center.x - radius, y: center.y - radius * 0.9, width: radius * 2, height: radius * 1.8)
            context.fill(
                TomatoBodyShape().path(in: rect),
                with: .radialGradient(
                    Gradient(colors: [color.mix(with: .white, by: 0.25), color, color.mix(with: .black, by: 0.3)]),
                    center: CGPoint(x: rect.midX - radius * 0.35, y: rect.midY - radius * 0.35),
                    startRadius: 0,
                    endRadius: radius * 1.5
                )
            )
            // Little star-shaped calyx.
            for sepal in 0..<5 {
                let angle = Double(sepal) / 5 * 2 * .pi - .pi / 2
                var line = Path()
                line.move(to: CGPoint(x: center.x, y: rect.minY + 1))
                line.addLine(to: CGPoint(x: center.x + cos(angle) * radius * 0.5,
                                         y: rect.minY + 1 + sin(angle) * radius * 0.3))
                context.stroke(line, with: .color(Theme.leafDeep), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
    }
}

// MARK: - Bed

/// Rows of plants on soil strips.
struct GardenBedView: View {
    let plants: [GardenPlant]
    let stage: GardenStage
    let hiddenCount: Int

    private let perRow = 6

    var body: some View {
        VStack(spacing: 10) {
            if hiddenCount > 0 {
                Text("+ \(CzechPlural.tomatoes(hiddenCount)) ve starších řádcích")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            ForEach(rows.indices, id: \.self) { index in
                GardenRow(plants: rows[index], perRow: perRow, stage: stage)
            }
        }
        .animation(.spring(duration: 0.6), value: plants.count)
    }

    private var rows: [[GardenPlant]] {
        stride(from: 0, to: plants.count, by: perRow).map {
            Array(plants[$0..<min($0 + perRow, plants.count)])
        }
    }
}

private struct GardenRow: View {
    let plants: [GardenPlant]
    let perRow: Int
    let stage: GardenStage

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<perRow, id: \.self) { slot in
                Group {
                    if slot < plants.count {
                        PlantView(stage: stage, seed: plants[slot].seed)
                            .transition(.scale(scale: 0.2, anchor: .bottom).combined(with: .opacity))
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 64)
            }
        }
        .padding(.horizontal, 6)
        .background(alignment: .bottom) { SoilStrip().frame(height: 14).offset(y: 6) }
    }
}

/// A strip of soil with a few crumbs.
struct SoilStrip: View {
    var body: some View {
        Canvas(renderer: Self.draw)
    }

    private nonisolated static func draw(_ context: inout GraphicsContext, size: CGSize) {
        let soil = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2)
        context.fill(soil, with: .linearGradient(
            Gradient(colors: [Color(red: 0.55, green: 0.36, blue: 0.24), Color(red: 0.40, green: 0.25, blue: 0.16)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
        ))
        var generator = SeededGenerator(seed: 7)
        for _ in 0..<Int(size.width / 9) {
            let x = CGFloat.random(in: 6...(size.width - 6), using: &generator)
            let y = CGFloat.random(in: 3...(size.height - 3), using: &generator)
            let r = CGFloat.random(in: 0.8...1.8, using: &generator)
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r)),
                         with: .color(.black.opacity(0.18)))
        }
    }
}

/// Deterministic random numbers so the soil doesn't flicker between renders.
private nonisolated struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

// MARK: - Stage

struct GardenStageCard: View {
    let stage: GardenStage
    let streak: Int
    let longestStreak: Int
    let progress: Double
    let hint: String

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().fill(Theme.leafSoft)
                PlantView(stage: stage, seed: 0.35)
                    .padding(8)
            }
            .frame(width: 72, height: 72)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Fáze: \(stage.title)")
                        .font(.headline)
                        .foregroundStyle(Theme.leafDeep)
                    Spacer()
                    Label(CzechPlural.days(streak), systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.orange)
                        .contentTransition(.numericText())
                }
                ProgressView(value: progress)
                    .tint(Theme.leaf)
                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if longestStreak > streak {
                    Text("Nejdelší série: \(CzechPlural.days(longestStreak))")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Beds (topics)

/// Chip for one bed in the garden filter.
struct TopicChip: View {
    let title: String
    let symbol: String
    let count: Int?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                Text(title)
                if let count {
                    Text("\(count)")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(isSelected ? .white.opacity(0.25) : Theme.leafSoft, in: .capsule)
                }
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .foregroundStyle(isSelected ? .white : Theme.leafDeep)
            .background(isSelected ? AnyShapeStyle(Theme.leaf) : AnyShapeStyle(Theme.card), in: .capsule)
            .shadow(color: Theme.leafDeep.opacity(isSelected ? 0.25 : 0.06), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Menu on the timer screen: which bed the next tomato goes to.
struct TopicMenu: View {
    let topics: [GardenTopic]
    let selected: GardenTopic?
    /// Tomatoes already grown in the selected bed (or the whole garden).
    let tomatoCount: Int
    let onSelect: (UUID?) -> Void
    let onCreate: () -> Void

    var body: some View {
        Menu {
            Picker("Záhon", selection: Binding(get: { selected?.id }, set: { onSelect($0) })) {
                Label("Bez záhonu", systemImage: "circle.dashed").tag(UUID?.none)
                ForEach(topics) { topic in
                    Label(topic.name, systemImage: topic.symbol).tag(Optional(topic.id))
                }
            }
            Divider()
            Button("Nový záhon…", systemImage: "plus", action: onCreate)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: selected?.symbol ?? "camera.macro")
                Text(selected.map { "Záhon: \($0.name)" } ?? "Vyber záhon")
                    .lineLimit(1)
                HStack(spacing: 3) {
                    TomatoView(showsDewDrop: false)
                        .frame(width: 13, height: 13)
                    Text("\(tomatoCount)")
                        .contentTransition(.numericText())
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(.white.opacity(0.7), in: .capsule)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .font(.footnote.weight(.semibold))
            .animation(.smooth, value: tomatoCount)
            .foregroundStyle(Theme.leafDeep)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Theme.leafSoft, in: .capsule)
        }
        .accessibilityLabel((selected.map { "Záhon \($0.name)" } ?? "Bez záhonu") + ", \(CzechPlural.tomatoes(tomatoCount))")
        .accessibilityHint("Vyber, pro co pěstuješ další rajče")
    }
}

/// Create / edit a bed. Works on its own copy of the draft, so parent re-renders
/// (e.g. the ticking timer) can't touch it while the sheet is being dismissed.
struct TopicEditorView: View {
    let onSave: (TopicDraft) -> Void
    let onCancel: () -> Void

    @State private var draft: TopicDraft

    init(draft: TopicDraft, onSave: @escaping (TopicDraft) -> Void, onCancel: @escaping () -> Void) {
        _draft = State(initialValue: draft)
        self.onSave = onSave
        self.onCancel = onCancel
    }

    @FocusState private var nameFocused: Bool
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Např. Státnice, Moje aplikace…", text: $draft.name)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .onSubmit { if draft.isValid { onSave(draft) } }
                } header: {
                    Text("Na čem pracuješ")
                } footer: {
                    Text("Každé rajče sklizené s tímto záhonem vyroste právě tady.")
                }

                Section("Cedulka") {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(GardenTopic.symbols, id: \.self) { symbol in
                            let isSelected = draft.symbol == symbol
                            Button {
                                draft.symbol = symbol
                            } label: {
                                Image(systemName: symbol)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .foregroundStyle(isSelected ? .white : Theme.leafDeep)
                                    .background(isSelected ? Theme.leaf : Theme.leafSoft, in: .circle)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(symbol)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(draft.isNew ? "Nový záhon" : "Upravit záhon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(draft.isNew ? "Založit" : "Uložit") { onSave(draft) }
                        .disabled(!draft.isValid)
                }
            }
            .onAppear { if draft.isNew { nameFocused = true } }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Badges

/// Round medal with a progress ring.
struct BadgeMedal: View {
    let status: BadgeStatus
    var size: CGFloat = 64

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(status.isUnlocked
                          ? AnyShapeStyle(LinearGradient(colors: [Theme.orange, Theme.tomato],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Theme.leafSoft))
                Circle()
                    .stroke(Theme.leaf.opacity(0.2), lineWidth: 4)
                    .padding(-6)
                Circle()
                    .trim(from: 0, to: status.progress)
                    .stroke(status.isUnlocked ? Theme.tomato : Theme.leaf,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(-6)
                Image(systemName: status.kind.symbol)
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(status.isUnlocked ? .white : Theme.leafDeep.opacity(0.45))
            }
            .frame(width: size, height: size)
            .padding(6)

            VStack(spacing: 2) {
                Text(status.kind.title)
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                Text(status.progressText)
                    .font(.caption2)
                    .foregroundStyle(status.isUnlocked ? Theme.tomato : .secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(status.kind.title), \(status.isUnlocked ? "získáno" : status.progressText). \(status.kind.detail)")
    }
}

/// Sheet shown when a new badge is earned.
struct BadgeCelebrationView: View {
    let badge: BadgeKind
    let onDismiss: () -> Void

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 8)
            ZStack {
                ForEach(0..<8, id: \.self) { index in
                    TomatoView(showsDewDrop: false)
                        .frame(width: 22, height: 22)
                        .offset(y: appeared ? -92 : -20)
                        .rotationEffect(.degrees(Double(index) * 45))
                        .opacity(appeared ? 1 : 0)
                }
                BadgeMedal(
                    status: BadgeStatus(kind: badge, unlockedAt: .now, progress: 1, progressText: "Získáno"),
                    size: 96
                )
                .frame(width: 140)
                .scaleEffect(appeared ? 1 : 0.4)
            }
            .frame(height: 210)

            Text("Nový odznak!")
                .font(.title.bold())
                .foregroundStyle(Theme.tomato)
            Text(badge.detail)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            Spacer(minLength: 8)

            Button(action: onDismiss) {
                Text("Paráda!")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.tomato)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        .padding()
        .presentationDetents([.medium])
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.45)) { appeared = true }
        }
    }
}

#Preview("Rostliny") {
    HStack(alignment: .bottom) {
        ForEach(GardenStage.allCases, id: \.self) { stage in
            PlantView(stage: stage, seed: 0.7).frame(width: 60, height: 90)
        }
    }
    .padding()
}

// MARK: - Transplanting

/// Offers to plant tomatoes harvested without a bed into one of the beds.
struct UnassignedHarvestCard: View {
    let count: Int
    let topics: [GardenTopic]
    let onTransplant: (GardenTopic) -> Void
    let onCreateTopic: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.leafSoft)
                Image(systemName: "shippingbox.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.leafDeep)
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(CzechPlural.tomatoes(count)) bez záhonu")
                    .font(.headline)
                    .foregroundStyle(Theme.leafDeep)
                Text("Přesaď je do záhonu, ať rostou tam, kam patří.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if topics.isEmpty {
                Button("Založit", systemImage: "plus", action: onCreateTopic)
                    .labelStyle(.titleOnly)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.leaf)
            } else {
                Menu {
                    Section("Přesadit do záhonu") {
                        ForEach(topics) { topic in
                            Button(topic.name, systemImage: topic.symbol) { onTransplant(topic) }
                        }
                    }
                } label: {
                    Text("Přesadit")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .foregroundStyle(.white)
                        .background(Theme.leaf, in: .capsule)
                }
            }
        }
        .card()
    }
}
