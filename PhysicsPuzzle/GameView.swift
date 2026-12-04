import SwiftUI

struct GameView: View {
    @AppStorage("physicsPuzzle.highestLevel") private var highestLevel = 1
    @State private var level = 1
    @State private var puzzle = PuzzleGenerator.make(level: 1)
    @State private var placements: [WeightPlacement] = []
    @State private var selectedWeightID: UUID?
    @State private var showSuccess = false

    private var remainingWeights: [Weight] {
        puzzle.weights.filter { weight in
            !placements.contains(where: { $0.weight.id == weight.id })
        }
    }

    private var leftTorque: Int {
        placements.filter { $0.side == .left }.reduce(0) { $0 + $1.weight.mass * $1.distance }
    }

    private var rightTorque: Int {
        placements.filter { $0.side == .right }.reduce(0) { $0 + $1.weight.mass * $1.distance }
    }

    private var isBalanced: Bool {
        remainingWeights.isEmpty && leftTorque == rightTorque && !placements.isEmpty
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            VStack(spacing: 18) {
                header

                VStack(spacing: 8) {
                    Text("天秤をつり合わせよう")
                        .font(.title2.bold())
                    Text("重りを選び、置く位置をタップしてください。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 4)

                balanceBoard

                torquePanel

                weightTray

                Spacer(minLength: 4)

                HStack(spacing: 12) {
                    Button {
                        placements.removeAll()
                        selectedWeightID = nil
                    } label: {
                        Label("やり直す", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        nextPuzzle()
                    } label: {
                        Label("新しい問題", systemImage: "shuffle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .alert("バランス成功！", isPresented: $showSuccess) {
            Button("次のレベルへ") { advanceLevel() }
        } message: {
            Text("左右のモーメントが一致しました。レベル\(level)クリア！")
        }
        .onChange(of: isBalanced) { _, balanced in
            if balanced { showSuccess = true }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.caption2.weight(.heavy))
                    .tracking(2)
                    .foregroundStyle(.secondary)
                Text("LEVEL \(level)")
                    .font(.headline.monospacedDigit())
            }
            Spacer()
            Label("最高 \(highestLevel)", systemImage: "trophy.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
        }
    }

    private var balanceBoard: some View {
        VStack(spacing: 0) {
            HStack {
                sideSlots(.left)
                Spacer(minLength: 24)
                sideSlots(.right)
            }
            .padding(.horizontal, 12)

            Rectangle()
                .fill(Color.primary.opacity(0.75))
                .frame(height: 7)
                .clipShape(Capsule())
                .overlay(alignment: .center) {
                    Circle().fill(.orange).frame(width: 14, height: 14)
                }

            Triangle()
                .fill(Color.orange.gradient)
                .frame(width: 72, height: 58)
                .offset(y: -1)
        }
        .padding(.vertical, 26)
        .padding(.horizontal, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }

    private func sideSlots(_ side: BeamSide) -> some View {
        VStack(spacing: 10) {
            Text(side.title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            ForEach(puzzle.slotDistances.reversed(), id: \.self) { distance in
                Button {
                    placeSelectedWeight(on: side, distance: distance)
                } label: {
                    VStack(spacing: 3) {
                        let placed = placements.filter { $0.side == side && $0.distance == distance }
                        if placed.isEmpty {
                            Image(systemName: "plus")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        } else {
                            Text(placed.map { String($0.weight.mass) }.joined(separator: " + "))
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        Text("\(distance)")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 58, height: 42)
                    .background(placements.contains(where: { $0.side == side && $0.distance == distance }) ? Color.teal : Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(side.title)側、距離\(distance)")
            }
        }
    }

    private var torquePanel: some View {
        HStack(spacing: 0) {
            torqueValue(title: "左のモーメント", value: leftTorque, color: .blue)
            Divider().frame(height: 42)
            torqueValue(title: "右のモーメント", value: rightTorque, color: .pink)
        }
        .padding(.vertical, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
    }

    private func torqueValue(title: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text("\(value)")
                .font(.title2.bold().monospacedDigit())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private var weightTray: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("重り")
                    .font(.headline)
                Spacer()
                Text("残り \(remainingWeights.count) 個")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if remainingWeights.isEmpty {
                Text("すべて配置しました。左右の数値を確認しよう！")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 58)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 10)], spacing: 10) {
                    ForEach(remainingWeights) { weight in
                        Button {
                            selectedWeightID = selectedWeightID == weight.id ? nil : weight.id
                        } label: {
                            VStack(spacing: 2) {
                                Image(systemName: "scalemass.fill")
                                    .font(.title3)
                                Text("\(weight.mass) kg")
                                    .font(.caption.bold().monospacedDigit())
                            }
                            .foregroundStyle(selectedWeightID == weight.id ? .white : .primary)
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .background(selectedWeightID == weight.id ? Color.indigo : Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(selectedWeightID == weight.id ? Color.indigo : Color.primary.opacity(0.08), lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
    }

    private func placeSelectedWeight(on side: BeamSide, distance: Int) {
        guard let id = selectedWeightID,
              let weight = remainingWeights.first(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
    }

    private func nextPuzzle() {
        placements.removeAll()
        selectedWeightID = nil
        puzzle = PuzzleGenerator.make(level: level)
    }

    private func advanceLevel() {
        level += 1
        highestLevel = max(highestLevel, level)
        placements.removeAll()
        selectedWeightID = nil
        puzzle = PuzzleGenerator.make(level: level)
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
