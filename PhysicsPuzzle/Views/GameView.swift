import SwiftUI

// MARK: - App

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
            challengeTab
                .tabItem { Label("チャレンジ", systemImage: "scope") }
                .tag(0)

            HintTab(level: level, leftMoment: leftMoment, rightMoment: rightMoment,
                    remainingCount: remainingWeights.count, hintStep: $hintStep)
                .tabItem { Label("ヒント", systemImage: "lightbulb") }
                .tag(1)

            RecordTab(level: level, highestLevel: highestLevel, clearedCount: clearedCount)
                .tabItem { Label("記録", systemImage: "chart.bar.fill") }
                .tag(2)
        }
        .tint(PuzzleStyle.accent)
        .toolbarBackground(PuzzleStyle.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .preferredColorScheme(.dark)
        .alert("ステージクリア！", isPresented: $showSuccess) {
            Button("次のステージへ", action: advanceLevel)
            Button("続ける", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。")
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

    private var challengeTab: some View {
        ChallengeTab(
            level: level,
            puzzle: puzzle,
            placements: placements,
            remainingWeights: remainingWeights,
            selectedWeightID: $selectedWeightID,
            leftMoment: leftMoment,
            rightMoment: rightMoment,
            isSolved: isSolved,
            onPlace: placeWeight,
            onReset: resetPuzzle,
            onNewPuzzle: loadNewPuzzle
        )
    }

    private func placeWeight(id: UUID, side: BeamSide, distance: Int) {
        guard let weight = remainingWeights.first(where: { $0.id == id }) else { return }
        withAnimation(.snappy(duration: 0.22)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
    }

    private func removeWeight(id: UUID) {
        withAnimation(.snappy(duration: 0.22)) {
            placements.removeAll { $0.weight.id == id }
            selectedWeightID = nil
        }
    }

    private func resetPuzzle() {
        withAnimation(.easeInOut(duration: 0.18)) {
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

// MARK: - Challenge

private struct ChallengeTab: View {
    let level: Int
    let puzzle: BalancePuzzle
    let placements: [WeightPlacement]
    let remainingWeights: [PuzzleWeight]
    @Binding var selectedWeightID: UUID?
    let leftMoment: Int
    let rightMoment: Int
    let isSolved: Bool
    let onPlace: (UUID, BeamSide, Int) -> Void
    let onReset: () -> Void
    let onNewPuzzle: () -> Void

    private var difference: Int { abs(leftMoment - rightMoment) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                missionCard
                BalanceBeam(leftMoment: leftMoment, rightMoment: rightMoment, isSolved: isSolved)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                momentSummary
                placementSection
                weightSection
                actionButtons
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(PuzzleStyle.background.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(PuzzleStyle.accent)
                .frame(width: 48, height: 48)
                .background(PuzzleStyle.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(PuzzleStyle.muted)
                Text("バランスを完成させよう")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzleStyle.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 4)
            VStack(spacing: 2) {
                Text("STAGE")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(PuzzleStyle.muted)
                Text(String(format: "%02d", level))
                    .font(.system(size: 23, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(PuzzleStyle.accent)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 13))
        }
    }

    private var missionCard: some View {
        HStack(spacing: 12) {
            Image(systemName: isSolved ? "checkmark.seal.fill" : "scope")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(isSolved ? PuzzleStyle.success : PuzzleStyle.accent)
                .frame(width: 42, height: 42)
                .background((isSolved ? PuzzleStyle.success : PuzzleStyle.accent).opacity(0.13),
                            in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text(isSolved ? "ミッション達成" : "今回のミッション")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(PuzzleStyle.text)
                Text(isSolved ? "すべての重りを配置しました" : "重さ × 距離 の左右合計を同じにしよう")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PuzzleStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text("差")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(PuzzleStyle.muted)
                Text("\(difference)")
                    .font(.system(size: 22, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(isSolved ? PuzzleStyle.success : PuzzleStyle.text)
            }
        }
        .padding(14)
        .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(PuzzleStyle.outline, lineWidth: 1))
    }

    private var momentSummary: some View {
        HStack(spacing: 10) {
            MomentCard(title: "LEFT", subtitle: "左側", value: leftMoment, color: PuzzleStyle.blue)
            MomentCard(title: "RIGHT", subtitle: "右側", value: rightMoment, color: PuzzleStyle.accent)
        }
    }

    private var placementSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("重りを配置")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzleStyle.text)
                Spacer()
                Text("場所をタップ")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(PuzzleStyle.muted)
            }
            HStack(alignment: .top, spacing: 10) {
                SidePanel(side: .left, distances: puzzle.slotDistances,
                          placements: placements, selectedWeightID: selectedWeightID,
                          onPlace: onPlace, onRemove: removePlacement)
                SidePanel(side: .right, distances: puzzle.slotDistances,
                          placements: placements, selectedWeightID: selectedWeightID,
                          onPlace: onPlace, onRemove: removePlacement)
            }
        }
    }

    private var weightSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzleStyle.text)
                Spacer()
                Text("残り \(remainingWeights.count) 個")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(PuzzleStyle.muted)
            }
            if remainingWeights.isEmpty {
                Text("すべての重りを配置しました")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(PuzzleStyle.success)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 15)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                    ForEach(remainingWeights) { weight in
                        Button {
                            withAnimation(.snappy(duration: 0.18)) {
                                selectedWeightID = selectedWeightID == weight.id ? nil : weight.id
                            }
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: "scalemass.fill")
                                    .font(.system(size: 17, weight: .semibold))
                                Text("\(weight.mass) kg")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(selectedWeightID == weight.id ? PuzzleStyle.background : PuzzleStyle.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedWeightID == weight.id ? PuzzleStyle.accent : PuzzleStyle.panel,
                                        in: RoundedRectangle(cornerRadius: 13))
                            .overlay(RoundedRectangle(cornerRadius: 13)
                                .stroke(selectedWeightID == weight.id ? PuzzleStyle.accent : PuzzleStyle.outline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if selectedWeightID != nil {
                Text("配置したい側の距離ボタンをタップしてください")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PuzzleStyle.accent)
            }
        }
        .padding(14)
        .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(PuzzleStyle.outline, lineWidth: 1))
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button(action: onReset) {
                Label("リセット", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SecondaryPuzzleButton())
            Button(action: onNewPuzzle) {
                Label("新しい問題", systemImage: "shuffle")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(PrimaryPuzzleButton())
        }
    }

    private func removePlacement(_ id: UUID) {
        // Removing a placed weight returns it to the tray.
        NotificationCenter.default.post(name: .removePuzzleWeight, object: id)
    }
}

private extension Notification.Name {
    static let removePuzzleWeight = Notification.Name("removePuzzleWeight")
}

private struct SidePanel: View {
    let side: BeamSide
    let distances: [Int]
    let placements: [WeightPlacement]
    let selectedWeightID: UUID?
    let onPlace: (UUID, BeamSide, Int) -> Void
    let onRemove: (UUID) -> Void

    private var color: Color { side == .left ? PuzzleStyle.blue : PuzzleStyle.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(side == .left ? "LEFT" : "RIGHT")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(color)
            }
            ForEach(distances.sorted(by: >), id: \.self) { distance in
                slotButton(distance: distance)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(PuzzleStyle.outline, lineWidth: 1))
    }

    private func slotButton(distance: Int) -> some View {
        let items = placements.filter { $0.side == side && $0.distance == distance }
        return Button {
            if let selectedWeightID {
                onPlace(selectedWeightID, side, distance)
            } else if let last = items.last {
                onRemove(last.weight.id)
            }
        } label: {
            HStack(spacing: 5) {
                Text("×\(distance)")
                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(PuzzleStyle.muted)
                Spacer(minLength: 2)
                if items.isEmpty {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(selectedWeightID == nil ? PuzzleStyle.muted : color)
                } else {
                    Text(items.map { "\($0.weight.mass)" }.joined(separator: " + "))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(PuzzleStyle.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .padding(.horizontal, 9)
            .frame(minHeight: 37)
            .background(PuzzleStyle.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(selectedWeightID == nil ? PuzzleStyle.outline : color.opacity(0.7), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct BalanceBeam: View {
    let leftMoment: Int
    let rightMoment: Int
    let isSolved: Bool

    private var angle: Double {
        let difference = Double(rightMoment - leftMoment)
        return max(-10, min(10, difference * 0.08))
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                beamWeight(color: PuzzleStyle.blue, symbol: "L")
                Spacer()
                beamWeight(color: PuzzleStyle.accent, symbol: "R")
            }
            .padding(.horizontal, 24)
            ZStack {
                Capsule()
                    .fill(LinearGradient(colors: [PuzzleStyle.muted, PuzzleStyle.text], startPoint: .top, endPoint: .bottom))
                    .frame(height: 9)
                    .overlay(Circle().fill(PuzzleStyle.accent).frame(width: 17, height: 17))
                    .rotationEffect(.degrees(angle))
                    .animation(.spring(response: 0.4, dampingFraction: 0.75), value: angle)
                TriangleShape()
                    .fill(PuzzleStyle.accent)
                    .frame(width: 34, height: 30)
                    .offset(y: 18)
            }
            .padding(.horizontal, 12)
            Text(isSolved ? "PERFECT BALANCE" : "BALANCE IN PROGRESS")
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1.8)
                .foregroundStyle(isSolved ? PuzzleStyle.success : PuzzleStyle.muted)
                .padding(.top, 14)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 20)
        .background(PuzzleStyle.panel, in: RoundedRectangle(cornerRadius: 20))
    }

    private func beamWeight(color: Color, symbol: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 23, weight: .semibold))
            Text(symbol)
                .font(.system(size: 9, weight: .black, design: .rounded))
        }
        .foregroundStyle(color)
        .frame(width: 48, height: 48)
        .background(color.opacity(0.13), in: Circle())
    }
}

private struct MomentCard: View {
    let title: String
    let subtitle: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(title)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(color)
            }
            Text("\(value)")
                .font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(PuzzleStyle.text)
                .contentTransition(.numericText())
            Text(subtitle)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(PuzzleStyle.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(PuzzleStyle.outline, lineWidth: 1))
    }
}

// MARK: - Hints and records

private struct HintTab: View {
    let level: Int
    let leftMoment: Int
    let rightMoment: Int
    let remainingCount: Int
    @Binding var hintStep: Int

    private let hints: [(String, String, String)] = [
        ("式を確認しよう", "モーメントは「重さ × 支点からの距離」で求めます。左右それぞれの合計を同じにします。", "function"),
        ("左右の差を見よう", "差の数字を確認しましょう。重りを置くたびに、左右の合計がどう変化するかを考えます。", "arrow.left.arrow.right"),
        ("距離を変えてみよう", "同じ重さでも、支点から遠いほどモーメントは大きくなります。", "ruler"),
        ("最後のチェック", "すべての重りを配置し、左右のモーメントが一致しているか確認しましょう。", "checkmark.circle")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitle(eyebrow: "FIELD NOTES", title: "ヒント", subtitle: "答えにたどり着くための考え方")
                HStack(spacing: 6) {
                    ForEach(0..<hints.count, id: \.self) { index in
                        Capsule().fill(index <= hintStep ? PuzzleStyle.accent : PuzzleStyle.outline).frame(height: 5)
                    }
                }
                VStack(alignment: .leading, spacing: 13) {
                    Image(systemName: hints[hintStep].2)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(PuzzleStyle.accent)
                    Text("STEP 0\(hintStep + 1)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(PuzzleStyle.muted)
                    Text(hints[hintStep].0)
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                        .foregroundStyle(PuzzleStyle.text)
                    Text(hints[hintStep].1)
                        .font(.system(size: 14))
                        .lineSpacing(5)
                        .foregroundStyle(PuzzleStyle.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 20))
                VStack(spacing: 12) {
                    metricRow("左側", value: "\(leftMoment)")
                    metricRow("右側", value: "\(rightMoment)")
                    metricRow("左右の差", value: "\(abs(leftMoment - rightMoment))")
                    metricRow("残りの重り", value: "\(remainingCount) 個")
                    metricRow("ステージ", value: "\(level)")
                }
                .padding(16)
                .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 18))
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        hintStep = hintStep == hints.count - 1 ? 0 : hintStep + 1
                    }
                } label: {
                    Label(hintStep == hints.count - 1 ? "最初から読む" : "次のヒント",
                          systemImage: "arrow.right")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                }
                .buttonStyle(PrimaryPuzzleButton())
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(PuzzleStyle.background.ignoresSafeArea())
    }

    private func metricRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(PuzzleStyle.muted)
            Spacer()
            Text(value).fontWeight(.bold).foregroundStyle(PuzzleStyle.text)
        }
        .font(.system(size: 13))
    }
}

