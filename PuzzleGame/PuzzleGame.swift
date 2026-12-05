import SwiftUI

@main
struct PhysicsPuzzleApp: App {
    var body: some Scene {
        WindowGroup {
            PuzzleRootView()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Domain

private enum PuzzleSide: String, CaseIterable, Identifiable {
    case left
    case right

    var id: String { rawValue }
    var label: String { self == .left ? "左側" : "右側" }
}

private struct PuzzleWeight: Identifiable, Hashable {
    let id = UUID()
    let mass: Int
}

private struct WeightPosition: Identifiable, Hashable {
    let id = UUID()
    let weight: PuzzleWeight
    let side: PuzzleSide
    let distance: Int

    var moment: Int { weight.mass * distance }
}

private struct PuzzleRound {
    let level: Int
    let weights: [PuzzleWeight]
    let distances: [Int]

    static func create(level: Int) -> PuzzleRound {
        let safeLevel = max(1, level)
        let pairs = min(2 + (safeLevel - 1) / 3, 4)
        let maxMass = min(4 + safeLevel, 12)
        let maxDistance = min(2 + safeLevel / 2, 5)
        var generated: [PuzzleWeight] = []

        for _ in 0..<pairs {
            let mass = Int.random(in: 1...maxMass)
            generated.append(PuzzleWeight(mass: mass))
            generated.append(PuzzleWeight(mass: mass))
        }

        return PuzzleRound(
            level: safeLevel,
            weights: generated.shuffled(),
            distances: Array(1...maxDistance)
        )
    }
}

private enum PuzzlePalette {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let surface = Color(red: 0.075, green: 0.105, blue: 0.145)
    static let raised = Color(red: 0.11, green: 0.15, blue: 0.20)
    static let line = Color.white.opacity(0.09)
    static let primary = Color(red: 1.0, green: 0.49, blue: 0.24)
    static let cyan = Color(red: 0.27, green: 0.72, blue: 0.95)
    static let green = Color(red: 0.30, green: 0.82, blue: 0.58)
    static let text = Color.white
    static let secondary = Color(red: 0.62, green: 0.69, blue: 0.77)
}

// MARK: - Root

private struct PuzzleRootView: View {
    @AppStorage("freshPuzzle.level") private var savedLevel = 1
    @AppStorage("freshPuzzle.clears") private var clearCount = 0
    @AppStorage("freshPuzzle.best") private var bestLevel = 1

    @State private var round = PuzzleRound.create(level: 1)
    @State private var positions: [WeightPosition] = []
    @State private var selectedWeight: UUID?
    @State private var selectedTab = 0
    @State private var hintIndex = 0
    @State private var showingClear = false

    private var leftTotal: Int {
        positions.filter { $0.side == .left }.reduce(0) { $0 + $1.moment }
    }

    private var rightTotal: Int {
        positions.filter { $0.side == .right }.reduce(0) { $0 + $1.moment }
    }

    private var unusedWeights: [PuzzleWeight] {
        round.weights.filter { weight in
            !positions.contains { $0.weight.id == weight.id }
        }
    }

    private var cleared: Bool {
        unusedWeights.isEmpty && !positions.isEmpty && leftTotal == rightTotal
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            gameScreen
                .tabItem { Label("ゲーム", systemImage: "gamecontroller.fill") }
                .tag(0)

            hintScreen
                .tabItem { Label("ヒント", systemImage: "lightbulb.fill") }
                .tag(1)

            recordScreen
                .tabItem { Label("記録", systemImage: "trophy.fill") }
                .tag(2)
        }
        .tint(PuzzlePalette.primary)
        .toolbarBackground(PuzzlePalette.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .background(PuzzlePalette.background)
        .alert("ステージクリア！", isPresented: $showingClear) {
            Button("次のステージへ") { nextRound() }
            Button("閉じる", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。")
        }
        .onChange(of: cleared) { _, value in
            if value && !showingClear {
                clearCount += 1
                bestLevel = max(bestLevel, round.level)
                showingClear = true
            }
        }
        .onAppear {
            if round.level != savedLevel {
                round = PuzzleRound.create(level: savedLevel)
            }
        }
    }

    private var gameScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                topHeading
                missionPanel
                BeamIllustration(left: leftTotal, right: rightTotal)
                    .padding(.vertical, 4)
                totalsPanel
                placementPanel
                weightTray
                resetButton
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .background(PuzzlePalette.background.ignoresSafeArea())
    }

    private var topHeading: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "scale.3d")
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(PuzzlePalette.primary)
                .frame(width: 50, height: 50)
                .background(PuzzlePalette.primary.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(PuzzlePalette.secondary)
                Text("天秤のバランス")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzlePalette.text)
            }
            Spacer(minLength: 4)
            VStack(spacing: 2) {
                Text("STAGE")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzlePalette.secondary)
                Text(String(format: "%02d", round.level))
                    .font(.system(size: 24, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(PuzzlePalette.primary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 13))
        }
    }

