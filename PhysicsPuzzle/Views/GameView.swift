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
        puzzle.weights.filter { weight in
            !placements.contains { $0.weight.id == weight.id }
        }
    }

    private var leftMoment: Int {
        PhysicsEngine.totalMoment(for: .left, placements: placements)
    }

    private var rightMoment: Int {
        PhysicsEngine.totalMoment(for: .right, placements: placements)
    }

    private var isSolved: Bool {
        remainingWeights.isEmpty && !placements.isEmpty && PhysicsEngine.isBalanced(placements)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                PuzzlePlayScreen(
                    level: level,
                    puzzle: puzzle,
                    placements: placements,
                    remainingWeights: remainingWeights,
                    selectedWeightID: $selectedWeightID,
                    leftMoment: leftMoment,
                    rightMoment: rightMoment,
                    isSolved: isSolved,
                    onPlace: placeWeight,
                    onMove: moveWeight,
                    onReset: resetPuzzle,
                    onNewPuzzle: loadNewPuzzle,
                    onShowHint: { selectedTab = 1 }
                )
                .navigationTitle("LEVEL \(level)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            selectedTab = 1
                        } label: {
                            Image(systemName: "lightbulb")
                        }
                        .accessibilityLabel("ヒントを見る")
                    }
                }
            }
            .tabItem { Label("解く", systemImage: "scale.3d") }
            .tag(0)

            NavigationStack {
                HintScreen(
                    level: level,
                    leftMoment: leftMoment,
                    rightMoment: rightMoment,
                    remainingWeights: remainingWeights,
                    hintStep: $hintStep
                )
                .navigationTitle("ヒント")
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem { Label("ヒント", systemImage: "lightbulb") }
            .tag(1)

            NavigationStack {
                ScoreScreen(level: level, highestLevel: highestLevel, clearedCount: clearedCount)
                    .navigationTitle("スコア")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem { Label("スコア", systemImage: "trophy") }
            .tag(2)
        }
        .tint(.indigo)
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
            if puzzle.level != level {
                puzzle = PuzzleGenerator.make(level: level)
            }
        }
    }

    @discardableResult
    private func placeWeight(id: UUID, on side: BeamSide, distance: Int) -> Bool {
        guard let weight = remainingWeights.first(where: { $0.id == id }) else { return false }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    @discardableResult
    private func moveWeight(id: UUID, to side: BeamSide, distance: Int) -> Bool {
        guard let index = placements.firstIndex(where: { $0.weight.id == id }) else { return false }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            let old = placements.remove(at: index)
            placements.append(WeightPlacement(weight: old.weight, side: side, distance: distance))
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

private struct PuzzlePlayScreen: View {
    let level: Int
    let puzzle: BalancePuzzle
    let placements: [WeightPlacement]
    let remainingWeights: [PuzzleWeight]
    @Binding var selectedWeightID: UUID?
    let leftMoment: Int
    let rightMoment: Int
    let isSolved: Bool
    let onPlace: (UUID, BeamSide, Int) -> Bool
    let onMove: (UUID, BeamSide, Int) -> Bool
    let onReset: () -> Void
    let onNewPuzzle: () -> Void
    let onShowHint: () -> Void

    private var difference: Int { abs(leftMoment - rightMoment) }

    var body: some View {
        GeometryReader { geometry in
            ScrollView(.vertical) {
                VStack(spacing: 14) {
                    statusHeader
                    BalanceBoardView(
                        distances: puzzle.slotDistances,
                        placements: placements,
                        selectedWeightID: selectedWeightID,
                        onPlace: onPlace,
                        onMove: onMove
                    )
                    momentSummary
                    WeightTrayView(
                        weights: remainingWeights,
                        selectedWeightID: $selectedWeightID,
                        isSolved: isSolved
                    )
                    actionButtons
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height, alignment: .top)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .scrollIndicators(.hidden)
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
    }

    private var statusHeader: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Text("天秤をつり合わせよう")
                    .font(.headline)
            }
            Spacer(minLength: 4)
            Text("LEVEL \(level)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.indigo.opacity(0.12), in: Capsule())
                .foregroundStyle(.indigo)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
    }

    private var momentSummary: some View {
        VStack(spacing: 10) {
            HStack {
                Text("モーメント")
                    .font(.headline)
                Spacer()
                Text(difference == 0 ? "差 0" : "差 \(difference)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(difference == 0 ? .green : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((difference == 0 ? Color.green : Color.secondary).opacity(0.12), in: Capsule())
            }
            HStack(spacing: 0) {
                MomentValue(title: "LEFT", value: leftMoment, color: .blue)
                Rectangle()
                    .fill(Color.primary.opacity(0.10))
                    .frame(width: 1, height: 42)
                MomentValue(title: "RIGHT", value: rightMoment, color: .pink)
            }
        }
        .padding(15)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button(action: onReset) {
                Label("やり直す", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .tint(.secondary)

            Button(action: onNewPuzzle) {
                Label("問題を更新", systemImage: "shuffle")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

private struct BalanceBoardView: View {
    let distances: [Int]
    let placements: [WeightPlacement]
    let selectedWeightID: UUID?
    let onPlace: (UUID, BeamSide, Int) -> Bool
    let onMove: (UUID, BeamSide, Int) -> Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                sidePanel(.left)
                sidePanel(.right)
            }

            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.primary.opacity(0.72))
                    .frame(height: 8)
                    .overlay {
                        Circle()
                            .fill(.orange.gradient)
                            .frame(width: 19, height: 19)
                            .overlay(Circle().stroke(.background, lineWidth: 2))
                    }
                Triangle()
                    .fill(.orange.gradient)
                    .frame(width: 54, height: 34)
                    .offset(y: -1)
            }
            .padding(.horizontal, 18)
            .padding(.top, 2)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(.background, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        }
    }

    private func sidePanel(_ side: BeamSide) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(side == .left ? Color.blue : Color.pink)
                    .frame(width: 7, height: 7)
                Text(side.title + "側")
                    .font(.subheadline.weight(.bold))
                Spacer(minLength: 0)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                ForEach(distances.reversed(), id: \.self) { distance in
                    slot(side: side, distance: distance)
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func slot(side: BeamSide, distance: Int) -> some View {
        let items = placements.filter { $0.side == side && $0.distance == distance }
        let isEmpty = items.isEmpty

        return Button {
            guard let id = selectedWeightID else { return }
            _ = onPlace(id, side, distance)
        } label: {
            VStack(spacing: 3) {
                if isEmpty {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                    Text("距離 \(distance)")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                } else {
                    Text(items.map { String($0.weight.mass) }.joined(separator: "・"))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text("距離 \(distance)")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                }
            }
            .foregroundStyle(isEmpty ? Color.secondary : Color.white)
            .frame(maxWidth: .infinity, minHeight: 49)
            .background(isEmpty ? Color(uiColor: .tertiarySystemFill) : (side == .left ? Color.blue : Color.pink), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { values, _ in
            guard let raw = values.first, let id = UUID(uuidString: raw) else { return false }
            if placements.contains(where: { $0.weight.id == id }) {
                return onMove(id, side, distance)
            }
            return onPlace(id, side, distance)
        }
        .accessibilityLabel("\(side.title)側、距離\(distance)")
    }
}

private struct MomentValue: View {
    let title: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Text("\(value)")
                .font(.system(size: 25, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WeightTrayView: View {
    let weights: [PuzzleWeight]
    @Binding var selectedWeightID: UUID?
    let isSolved: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("重りを選ぶ")
                    .font(.headline)
                Spacer()
                Text("残り \(weights.count) 個")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if weights.isEmpty {
                Label(isSolved ? "クリア！おめでとう！" : "すべて配置しました", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, minHeight: 64)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                    ForEach(weights) { weight in
                        let selected = selectedWeightID == weight.id
                        Button {
                            selectedWeightID = selected ? nil : weight.id
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: "scalemass.fill")
                                    .font(.title3)
                                Text("\(weight.mass) kg")
                                    .font(.caption.weight(.bold).monospacedDigit())
                            }
                            .foregroundStyle(selected ? Color.white : Color.primary)
                            .frame(maxWidth: .infinity, minHeight: 66)
                            .background(selected ? Color.indigo : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(selected ? Color.indigo : Color.primary.opacity(0.06), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .draggable(weight.id.uuidString)
                    }
                }
            }

            Text("重りを置き場へドラッグするか、重りを選んでから置き場をタップしてください。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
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
        List {
            Section("LEVEL \(level) のヒント") {
                VStack(alignment: .leading, spacing: 12) {
                    Label("ヒントは少しずつ公開されます", systemImage: "lightbulb.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Text(hintText)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(hintStep >= 3 ? "ヒントを最初から見る" : "次のヒントを見る") {
                        hintStep = hintStep >= 3 ? 1 : hintStep + 1
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.vertical, 6)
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
    }

    private var hintText: String {
        switch hintStep {
        case 0:
            return "困ったら「次のヒントを見る」を押してください。答えを一度に見せず、段階的に考え方を確認できます。"
        case 1:
            return "まず左右のモーメントを比べましょう。重りの重さだけでなく、支点からの距離も大切です。"
        case 2:
            return "重い重りほど支点に近く、軽い重りほど遠くに置くと、つり合いを作りやすくなります。"
        default:
            return "左右の差は \(difference) です。重りを1つ置くたびに、重さ × 距離 がどちら側にどれだけ加わるかを計算してみましょう。"
        }
    }
}

private struct ScoreScreen: View {
    let level: Int
    let highestLevel: Int
    let clearedCount: Int

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.orange)
                        .frame(width: 64, height: 64)
                        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("最高到達レベル")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("LEVEL \(highestLevel)")
                            .font(.title.bold().monospacedDigit())
                    }
                }
                .padding(.vertical, 8)
            }

            Section("プレイ記録") {
                LabeledContent("現在のレベル", value: "LEVEL \(level)")
                LabeledContent("クリアした問題", value: "\(clearedCount) 問")
                LabeledContent("次の目標", value: "LEVEL \(level + 1)")
            }

            Section {
                Text("スコアとレベルはこの端末に保存されます。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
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
