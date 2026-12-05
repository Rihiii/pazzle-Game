import SwiftUI

// MARK: - App state and navigation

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
            gameTab
                .tabItem { Label("チャレンジ", systemImage: "scope") }
                .tag(0)

            hintTab
                .tabItem { Label("ヒント", systemImage: "sparkles") }
                .tag(1)

            scoreTab
                .tabItem { Label("記録", systemImage: "chart.bar.fill") }
                .tag(2)
        }
        .tint(Color(red: 0.28, green: 0.82, blue: 0.72))
        .preferredColorScheme(.dark)
        .alert("バランス達成！", isPresented: $showSuccess) {
            Button("次のステージへ", action: advanceLevel)
            Button("続ける", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。ステージ \(level) をクリア！")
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

    private var gameTab: some View {
        ZStack {
            AppPalette.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    gameHeader
                    balanceInstrument
                    sideReadouts
                    placementArea
                    weightDock
                    gameActions
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var hintTab: some View {
        ZStack {
            AppPalette.background.ignoresSafeArea()
            HintPage(
                level: level,
                leftMoment: leftMoment,
                rightMoment: rightMoment,
                remainingCount: remainingWeights.count,
                hintStep: $hintStep
            )
        }
    }

    private var scoreTab: some View {
        ZStack {
            AppPalette.background.ignoresSafeArea()
            ScorePage(level: level, highestLevel: highestLevel, clearedCount: clearedCount)
        }
    }

    // MARK: - New challenge layout

    private var gameHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("PHYSICS LAB")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(2.8)
                    .foregroundStyle(AppPalette.mint)
                Text("バランス・チャレンジ")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("STAGE")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(AppPalette.muted)
                Text(String(format: "%02d", level))
                    .font(.system(size: 29, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
            }
        }
        .padding(.bottom, 2)
    }

    private var balanceInstrument: some View {
        VStack(spacing: 13) {
            HStack {
                Label("LIVE BALANCE", systemImage: "waveform.path")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(AppPalette.muted)
                Spacer()
                Text(isSolved ? "STABLE" : "MEASURING")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(isSolved ? AppPalette.mint : AppPalette.amber)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((isSolved ? AppPalette.mint : AppPalette.amber).opacity(0.12), in: Capsule())
            }

            GeometryReader { proxy in
                let tilt = Double(max(-10, min(10, rightMoment - leftMoment))) * 0.65
                ZStack {
                    Circle()
                        .stroke(AppPalette.line, lineWidth: 1)
                        .frame(width: 154, height: 154)
                    Circle()
                        .stroke(AppPalette.line.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [3, 6]))
                        .frame(width: 118, height: 118)
                    Circle()
                        .fill(AppPalette.panel)
                        .frame(width: 88, height: 88)
                        .overlay {
                            VStack(spacing: 2) {
                                Image(systemName: isSolved ? "checkmark" : "scale.3d")
                                    .font(.system(size: 25, weight: .semibold))
                                    .foregroundStyle(isSolved ? AppPalette.mint : .white)
                                Text(isSolved ? "MATCH" : "LOAD")
                                    .font(.system(size: 8, weight: .black, design: .rounded))
                                    .tracking(1.2)
                                    .foregroundStyle(AppPalette.muted)
                            }
                        }
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [AppPalette.blue, AppPalette.mint, AppPalette.amber],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: min(proxy.size.width * 0.72, 250), height: 7)
                        .overlay {
                            HStack(spacing: 0) {
                                Circle().fill(.white).frame(width: 13, height: 13)
                                Spacer()
                                Circle().fill(.white).frame(width: 13, height: 13)
                            }
                            .padding(.horizontal, 3)
                        }
                        .rotationEffect(.degrees(tilt))
                        .animation(.spring(response: 0.5, dampingFraction: 0.72), value: tilt)
                    VStack {
                        Spacer()
                        TrianglePointer()
                            .fill(AppPalette.mint)
                            .frame(width: 26, height: 19)
                    }
                    .frame(height: 185)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 190)

            HStack(spacing: 6) {
                Circle().fill(AppPalette.mint).frame(width: 6, height: 6)
                Text(isSolved ? "左右がつり合っています" : "左右の重さと距離を調整しよう")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(AppPalette.muted)
            }
        }
        .padding(18)
        .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 25))
        .overlay {
            RoundedRectangle(cornerRadius: 25)
                .stroke(AppPalette.line, lineWidth: 1)
        }
    }

    private var sideReadouts: some View {
        HStack(spacing: 12) {
            MomentReadout(
                title: "LEFT SIDE",
                caption: "左側のモーメント",
                value: leftMoment,
                color: AppPalette.blue
            )
            MomentReadout(
                title: "RIGHT SIDE",
                caption: "右側のモーメント",
                value: rightMoment,
                color: AppPalette.coral
            )
        }
    }

    private var placementArea: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                Text("重りを配置")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text("距離を選択")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(AppPalette.muted)
            }

            HStack(spacing: 10) {
                placementColumn(for: .left, accent: AppPalette.blue)
                placementColumn(for: .right, accent: AppPalette.coral)
            }

            Text("重りを選んでから、左右の距離ボタンをタップ")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(AppPalette.muted)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func placementColumn(for side: BeamSide, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Circle().fill(accent).frame(width: 7, height: 7)
                Text(side == .left ? "LEFT" : "RIGHT")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(accent)
            }

            ForEach(puzzle.slotDistances.sorted(), id: \.self) { distance in
                let items = placements.filter { $0.side == side && $0.distance == distance }
                Button {
                    guard let id = selectedWeightID else { return }
                    _ = placeWeight(id: id, on: side, distance: distance)
                } label: {
                    HStack(spacing: 7) {
                        Text("×\(distance)")
                            .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(AppPalette.muted)
                            .frame(width: 31, alignment: .leading)
                        Spacer(minLength: 2)
                        if items.isEmpty {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(selectedWeightID == nil ? AppPalette.muted : accent)
                        } else {
                            Text(items.map { "\($0.weight.mass)" }.joined(separator: " + "))
                                .font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 39)
                    .background(items.isEmpty ? AppPalette.well : accent.opacity(0.22), in: RoundedRectangle(cornerRadius: 11))
                    .overlay {
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(items.isEmpty ? AppPalette.line : accent.opacity(0.55), lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
                .dropDestination(for: String.self) { values, _ in
                    guard let raw = values.first, let id = UUID(uuidString: raw) else { return false }
                    if placements.contains(where: { $0.weight.id == id }) {
                        return moveWeight(id: id, to: side, distance: distance)
                    }
                    return placeWeight(id: id, on: side, distance: distance)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(AppPalette.line, lineWidth: 1)
        }
    }

    private var weightDock: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("WEIGHT DOCK")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(AppPalette.muted)
                Spacer()
                Text("\(remainingWeights.count) LEFT")
                    .font(.system(size: 10, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(AppPalette.mint)
            }

            if remainingWeights.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(AppPalette.mint)
                    Text("すべての重りを配置しました")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, minHeight: 55)
                .background(AppPalette.well, in: RoundedRectangle(cornerRadius: 14))
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 9) {
                        ForEach(remainingWeights) { weight in
                            let selected = selectedWeightID == weight.id
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                    selectedWeightID = selected ? nil : weight.id
                                }
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: "scalemass.fill")
                                        .font(.system(size: 18, weight: .semibold))
                                    Text("\(weight.mass) kg")
                                        .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                                }
                                .foregroundStyle(selected ? AppPalette.background : .white)
                                .frame(width: 76, height: 67)
                                .background(selected ? AppPalette.mint : AppPalette.well, in: RoundedRectangle(cornerRadius: 15))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(selected ? AppPalette.mint : AppPalette.line, lineWidth: 1)
                                }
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
        .padding(15)
        .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppPalette.line, lineWidth: 1)
        }
    }

    private var gameActions: some View {
        HStack(spacing: 10) {
            Button(action: resetPuzzle) {
                Label("リセット", systemImage: "arrow.counterclockwise")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppPalette.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)

            Button(action: loadNewPuzzle) {
                Label("別の問題", systemImage: "shuffle")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(AppPalette.mint, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppPalette.background)
        }
    }

    // MARK: - Game actions

    @discardableResult
    private func placeWeight(id: UUID, on side: BeamSide, distance: Int) -> Bool {
        guard let weight = remainingWeights.first(where: { $0.id == id }) else { return false }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.76)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
        return true
    }

    @discardableResult
    private func moveWeight(id: UUID, to side: BeamSide, distance: Int) -> Bool {
        guard let index = placements.firstIndex(where: { $0.weight.id == id }) else { return false }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.76)) {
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

// MARK: - Reusable visual components

private enum AppPalette {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let panel = Color(red: 0.075, green: 0.105, blue: 0.145)
    static let well = Color(red: 0.105, green: 0.14, blue: 0.185)
    static let line = Color.white.opacity(0.085)
    static let muted = Color(red: 0.57, green: 0.64, blue: 0.70)
    static let mint = Color(red: 0.30, green: 0.88, blue: 0.73)
    static let blue = Color(red: 0.34, green: 0.66, blue: 1.0)
    static let coral = Color(red: 1.0, green: 0.47, blue: 0.43)
    static let amber = Color(red: 1.0, green: 0.73, blue: 0.34)
}

private struct MomentReadout: View {
    let title: String
    let caption: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(caption)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(AppPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 17))
        .overlay {
            RoundedRectangle(cornerRadius: 17)
                .stroke(color.opacity(0.22), lineWidth: 1)
        }
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

// MARK: - Hint page

private struct HintPage: View {
    let level: Int
    let leftMoment: Int
    let rightMoment: Int
    let remainingCount: Int
    @Binding var hintStep: Int

    private var difference: Int { abs(leftMoment - rightMoment) }

    private var hint: (String, String, String) {
        switch hintStep {
        case 0:
            return ("まずはルールを確認", "モーメントは「重さ × 支点からの距離」で求めます。左右の合計を同じにすることが目標です。", "arrow.right")
        case 1:
            return ("数字を比べよう", "左右の数値の差を確認します。重りを置くたびに、どちら側の数値がどれだけ増えるか考えてみましょう。", "equal")
        case 2:
            return ("距離にも注目", "同じ重さでも、支点から遠いほどモーメントは大きくなります。重さと距離の組み合わせを工夫しましょう。", "ruler")
        default:
            return ("最後のチェック", "現在の左右の差は \(difference) です。残り \(remainingCount) 個の重りを使い、左右の合計を一致させましょう。", "checkmark")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("FIELD GUIDE")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(2.5)
                        .foregroundStyle(AppPalette.mint)
                    Text("考え方のヒント")
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("答えを急がず、順番に考えてみよう。")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(AppPalette.muted)
                }

                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule()
                            .fill(index <= hintStep ? AppPalette.mint : AppPalette.line)
                            .frame(height: 5)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: hint.2)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(AppPalette.mint)
                        .frame(width: 52, height: 52)
                        .background(AppPalette.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                    Text("STEP 0\(hintStep + 1)")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(AppPalette.muted)
                    Text(hint.0)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(hint.1)
                        .font(.system(size: 15, weight: .regular, design: .rounded))
                        .lineSpacing(6)
                        .foregroundStyle(AppPalette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 23))
                .overlay(RoundedRectangle(cornerRadius: 23).stroke(AppPalette.line, lineWidth: 1))

                VStack(alignment: .leading, spacing: 12) {
                    Text("CURRENT READINGS")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.8)
                        .foregroundStyle(AppPalette.muted)
                    HStack {
                        reading("LEFT", value: leftMoment, color: AppPalette.blue)
                        Spacer()
                        reading("RIGHT", value: rightMoment, color: AppPalette.coral)
                    }
                    Divider().overlay(AppPalette.line)
                    HStack {
                        Text("左右の差")
                        Spacer()
                        Text("\(difference)")
                            .fontWeight(.bold)
                            .monospacedDigit()
                    }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white)
                    HStack {
                        Text("残りの重り")
                        Spacer()
                        Text("\(remainingCount) 個")
                            .fontWeight(.bold)
                    }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.white)
                }
                .padding(18)
                .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 20))

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        hintStep = hintStep >= 3 ? 0 : hintStep + 1
                    }
                } label: {
                    HStack {
                        Text(hintStep >= 3 ? "最初から確認する" : "次のヒントへ")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(AppPalette.background)
                    .padding(.horizontal, 18)
                    .frame(height: 54)
                    .background(AppPalette.mint, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
            .padding(22)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
    }

    private func reading(_ title: String, value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 9, weight: .black, design: .rounded)).foregroundStyle(color)
            Text("\(value)").font(.system(size: 23, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(.white)
        }
    }
}