private struct RecordTab: View {
    let level: Int
    let highestLevel: Int
    let clearedCount: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitle(eyebrow: "YOUR JOURNEY", title: "プレイ記録", subtitle: "挑戦の積み重ねをチェック")
                VStack(spacing: 9) {
                    Image(systemName: "rosette")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(PuzzleStyle.accent)
                    Text("BEST STAGE")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(PuzzleStyle.muted)
                    Text(String(format: "%02d", highestLevel))
                        .font(.system(size: 44, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(PuzzleStyle.text)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 20))
                HStack(spacing: 10) {
                    recordMetric("CURRENT", value: "\(level)", unit: "STAGE", symbol: "scope", color: PuzzleStyle.blue)
                    recordMetric("CLEARED", value: "\(clearedCount)", unit: "PUZZLES", symbol: "checkmark.seal", color: PuzzleStyle.success)
                }
                Text("プレイ記録はこの端末に保存されます。")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PuzzleStyle.muted)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 15))
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(PuzzleStyle.background.ignoresSafeArea())
    }

    private func recordMetric(_ title: String, value: String, unit: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold)).foregroundStyle(color)
            Text(title).font(.system(size: 10, weight: .heavy, design: .rounded)).foregroundStyle(PuzzleStyle.muted)
            Text(value).font(.system(size: 28, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(PuzzleStyle.text)
            Text(unit).font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(PuzzleStyle.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(PuzzleStyle.surface, in: RoundedRectangle(cornerRadius: 17))
    }
}

private struct ScreenTitle: View {
    let eyebrow: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(2)
                .foregroundStyle(PuzzleStyle.accent)
            Text(title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(PuzzleStyle.text)
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(PuzzleStyle.muted)
        }
        .padding(.top, 8)
    }
}

