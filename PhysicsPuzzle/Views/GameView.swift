import SwiftUI
import UIKit

struct GameView: View {
    @AppStorage("physicsPuzzle.highestLevel") private var highestLevel = 1
    @AppStorage("physicsPuzzle.currentLevel") private var level = 1
    @AppStorage("physicsPuzzle.clearedCount") private var clearedCount = 0

    @State private var puzzle = PuzzleGenerator.make(level: 1)
    @State private var placements: [WeightPlacement] = []
    @State private var selectedWeightID: UUID?
    @State private var selectedTab = 0
    @State private var hintStep = 0
    @State private var showSuccess = false

    private var remainingWeights: [PuzzleWeight] {
        puzzle.weights.filter { weight in !placements.contains { $0.weight.id == weight.id } }
    }
    private var leftMoment: Int { PhysicsEngine.totalMoment(for: .left, placements: placements) }
    private var rightMoment: Int { PhysicsEngine.totalMoment(for: .right, placements: placements) }
    private var isSolved: Bool {
        remainingWeights.isEmpty && !placements.isEmpty && PhysicsEngine.isBalanced(placements)
    }

    var body: some View {
        PhysicsPuzzleNativeTabs(
            selectedIndex: $selectedTab,
            tabs: [
                NativeTabItem(title: "解く", symbol: "scale.3d", content: AnyView(puzzleScreen)),
                NativeTabItem(title: "ヒント", symbol: "lightbulb", content: AnyView(
                    HintScreen(level: level, leftMoment: leftMoment, rightMoment: rightMoment,
                               remainingWeights: remainingWeights, hintStep: $hintStep)
                )),
                NativeTabItem(title: "スコア", symbol: "trophy", content: AnyView(
                    ScoreScreen(level: level, highestLevel: highestLevel, clearedCount: clearedCount)
                ))
            ]
        )
        .alert("バランス成功！", isPresented: $showSuccess) {
            Button("次のレベルへ", action: advanceLevel)
            Button("あとで", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。レベル\(level)クリア！")
        }
        .onChange(of: isSolved) { _, solved in
            if solved { showSuccess = true }
        }
        .onAppear {
            if puzzle.level != level { puzzle = PuzzleGenerator.make(level: level) }
        }
    }

    private var puzzleScreen: some View {
        NavigationStack {
            ZStack {
                // The SwiftUI screen owns its background edge-to-edge.
                // UIHostingController's UIKit background is kept clear below,
                // so no systemBackground bands appear above/below the content.
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea(.container, edges: .all)

                ScrollView(.vertical) {
                    VStack(spacing: 10) {
                        balanceBoard
                        momentCard
                        weightTray
                        HStack(spacing: 12) {
                            Button(action: resetPuzzle) {
                                Label("やり直す", systemImage: "arrow.counterclockwise")
                                    .frame(maxWidth: .infinity, minHeight: 48)
                            }
                            .buttonStyle(.bordered)

                            Button(action: loadNewPuzzle) {
                                Label("問題を更新", systemImage: "shuffle")
                                    .frame(maxWidth: .infinity, minHeight: 48)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 16)
                }
                .scrollIndicators(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("LEVEL \(level)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(uiColor: .systemGroupedBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { selectedTab = 1 } label: {
                        Image(systemName: "lightbulb")
                    }
                    .accessibilityLabel("ヒントを見る")
                }
            }
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea(.container, edges: .all))
    }

    private var balanceBoard: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                sideSlots(.left)
                sideSlots(.right)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                Rectangle()
                    .fill(Color.primary.opacity(0.75))
                    .frame(height: 7)
                    .clipShape(Capsule())
                    .overlay {
                        Circle()
                            .fill(.orange)
                            .frame(width: 15, height: 15)
                    }
                Triangle()
                    .fill(Color.orange.gradient)
                    .frame(width: 56, height: 34)
                    .offset(y: -1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(.background, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }

    private func sideSlots(_ side: BeamSide) -> some View {
        VStack(spacing: 5) {
            Text(side.title + "側")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            ForEach(puzzle.slotDistances.reversed(), id: \.self) { distance in
                slotButton(side: side, distance: distance)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func slotButton(side: BeamSide, distance: Int) -> some View {
        let placed = placements.filter { placement in
            placement.side == side && placement.distance == distance
        }

        return Button {
            guard let weightID = selectedWeightID else { return }
            _ = placeWeight(id: weightID, on: side, distance: distance)
        } label: {
            slotButtonLabel(placed: placed, distance: distance)
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { items, _ in
            guard let rawID = items.first,
                  let weightID = UUID(uuidString: rawID) else {
                return false
            }
            if placements.contains(where: { $0.weight.id == weightID }) {
                return moveWeight(id: weightID, to: side, distance: distance)
            }
            return placeWeight(id: weightID, on: side, distance: distance)
        }
        .modifier(ConditionalSlotDrag(weightID: placed.first?.weight.id))
        .accessibilityLabel("\(side.title)側、距離\(distance)。重りをドラッグして配置・移動")
    }

    private func slotButtonLabel(placed: [WeightPlacement], distance: Int) -> some View {
        let isEmpty = placed.isEmpty
        let massText = placed.map { String($0.weight.mass) }.joined(separator: " + ")
        let backgroundColor: Color = isEmpty
            ? Color(uiColor: .tertiarySystemFill)
            : .teal
        let distanceTextColor: Color = isEmpty ? .secondary : .white.opacity(0.85)

        return VStack(spacing: 2) {
            if isEmpty {
                Image(systemName: "plus")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            } else {
                Text(massText)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }

            Text("距離 \(distance)")
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(distanceTextColor)
        }
        .frame(maxWidth: .infinity, minHeight: 36)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 10))
    }

    private var momentCard: some View {
        HStack(spacing: 0) {
            momentValue(title: "左のモーメント", value: leftMoment, color: .blue)
            Divider().frame(height: 42)
            momentValue(title: "右のモーメント", value: rightMoment, color: .pink)
        }.padding(.vertical, 8).background(.background, in: RoundedRectangle(cornerRadius: 16))
    }

    private func momentValue(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text("\(value)").font(.title2.bold().monospacedDigit()).foregroundStyle(color)
        }.frame(maxWidth: .infinity)
    }

    private var weightTray: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("重り").font(.headline)
                Spacer()
                Text("残り \(remainingWeights.count) 個").font(.caption).foregroundStyle(.secondary)
            }
            if remainingWeights.isEmpty {
                Text(isSolved ? "クリア！" : "左右のモーメントを確認しよう")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 56)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 9)], spacing: 9) {
                    ForEach(remainingWeights) { weight in
                        Button { selectedWeightID = selectedWeightID == weight.id ? nil : weight.id } label: {
                            VStack(spacing: 3) {
                                Image(systemName: "scalemass.fill").font(.title3)
                                Text("\(weight.mass) kg").font(.caption.bold().monospacedDigit())
                            }
                            .foregroundStyle(selectedWeightID == weight.id ? .white : .primary)
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .background(selectedWeightID == weight.id ? Color.indigo : Color(uiColor: .secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .draggable(weight.id.uuidString)
                    }
                }
            }
            Text("重りを天秤の置き場へドラッグ。タップで選んでから置き場をタップしてもOK。")
                .font(.caption2).foregroundStyle(.secondary)
        }.padding(14).background(.background, in: RoundedRectangle(cornerRadius: 20))
    }

    @discardableResult
    private func placeWeight(id: UUID, on side: BeamSide, distance: Int) -> Bool {
        guard let weight = remainingWeights.first(where: { $0.id == id }) else { return false }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    @discardableResult
    private func moveWeight(id: UUID, to side: BeamSide, distance: Int) -> Bool {
        guard let index = placements.firstIndex(where: { $0.weight.id == id }) else { return false }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            let existing = placements.remove(at: index)
            placements.append(WeightPlacement(weight: existing.weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    private func resetPuzzle() {
        placements.removeAll()
        selectedWeightID = nil
        hintStep = 0
    }

    private func loadNewPuzzle() {
        resetPuzzle()
        puzzle = PuzzleGenerator.make(level: level)
    }

    private func advanceLevel() {
        guard isSolved else { return }
        clearedCount += 1
        level += 1
        highestLevel = max(highestLevel, level)
        resetPuzzle()
        puzzle = PuzzleGenerator.make(level: level)
        selectedTab = 0
    }
}

private struct ConditionalSlotDrag: ViewModifier {
    let weightID: UUID?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let weightID {
            content.draggable(weightID.uuidString)
        } else {
            content
        }
    }
}

private struct NativeTabItem {
    let title: String
    let symbol: String
    let content: AnyView
}

// Mirrors StudyAI: UIKit owns the real tab bar, including the iOS 26
// floating Liquid Glass presentation and system safe-area layout.
private struct PhysicsPuzzleNativeTabs: UIViewControllerRepresentable {
    @Binding var selectedIndex: Int
    let tabs: [NativeTabItem]

    func makeUIViewController(context: Context) -> PhysicsPuzzleNativeTabController {
        PhysicsPuzzleNativeTabController(selectedIndex: $selectedIndex, tabs: tabs)
    }

    func updateUIViewController(_ controller: PhysicsPuzzleNativeTabController, context: Context) {
        controller.update(tabs: tabs, selectedIndex: selectedIndex)
    }
}

// Same UIKit ownership pattern as StudyAI: the controller itself manages
// the child screens, full safe-area layout, and the system tab bar.
private final class PhysicsPuzzleNativeTabController: UITabBarController, UITabBarControllerDelegate {
    @Binding private var selectedIndexBinding: Int
    private var tabItems: [NativeTabItem]

    init(selectedIndex: Binding<Int>, tabs: [NativeTabItem]) {
        _selectedIndexBinding = selectedIndex
        tabItems = tabs
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        view.backgroundColor = .systemGroupedBackground
        installTabs()
        tabBar.isTranslucent = true
        tabBar.tintColor = .systemIndigo
        tabBar.unselectedItemTintColor = .secondaryLabel
    }

    private func installTabs() {
        let controllers = tabItems.map { item -> UIViewController in
            let host = UIHostingController(rootView: item.content)
            host.view.backgroundColor = .clear
            host.view.isOpaque = false
            host.tabBarItem = UITabBarItem(
                title: item.title,
                image: UIImage(systemName: item.symbol),
                selectedImage: UIImage(systemName: item.symbol)
            )
            return host
        }
        setViewControllers(controllers, animated: false)
        selectedIndex = min(max(selectedIndexBinding, 0), max(controllers.count - 1, 0))
    }

    func update(tabs: [NativeTabItem], selectedIndex: Int) {
        tabItems = tabs
        guard isViewLoaded, let controllers = viewControllers else { return }
        for (index, item) in tabs.enumerated() where controllers.indices.contains(index) {
            guard let host = controllers[index] as? UIHostingController<AnyView> else { continue }
            host.rootView = item.content
            host.view.backgroundColor = .clear
            host.view.isOpaque = false
            host.tabBarItem.title = item.title
            host.tabBarItem.image = UIImage(systemName: item.symbol)
            host.tabBarItem.selectedImage = UIImage(systemName: item.symbol)
        }
        let safeIndex = min(max(selectedIndex, 0), max(controllers.count - 1, 0))
        if self.selectedIndex != safeIndex {
            self.selectedIndex = safeIndex
        }
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        selectedIndexBinding = selectedIndex
    }
}

private struct HintScreen: View {
    let level: Int
    let leftMoment: Int
    let rightMoment: Int
    let remainingWeights: [PuzzleWeight]
    @Binding var hintStep: Int

    private var difference: Int { abs(leftMoment - rightMoment) }

    var body: some View {
        NavigationStack {
            List {
                Section("LEVEL \(level) のヒント") {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("ヒントは少しずつ公開されます", systemImage: "lightbulb.fill")
                            .font(.headline).foregroundStyle(.orange)
                        Text(hintText).font(.body).fixedSize(horizontal: false, vertical: true)
                        Button(hintStep >= 3 ? "ヒントを最初から見る" : "次のヒントを見る") {
                            hintStep = hintStep >= 3 ? 1 : hintStep + 1
                        }.buttonStyle(.borderedProminent)
                    }.padding(.vertical, 6)
                }
                Section("現在の状態") {
                    LabeledContent("左のモーメント", value: "\(leftMoment)")
                    LabeledContent("右のモーメント", value: "\(rightMoment)")
                    LabeledContent("差", value: "\(difference)")
                    LabeledContent("残りの重り", value: "\(remainingWeights.count) 個")
                }
                Section("考え方") {
                    Text("モーメント ＝ 重さ × 支点からの距離")
                    Text("左右それぞれのモーメントの合計が同じになると、天秤はつり合います。")
                }
            }
            .navigationTitle("ヒント")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var hintText: String {
        switch hintStep {
        case 0: return "困ったら「次のヒントを見る」を押してください。答えを一度に見せず、段階的に考え方を確認できます。"
        case 1: return "まず左右のモーメントを比べましょう。重りの重さだけでなく、支点からの距離も大切です。"
        case 2: return "重い重りほど支点に近く、軽い重りほど遠くに置くと、つり合いを作りやすくなります。"
        default: return "左右の差は \(difference) です。重りを1つ置くたびに、重さ × 距離 がどちら側にどれだけ加わるかを計算してみましょう。"
        }
    }
}

private struct ScoreScreen: View {
    let level: Int
    let highestLevel: Int
    let clearedCount: Int

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 34)).foregroundStyle(.orange)
                            .frame(width: 64, height: 64)
                            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("最高到達レベル").font(.caption).foregroundStyle(.secondary)
                            Text("LEVEL \(highestLevel)").font(.title.bold().monospacedDigit())
                        }
                    }.padding(.vertical, 8)
                }
                Section("プレイ記録") {
                    LabeledContent("現在のレベル", value: "LEVEL \(level)")
                    LabeledContent("クリアした問題", value: "\(clearedCount) 問")
                    LabeledContent("次の目標", value: "LEVEL \(level + 1)")
                }
                Section {
                    Text("スコアとレベルはこの端末に保存されます。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("スコア")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