// MARK: - Score page

private struct ScorePage: View {
    let level: Int
    let highestLevel: Int
    let clearedCount: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("YOUR PROGRESS")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(2.5)
                        .foregroundStyle(AppPalette.mint)
                    Text("プレイ記録")
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("積み重ねたチャレンジを確認しよう。")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(AppPalette.muted)
                }

                VStack(spacing: 8) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(AppPalette.amber)
                        .frame(width: 76, height: 76)
                        .background(AppPalette.amber.opacity(0.12), in: Circle())
                    Text("PERSONAL BEST")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(AppPalette.muted)
                    Text("STAGE \(String(format: "%02d", highestLevel))")
                        .font(.system(size: 30, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)
                .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(AppPalette.line, lineWidth: 1))

                HStack(spacing: 12) {
                    scoreMetric(title: "CURRENT", value: "\(level)", unit: "STAGE", icon: "scope", color: AppPalette.blue)
                    scoreMetric(title: "CLEARED", value: "\(clearedCount)", unit: "PUZZLES", icon: "checkmark.seal", color: AppPalette.mint)
                }

                HStack(spacing: 10) {
                    Image(systemName: "icloud.and.arrow.up")
                        .foregroundStyle(AppPalette.mint)
                    Text("プレイ記録はこの端末に保存されます。")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(AppPalette.muted)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(22)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
    }

    private func scoreMetric(title: String, value: String, unit: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)
            Text(title)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(AppPalette.muted)
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
            Text(unit)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(AppPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppPalette.panel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(color.opacity(0.2), lineWidth: 1))
    }
}