// MARK: - Shared styles

private enum PuzzleStyle {
    static let background = Color(red: 0.055, green: 0.075, blue: 0.105)
    static let surface = Color(red: 0.095, green: 0.125, blue: 0.165)
    static let panel = Color(red: 0.125, green: 0.16, blue: 0.205)
    static let outline = Color(red: 0.21, green: 0.255, blue: 0.30)
    static let text = Color(red: 0.94, green: 0.96, blue: 0.98)
    static let muted = Color(red: 0.60, green: 0.66, blue: 0.72)
    static let accent = Color(red: 1.0, green: 0.48, blue: 0.25)
    static let blue = Color(red: 0.30, green: 0.65, blue: 0.95)
    static let success = Color(red: 0.30, green: 0.78, blue: 0.55)
}

private struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

private struct PrimaryPuzzleButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(PuzzleStyle.background)
            .padding(.horizontal, 14)
            .background(PuzzleStyle.accent.opacity(configuration.isPressed ? 0.78 : 1),
                        in: RoundedRectangle(cornerRadius: 13))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct SecondaryPuzzleButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(PuzzleStyle.text)
            .padding(.horizontal, 14)
            .background(PuzzleStyle.surface.opacity(configuration.isPressed ? 0.7 : 1),
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(PuzzleStyle.outline, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