    private var missionPanel: some View {
        HStack(spacing: 12) {
            Image(systemName: cleared ? "checkmark.seal.fill" : "scope")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(cleared ? PuzzlePalette.green : PuzzlePalette.primary)
            VStack(alignment: .leading, spacing: 4) {
                Text(cleared ? "バランス達成！" : "左右のモーメントをそろえよう")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(PuzzlePalette.text)
                Text("重さ × 支点からの距離 ＝ モーメント")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PuzzlePalette.secondary)
            }
            Spacer(minLength: 2)
            VStack(alignment: .trailing, spacing: 2) {
                Text("差")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(PuzzlePalette.secondary)
                Text("\(abs(leftTotal - rightTotal))")
                    .font(.system(size: 23, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(cleared ? PuzzlePalette.green : PuzzlePalette.text)
            }
        }
        .padding(15)
        .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(PuzzlePalette.line, lineWidth: 1))
    }

    private var totalsPanel: some View {
        HStack(spacing: 10) {
            MomentTile(title: "LEFT", subtitle: "左側の合計", value: leftTotal, color: PuzzlePalette.cyan)
            MomentTile(title: "RIGHT", subtitle: "右側の合計", value: rightTotal, color: PuzzlePalette.primary)
        }
    }

    private var placementPanel: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("重りを置く")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzlePalette.text)
                Spacer()
                Text(selectedWeight == nil ? "先に重りを選択" : "距離を選択")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(PuzzlePalette.secondary)
            }
            HStack(alignment: .top, spacing: 10) {
                sideColumn(.left)
                sideColumn(.right)
            }
        }
    }

    private func sideColumn(_ side: PuzzleSide) -> some View {
        let color = side == .left ? PuzzlePalette.cyan : PuzzlePalette.primary
        return VStack(alignment: .leading, spacing: 8) {
            Text(side.label)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(color)
            ForEach(round.distances.reversed(), id: \.self) { distance in
                let placed = positions.filter { $0.side == side && $0.distance == distance }
                Button {
                    if let id = selectedWeight,
                       let weight = unusedWeights.first(where: { $0.id == id }) {
                        withAnimation(.snappy(duration: 0.2)) {
                            positions.append(WeightPosition(weight: weight, side: side, distance: distance))
                            selectedWeight = nil
                        }
                    } else if let last = placed.last {
                        withAnimation(.snappy(duration: 0.2)) {
                            positions.removeAll { $0.id == last.id }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("距離 \(distance)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(PuzzlePalette.secondary)
                        Spacer(minLength: 2)
                        Text(placed.isEmpty ? (selectedWeight == nil ? "空き" : "＋") :
                                placed.map { "\($0.weight.mass)" }.joined(separator: " + "))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(PuzzlePalette.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 9)
                    .frame(minHeight: 40)
                    .background(PuzzlePalette.raised, in: RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(selectedWeight == nil ? PuzzlePalette.line : color.opacity(0.7), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(PuzzlePalette.line, lineWidth: 1))
    }

    private var weightTray: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(PuzzlePalette.text)
                Spacer()
                Text("残り \(unusedWeights.count) 個")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(PuzzlePalette.secondary)
            }
            if unusedWeights.isEmpty {
                Text("すべて配置しました")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PuzzlePalette.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], spacing: 8) {
                    ForEach(unusedWeights) { weight in
                        Button {
                            withAnimation(.snappy(duration: 0.18)) {
                                selectedWeight = selectedWeight == weight.id ? nil : weight.id
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "scalemass.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                Text("\(weight.mass) kg")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(selectedWeight == weight.id ? PuzzlePalette.background : PuzzlePalette.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedWeight == weight.id ? PuzzlePalette.primary : PuzzlePalette.raised,
                                        in: RoundedRectangle(cornerRadius: 13))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(PuzzlePalette.line, lineWidth: 1))
    }

    private var resetButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                positions.removeAll()
                selectedWeight = nil
            }
        } label: {
            Label("配置をリセット", systemImage: "arrow.counterclockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(PuzzlePalette.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(PuzzlePalette.raised, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var hintScreen: some View {
        let hints = [
            "モーメントは「重さ × 支点からの距離」で求めます。",
            "同じ重さでも、支点から遠い位置に置くほどモーメントは大きくなります。",
            "左右の合計値を見比べて、差が小さくなる置き方を探しましょう。",
            "すべての重りを配置して、左右の合計が一致すればクリアです。"
        ]
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeading(kicker: "HOW TO SOLVE", title: "ヒント", detail: "考え方を順番に確認しよう")
                VStack(alignment: .leading, spacing: 15) {
                    Text("STEP 0\(hintIndex + 1)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(PuzzlePalette.primary)
                    Text(hints[hintIndex])
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(PuzzlePalette.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(5)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 20))
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        hintIndex = (hintIndex + 1) % hints.count
                    }
                } label: {
                    Label("次のヒント", systemImage: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(PuzzlePalette.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(PuzzlePalette.primary, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                Spacer(minLength: 10)
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(18)
            .padding(.top, 12)
        }
        .scrollIndicators(.hidden)
        .background(PuzzlePalette.background.ignoresSafeArea())
    }

    private var recordScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageHeading(kicker: "YOUR PROGRESS", title: "プレイ記録", detail: "これまでの挑戦")
                VStack(spacing: 8) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(PuzzlePalette.primary)
                    Text("BEST STAGE")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(PuzzlePalette.secondary)
                    Text(String(format: "%02d", bestLevel))
                        .font(.system(size: 46, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(PuzzlePalette.text)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 20))
                HStack(spacing: 10) {
                    RecordTile(title: "CURRENT", value: "\(savedLevel)", unit: "STAGE")
                    RecordTile(title: "CLEARED", value: "\(clearCount)", unit: "PUZZLES")
                }
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(18)
            .padding(.top, 12)
        }
        .scrollIndicators(.hidden)
        .background(PuzzlePalette.background.ignoresSafeArea())
    }

    private func nextRound() {
        savedLevel = round.level + 1
        round = PuzzleRound.create(level: savedLevel)
        positions.removeAll()
        selectedWeight = nil
        selectedTab = 0
    }
}

// MARK: - Reusable presentation

private struct BeamIllustration: View {
    let left: Int
    let right: Int

    private var tilt: Double {
        let difference = Double(right - left)
        return max(-9, min(9, difference * 0.12))
    }

    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Image(systemName: "scalemass.fill")
                    .foregroundStyle(PuzzlePalette.cyan)
                Spacer()
                Image(systemName: "scalemass.fill")
                    .foregroundStyle(PuzzlePalette.primary)
            }
            .font(.system(size: 22, weight: .semibold))
            .padding(.horizontal, 25)
            ZStack {
                Capsule()
                    .fill(LinearGradient(colors: [PuzzlePalette.secondary, .white], startPoint: .top, endPoint: .bottom))
                    .frame(height: 9)
                    .rotationEffect(.degrees(tilt))
                    .animation(.spring(response: 0.4, dampingFraction: 0.75), value: tilt)
                TrianglePointer()
                    .fill(PuzzlePalette.primary)
                    .frame(width: 34, height: 30)
                    .offset(y: 18)
            }
            .padding(.horizontal, 10)
            Text("BALANCE")
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(2)
                .foregroundStyle(PuzzlePalette.secondary)
                .padding(.top, 15)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 17)
        .background(PuzzlePalette.raised, in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct MomentTile: View {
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
                .foregroundStyle(PuzzlePalette.text)
                .contentTransition(.numericText())
            Text(subtitle)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(PuzzlePalette.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct PageHeading: View {
    let kicker: String
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(kicker)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(2)
                .foregroundStyle(PuzzlePalette.primary)
            Text(title)
                .font(.system(size: 29, weight: .bold, design: .rounded))
                .foregroundStyle(PuzzlePalette.text)
            Text(detail)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(PuzzlePalette.secondary)
        }
    }
}

private struct RecordTile: View {
    let title: String
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(PuzzlePalette.secondary)
            Text(value)
                .font(.system(size: 28, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(PuzzlePalette.text)
            Text(unit)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(PuzzlePalette.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(PuzzlePalette.surface, in: RoundedRectangle(cornerRadius: 17))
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
