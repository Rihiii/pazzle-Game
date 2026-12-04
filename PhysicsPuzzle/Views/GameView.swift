import SwiftUI

struct GameView: View {
    @AppStorage("physicsPuzzle.highestLevel") private var highestLevel = 1
    @State private var level = 1
    @State private var puzzle = PuzzleGenerator.make(level: 1)
    @State private var placements: [WeightPlacement] = []
    @State private var selectedWeightID: UUID?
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
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            VStack(spacing: 18) {
                header
                VStack(spacing: 6) {
                    Text("天秤をつり合わせよう").font(.title2.bold())
                    Text("重りを選んでから、置く場所をタップ")
                        .font(.subheadline).foregroundStyle(.secondary)
                }.padding(.top, 4)
                balanceBoard
                momentCard
                weightTray
                Spacer(minLength: 2)
                HStack(spacing: 12) {
                    Button(action: resetPuzzle) {
                        Label("やり直す", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                    }.buttonStyle(.bordered)
                    Button(action: loadNewPuzzle) {
                        Label("問題を更新", systemImage: "shuffle").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                }
            }.padding()
        }
        .alert("バランス成功！", isPresented: $showSuccess) {
            Button("次のレベルへ", action: advanceLevel)
        } message: {
            Text("左右のモーメントが一致しました。レベル\(level)クリア！")
        }
        .onChange(of: isSolved) { _, solved in if solved { showSuccess = true } }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE").font(.caption2.weight(.heavy)).tracking(2).foregroundStyle(.secondary)
                Text("LEVEL \(level)").font(.headline.monospacedDigit())
            }
            Spacer()
            Label("最高 \(highestLevel)", systemImage: "trophy.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
        }
    }

    private var balanceBoard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                sideSlots(.left)
                Spacer(minLength: 0)
                sideSlots(.right)
            }.padding(.horizontal, 8)
            Rectangle().fill(Color.primary.opacity(0.75)).frame(height: 7).clipShape(Capsule())
                .overlay { Circle().fill(.orange).frame(width: 15, height: 15) }
            Triangle().fill(Color.orange.gradient).frame(width: 72, height: 55).offset(y: -1)
        }
        .padding(.vertical, 22).padding(.horizontal, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1) }
    }

    private func sideSlots(_ side: BeamSide) -> some View {
        VStack(spacing: 9) {
            Text(side.title).font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(puzzle.slotDistances.reversed(), id: \.self) { distance in
                Button { placeSelectedWeight(on: side, distance: distance) } label: {
                    let placed = placements.filter { $0.side == side && $0.distance == distance }
                    VStack(spacing: 2) {
                        if placed.isEmpty {
                            Image(systemName: "plus").font(.caption.bold()).foregroundStyle(.secondary)
                        } else {
                            Text(placed.map { String($0.weight.mass) }.joined(separator: " + "))
                                .font(.caption2.bold()).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.55)
                        }
                        Text("距離 \(distance)").font(.system(size: 9, weight: .medium, design: .rounded)).foregroundStyle(.secondary)
                    }
                    .frame(width: 78, height: 43)
                    .background(placed.isEmpty ? Color(uiColor: .tertiarySystemFill) : Color.teal,
                                in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain).accessibilityLabel("\(side.title)側、距離\(distance)")
            }
        }.frame(maxWidth: .infinity)
    }

    private var momentCard: some View {
        HStack(spacing: 0) {
            momentValue(title: "左のモーメント", value: leftMoment, color: .blue)
            Divider().frame(height: 42)
            momentValue(title: "右のモーメント", value: rightMoment, color: .pink)
        }.padding(.vertical, 12).background(.background, in: RoundedRectangle(cornerRadius: 16))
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
                Text(isSolved ? "クリア！" : "すべて配置しました。左右の数値を確認しよう。")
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
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.padding(14).background(.background, in: RoundedRectangle(cornerRadius: 20))
    }

    private func placeSelectedWeight(on side: BeamSide, distance: Int) {
        guard let id = selectedWeightID,
              let weight = remainingWeights.first(where: { $0.id == id }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            placements.append(WeightPlacement(weight: weight, side: side, distance: distance))
            selectedWeightID = nil
        }
    }

    private func resetPuzzle() {
        placements.removeAll()
        selectedWeightID = nil
    }
    private func loadNewPuzzle() {
        resetPuzzle()
        puzzle = PuzzleGenerator.make(level: level)
    }
    private func advanceLevel() {
        level += 1
        highestLevel = max(highestLevel, level)
        resetPuzzle()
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
