import SwiftUI

// MARK: - Game state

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
            ChallengeScreen(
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
                onRemove: removeWeight,
                onReset: resetPuzzle,
                onNewPuzzle: loadNewPuzzle
            )
            .tabItem { Label("チャレンジ", systemImage: "scope") }
            .tag(0)

            HintScreen(
                level: level,
                leftMoment: leftMoment,
                rightMoment: rightMoment,
                remainingCount: remainingWeights.count,
                hintStep: $hintStep
            )
            .tabItem { Label("ヒント", systemImage: "lightbulb") }
            .tag(1)

            RecordScreen(level: level, highestLevel: highestLevel, clearedCount: clearedCount)
                .tabItem { Label("記録", systemImage: "chart.bar") }
                .tag(2)
        }
        .tint(StudioTheme.ink)
        .preferredColorScheme(.light)
        .alert("クリア！", isPresented: $showSuccess) {
            Button("次のステージへ", action: advanceLevel)
            Button("このまま続ける", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。ステージ \(level) をクリアしました！")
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
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    @discardableResult
    private func moveWeight(id: UUID, to side: BeamSide, distance: Int) -> Bool {
        guard let index = placements.firstIndex(where: { $0.weight.id == id }) else { return false }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            let old = placements.remove(at: index)
            placements.append(WeightPlacement(weight: old.weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    private func removeWeight(id: UUID) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            placements.removeAll { $0.weight.id == id }
            selectedWeightID = nil
        }
    }

    private func resetPuzzle() {
        withAnimation(.easeInOut(duration: 0.2)) {
            placements.removeAll()
            selectedWeightID = nil
            hintStep = 0
        }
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

// MARK: - Challenge screen

private struct ChallengeScreen: View {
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
    let onRemove: (UUID) -> Void
    let onReset: () -> Void
    let onNewPuzzle: () -> Void

    private var difference: Int { abs(leftMoment - rightMoment) }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 740
            ScrollView(.vertical) {
                VStack(spacing: compact ? 13 : 18) {
                    ChallengeHeader(level: level)
                    MissionCard(isSolved: isSolved, difference: difference)
                    ScaleIllustration(leftMoment: leftMoment, rightMoment: rightMoment, isSolved: isSolved)
                        .frame(height: compact ? 148 : 174)
                    MomentComparison(leftMoment: leftMoment, rightMoment: rightMoment)
                    PlacementBoard(
                        distances: puzzle.slotDistances,
                        placements: placements,
                        selectedWeightID: selectedWeightID,
                        onPlace: onPlace,
                        onMove: onMove,
                        onRemove: onRemove
                    )
                    WeightShelf(weights: remainingWeights, selectedWeightID: $selectedWeightID)
                    HStack(spacing: 10) {
                        Button(action: onReset) {
                            Label("リセット", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(StudioSecondaryButtonStyle())

                        Button(action: onNewPuzzle) {
                            Label("新しい問題", systemImage: "shuffle")
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(StudioPrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 24)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(StudioTheme.canvas.ignoresSafeArea())
        }
        .background(StudioTheme.canvas.ignoresSafeArea())
    }
}

private struct ChallengeHeader: View {
    let level: Int

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(StudioTheme.ink)
                    .frame(width: 48, height: 48)
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(2.1)
                    .foregroundStyle(StudioTheme.secondaryText)
                Text("バランスを完成させよう")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(StudioTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 4)
            VStack(spacing: 2) {
                Text("STAGE")
                    .font(.system(size: 8, weight: .black, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(StudioTheme.secondaryText)
                Text(String(format: "%02d", level))
                    .font(.system(size: 23, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(StudioTheme.ink)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.white, in: RoundedRectangle(cornerRadius: 13))
        }
        .padding(.vertical, 2)
    }
}

private struct MissionCard: View {
    let isSolved: Bool
    let difference: Int

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isSolved ? StudioTheme.green.opacity(0.15) : StudioTheme.orange.opacity(0.15))
                    .frame(width: 39, height: 39)
                Image(systemName: isSolved ? "checkmark" : "target")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(isSolved ? StudioTheme.green : StudioTheme.orange)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(isSolved ? "ミッション達成" : "今回のミッション")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(StudioTheme.ink)
                Text(isSolved ? "すべての重りを正しく配置しました" : "重さ × 距離 の左右合計を同じにしよう")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(StudioTheme.secondaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 2)
            VStack(alignment: .trailing, spacing: 2) {
                Text("差")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(StudioTheme.secondaryText)
                Text("\(difference)")
                    .font(.system(size: 21, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(isSolved ? StudioTheme.green : StudioTheme.ink)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(StudioTheme.border, lineWidth: 1))
    }
}

private struct ScaleIllustration: View {
    let leftMoment: Int
    let rightMoment: Int
    let isSolved: Bool

    private var tilt: Double {
        let delta = Double(rightMoment - leftMoment)
        return max(-11, min(11, delta * 0.12))
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                Circle()
                    .stroke(StudioTheme.border, lineWidth: 1)
                    .frame(width: 150, height: 150)
                    .overlay(Circle().stroke(StudioTheme.border.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [3, 5])).padding(17))

                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Image(systemName: "scalemass.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(StudioTheme.blue)
                            .frame(width: 38, height: 38)
                            .background(StudioTheme.blue.opacity(0.13), in: Circle())
                        Spacer()
                        Image(systemName: "scalemass.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(StudioTheme.orange)
                            .frame(width: 38, height: 38)
                            .background(StudioTheme.orange.opacity(0.13), in: Circle())
                    }
                    .padding(.horizontal, 2)
                    Capsule()
                        .fill(StudioTheme.ink)
                        .frame(height: 8)
                        .overlay(alignment: .center) {
                            Capsule().fill(StudioTheme.orange).frame(width: 34, height: 5)
                        }
                        .rotationEffect(.degrees(tilt))
                        .animation(.spring(response: 0.48, dampingFraction: 0.72), value: tilt)
                    TriangleStand()
                        .fill(StudioTheme.orange)
                        .frame(width: 34, height: 28)
                        .offset(y: -1)
                }
                .frame(width: min(width * 0.82, 330))
                .offset(y: 3)

                VStack {
                    Spacer()
                    HStack(spacing: 5) {
                        Circle().fill(isSolved ? StudioTheme.green : StudioTheme.orange).frame(width: 6, height: 6)
                        Text(isSolved ? "PERFECT BALANCE" : "BALANCE IN PROGRESS")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(StudioTheme.secondaryText)
                    }
                }
                .padding(.bottom, 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct MomentComparison: View {
    let leftMoment: Int
    let rightMoment: Int

    var body: some View {
        HStack(spacing: 10) {
            MomentTile(title: "LEFT", subtitle: "左側のモーメント", value: leftMoment, color: StudioTheme.blue)
            MomentTile(title: "RIGHT", subtitle: "右側のモーメント", value: rightMoment, color: StudioTheme.orange)
        }
    }
}

private struct MomentTile: View {
    let title: String
    let subtitle: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(title)
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(color)
            }
            Text("\(value)")
                .font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(StudioTheme.ink)
                .contentTransition(.numericText())
            Text(subtitle)
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(StudioTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(.white, in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(StudioTheme.border, lineWidth: 1))
    }
}

private struct PlacementBoard: View {
    let distances: [Int]
    let placements: [WeightPlacement]
    let selectedWeightID: UUID?
    let onPlace: (UUID, BeamSide, Int) -> Bool
    let onMove: (UUID, BeamSide, Int) -> Bool
    let onRemove: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                Text("重りのポジション")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(StudioTheme.ink)
                Spacer()
                Text("タップ / ドラッグで配置")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(StudioTheme.secondaryText)
            }

            HStack(alignment: .top, spacing: 9) {
                SidePositionPanel(
                    side: .left,
                    distances: distances,
                    placements: placements,
                    selectedWeightID: selectedWeightID,
                    onPlace: onPlace,
                    onMove: onMove,
                    onRemove: onRemove
                )
                SidePositionPanel(
                    side: .right,
                    distances: distances,
                    placements: placements,
                    selectedWeightID: selectedWeightID,
                    onPlace: onPlace,
                    onMove: onMove,
                    onRemove: onRemove
                )
            }
        }
    }
}

private struct SidePositionPanel: View {
    let side: BeamSide
    let distances: [Int]
    let placements: [WeightPlacement]
    let selectedWeightID: UUID?
    let onPlace: (UUID, BeamSide, Int) -> Bool
    let onMove: (UUID, BeamSide, Int) -> Bool
    let onRemove: (UUID) -> Void

    private var accent: Color { side == .left ? StudioTheme.blue : StudioTheme.orange }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Circle().fill(accent).frame(width: 7, height: 7)
                Text(side == .left ? "LEFT SIDE" : "RIGHT SIDE")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(accent)
            }

            ForEach(distances.sorted(by: >), id: \.self) { distance in
                positionButton(distance: distance)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(StudioTheme.border, lineWidth: 1))
    }

    private func positionButton(distance: Int) -> some View {
        let placed = placements.filter { $0.side == side && $0.distance == distance }
        return Button {
            if let id = selectedWeightID {
                _ = onPlace(id, side, distance)
            } else if let last = placed.last {
                onRemove(last.weight.id)
            }
        } label: {
            HStack(spacing: 5) {
                Text("×\(distance)")
                    .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(StudioTheme.secondaryText)
                Spacer(minLength: 1)
                if placed.isEmpty {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(selectedWeightID == nil ? StudioTheme.secondaryText : accent)
                } else {
                    Text(placed.map { "\($0.weight.mass)" }.joined(separator: " + "))
                        .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(StudioTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 37)
            .background(placed.isEmpty ? StudioTheme.canvas : accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(placed.isEmpty ? StudioTheme.border : accent.opacity(0.35), lineWidth: 1))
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

private struct WeightShelf: View {
    let weights: [PuzzleWeight]
    @Binding var selectedWeightID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("WEIGHT COLLECTION")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(StudioTheme.secondaryText)
                Spacer()
                Text("\(weights.count) 個のこり")
                    .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(StudioTheme.ink)
            }

            if weights.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(StudioTheme.green)
                    Text("すべて配置しました。左右の数値を確認しよう！")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(StudioTheme.ink)
                }
                .frame(maxWidth: .infinity, minHeight: 53)
                .background(StudioTheme.green.opacity(0.09), in: RoundedRectangle(cornerRadius: 13))
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 9) {
                        ForEach(weights) { weight in
                            let selected = selectedWeightID == weight.id
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                                    selectedWeightID = selected ? nil : weight.id
                                }
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: "scalemass.fill")
                                        .font(.system(size: 17, weight: .semibold))
                                    Text("\(weight.mass) kg")
                                        .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                                }
                                .foregroundStyle(selected ? .white : StudioTheme.ink)
                                .frame(width: 68, height: 63)
                                .background(selected ? StudioTheme.ink : StudioTheme.canvas, in: RoundedRectangle(cornerRadius: 13))
                                .overlay(RoundedRectangle(cornerRadius: 13).stroke(selected ? StudioTheme.ink : StudioTheme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .draggable(weight.id.uuidString)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(13)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(StudioTheme.border, lineWidth: 1))
    }
}

// MARK: - Hint and record screens

private struct HintScreen: View {
    let level: Int
    let leftMoment: Int
    let rightMoment: Int
    let remainingCount: Int
    @Binding var hintStep: Int

    private var difference: Int { abs(leftMoment - rightMoment) }

    private var hint: (String, String, String) {
        switch hintStep {
        case 0:
            return ("まずは式を確認", "モーメントは「重さ × 支点からの距離」で求めます。左右それぞれの合計を同じにするのがゴールです。", "function")
        case 1:
            return ("左右の差を見よう", "画面の差の数字を確認しましょう。重りを置くたびに、どちら側のモーメントがどれだけ増えるかを考えます。", "arrow.left.arrow.right")
        case 2:
            return ("距離を変えてみよう", "同じ重さでも、支点から遠い場所に置くほどモーメントは大きくなります。重さだけでなく距離も調整しましょう。", "ruler")
        default:
            return ("最後のチェック", "現在の左右の差は \(difference) です。残り \(remainingCount) 個の重りを使って、左右を一致させましょう。", "checkmark.circle")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeading(eyebrow: "FIELD NOTES", title: "ヒント", subtitle: "答えにたどり着くための考え方")
                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule()
                            .fill(index <= hintStep ? StudioTheme.orange : StudioTheme.border)
                            .frame(height: 5)
                    }
                }
                VStack(alignment: .leading, spacing: 13) {
                    Image(systemName: hint.2)
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(StudioTheme.orange)
                        .frame(width: 49, height: 49)
                        .background(StudioTheme.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                    Text("STEP 0\(hintStep + 1)")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(StudioTheme.secondaryText)
                    Text(hint.0)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(StudioTheme.ink)
                    Text(hint.1)
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .lineSpacing(5)
                        .foregroundStyle(StudioTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(StudioTheme.border, lineWidth: 1))

                VStack(alignment: .leading, spacing: 12) {
                    Text("NOW")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(StudioTheme.secondaryText)
                    HStack {
                        hintValue("LEFT", value: leftMoment, color: StudioTheme.blue)
                        Spacer()
                        hintValue("RIGHT", value: rightMoment, color: StudioTheme.orange)
                    }
                    Divider().overlay(StudioTheme.border)
                    metricLine("左右の差", value: "\(difference)")
                    metricLine("残りの重り", value: "\(remainingCount) 個")
                    metricLine("ステージ", value: "\(level)")
                }
                .padding(18)
                .background(.white, in: RoundedRectangle(cornerRadius: 19))
                .overlay(RoundedRectangle(cornerRadius: 19).stroke(StudioTheme.border, lineWidth: 1))

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        hintStep = hintStep >= 3 ? 0 : hintStep + 1
                    }
                } label: {
                    HStack {
                        Text(hintStep >= 3 ? "最初から読む" : "次のヒント")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .frame(height: 52)
                }
                .buttonStyle(StudioPrimaryButtonStyle())
            }
            .padding(18)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(StudioTheme.canvas.ignoresSafeArea())
    }

    private func hintValue(_ title: String, value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 9, weight: .black, design: .rounded)).foregroundStyle(color)
            Text("\(value)").font(.system(size: 24, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(StudioTheme.ink)
        }
    }

    private func metricLine(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(StudioTheme.secondaryText)
            Spacer()
            Text(value).fontWeight(.bold).foregroundStyle(StudioTheme.ink)
        }
        .font(.system(size: 12, design: .rounded))
    }
}

private struct RecordScreen: View {
    let level: Int
    let highestLevel: Int
    let clearedCount: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeading(eyebrow: "YOUR JOURNEY", title: "プレイ記録", subtitle: "挑戦の積み重ねをチェック")
                VStack(spacing: 9) {
                    Image(systemName: "rosette")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(StudioTheme.orange)
                        .frame(width: 72, height: 72)
                        .background(StudioTheme.orange.opacity(0.13), in: Circle())
                    Text("BEST STAGE")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(StudioTheme.secondaryText)
                    Text(String(format: "%02d", highestLevel))
                        .font(.system(size: 43, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(StudioTheme.ink)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .background(.white, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(StudioTheme.border, lineWidth: 1))

                HStack(spacing: 10) {
                    recordMetric("CURRENT", value: "\(level)", unit: "STAGE", icon: "scope", color: StudioTheme.blue)
                    recordMetric("CLEARED", value: "\(clearedCount)", unit: "PUZZLES", icon: "checkmark.seal", color: StudioTheme.green)
                }
                HStack(spacing: 9) {
                    Image(systemName: "iphone")
                        .foregroundStyle(StudioTheme.secondaryText)
                    Text("プレイ記録はこの端末に保存されます。")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(StudioTheme.secondaryText)
                }
                .padding(15)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(18)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(StudioTheme.canvas.ignoresSafeArea())
    }

    private func recordMetric(_ title: String, value: String, unit: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(color)
            Text(title).font(.system(size: 9, weight: .black, design: .rounded)).tracking(1).foregroundStyle(StudioTheme.secondaryText)
            Text(value).font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(StudioTheme.ink)
            Text(unit).font(.system(size: 8, weight: .bold, design: .rounded)).foregroundStyle(StudioTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(StudioTheme.border, lineWidth: 1))
    }
}

private struct ScreenHeading: View {
    let eyebrow: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(2)
                .foregroundStyle(StudioTheme.orange)
            Text(title)
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .foregroundStyle(StudioTheme.ink)
            Text(subtitle)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(StudioTheme.secondaryText)
        }
        .padding(.top, 8)
    }
}

// MARK: - Theme and shapes

private enum StudioTheme {
    static let canvas = Color(red: 0.96, green: 0.95, blue: 0.92)
    static let ink = Color(red: 0.12, green: 0.15, blue: 0.19)
    static let secondaryText = Color(red: 0.48, green: 0.51, blue: 0.54)
    static let border = Color(red: 0.88, green: 0.87, blue: 0.83)
    static let orange = Color(red: 0.96, green: 0.36, blue: 0.18)
    static let blue = Color(red: 0.20, green: 0.48, blue: 0.79)
    static let green = Color(red: 0.16, green: 0.58, blue: 0.39)
}

private struct TriangleStand: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

private struct StudioPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 15)
            .background(StudioTheme.ink.opacity(configuration.isPressed ? 0.78 : 1), in: RoundedRectangle(cornerRadius: 14))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

private struct StudioSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(StudioTheme.ink)
            .padding(.horizontal, 15)
            .background(.white.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(StudioTheme.border, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
