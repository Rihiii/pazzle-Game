import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        ScreenContainer(
            title: hasStarted ? "LEVEL \\(store.level)" : "Physics Puzzle",
            subtitle: hasStarted ? "すべての天秤をつり合わせよう" : "つり合いの法則を見つけよう"
        ) {
            if hasStarted {
                VStack(alignment: .leading, spacing: 16) {
                    levelCard
                    missionCard
                    balanceBoards
                    actionArea
                }
            } else {
                startScreen
            }
        }
    }

    private var startScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "scale.3d")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(store.palette.accent)
                Text("次の挑戦を始めよう")
                    .font(.title2.bold())
                    .foregroundStyle(store.palette.primaryText)
                Text("天秤にあるおもりを直接動かして、すべての天秤をつり合わせよう。レベルが上がると天秤の数も増えていきます。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 8) {
                Text("CURRENT LEVEL")
                    .font(.caption.bold())
                    .tracking(1.4)
                    .foregroundStyle(store.palette.secondaryText)
                Text("LEVEL \\(store.level)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(store.palette.primaryText)
                Text("このレベルでは天秤が\\(BalancePuzzle.make(level: store.level).initialBoards.count)台登場します。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            Button {
                hasStarted = true
            } label: {
                HStack(spacing: 10) {
                    Text("ゲームをスタートする")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .foregroundStyle(.white)
                .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private var levelCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("CURRENT LEVEL")
                    .font(.caption.bold())
                    .tracking(1.3)
                    .foregroundStyle(store.palette.secondaryText)
                Text(String(format: "%02d", store.level))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(store.palette.primaryText)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Label("\\(store.boards.count)台の天秤", systemImage: "scale.3d")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(store.palette.accent)
                Text("クリア：\\(store.boards.filter(\\.isBalanced).count) / \\(store.boards.count)")
                    .font(.caption)
                    .foregroundStyle(store.palette.secondaryText)
            }
        }
        .padding(18)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var missionCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("MISSION")
                .font(.caption.bold())
                .tracking(1.2)
                .foregroundStyle(store.palette.accent)
            Text("すべての天秤を水平にしよう。")
                .font(.headline)
                .foregroundStyle(store.palette.primaryText)
            Text("オレンジ色のおもりは固定。青色のおもりを動かして、天秤を1台ずつクリアしましょう。")
                .font(.subheadline)
                .foregroundStyle(store.palette.secondaryText)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var balanceBoards: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("BALANCE PUZZLES")
                    .font(.caption.bold())
                    .tracking(1.2)
                    .foregroundStyle(store.palette.secondaryText)
                Spacer()
                Text("全\\(store.boards.count)台")
                    .font(.caption.bold())
                    .foregroundStyle(store.palette.accent)
            }
            ForEach(store.boards) { board in
                BalanceBoardView(board: board)
            }
        }
    }

    private var actionArea: some View {
        VStack(spacing: 10) {
            if store.solved {
                Label("全\\(store.boards.count)台クリア！すべての天秤がつり合いました", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(store.palette.accent)
                Button(action: store.nextPuzzle) {
                    Label("次のステージへ", systemImage: "arrow.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .foregroundStyle(.white)
                        .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
            } else {
                Label("青いおもりをドラッグして動かそう", systemImage: "hand.draw")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(store.palette.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
        }
        .padding(.bottom, 8)
    }
}

private struct BalanceBoardView: View {
    @ObservedObject var store: GameStore
    let board: BalanceBoard
    @State private var beamAngle: Double = 0
    @State private var dragOrigins: [UUID: Int] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("天秤 \\(board.number)")
                    .font(.headline)
                    .foregroundStyle(store.palette.primaryText)
                Spacer()
                if board.isBalanced {
                    Label("CLEAR", systemImage: "checkmark.circle.fill")
                        .font(.caption.bold())
                        .foregroundStyle(store.palette.accent)
                } else {
                    Text("指でおもりを移動")
                        .font(.caption)
                        .foregroundStyle(store.palette.secondaryText)
                }
            }

            GeometryReader { geo in
                let center = geo.size.width / 2
                let unit = (geo.size.width - 56) / 8

                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: 8, y: 132))
                        path.addLine(to: CGPoint(x: geo.size.width - 8, y: 132))
                    }
                    .stroke(store.palette.border, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))

                    ZStack {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(
                                LinearGradient(
                                    colors: [store.palette.accent.opacity(0.72), store.palette.accent, store.palette.accent.opacity(0.72)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: geo.size.width - 34, height: 10)
                            .position(x: center, y: 132)

                        ForEach(board.weights) { weight in
                            let x = center + CGFloat(weight.position) * unit
                            Rectangle()
                                .fill(weight.isMovable ? Color.blue.opacity(0.8) : Color.orange.opacity(0.85))
                                .frame(width: 2.5, height: 25)
                                .position(x: x, y: 113)

                            if weight.isMovable && !board.isBalanced {
                                weightView(weight, movable: true)
                                    .position(x: x, y: 78)
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { value in
                                                let origin = dragOrigins[weight.id] ?? {
                                                    dragOrigins[weight.id] = weight.position
                                                    return weight.position
                                                }()
                                                let steps = Int((value.translation.width / unit).rounded())
                                                store.moveWeight(boardID: board.id, weightID: weight.id, to: origin + steps)
                                            }
                                            .onEnded { _ in
                                                dragOrigins.removeValue(forKey: weight.id)
                                            }
                                    )
                            } else {
                                weightView(weight, movable: weight.isMovable)
                                    .position(x: x, y: 78)
                            }
                        }

                        RoundedRectangle(cornerRadius: 4)
                            .fill(store.palette.accent)
                            .frame(width: 58, height: 8)
                            .position(x: center, y: 132)
                    }
                    .rotationEffect(.radians(beamAngle), anchor: UnitPoint(x: 0.5, y: 132.0 / 218.0))

                    Path { path in
                        path.move(to: CGPoint(x: center, y: 139))
                        path.addLine(to: CGPoint(x: center - 27, y: 190))
                        path.addLine(to: CGPoint(x: center + 27, y: 190))
                        path.closeSubpath()
                    }
                    .fill(store.palette.accent.opacity(0.88))

                    Circle()
                        .fill(store.palette.primaryText.opacity(0.12))
                        .frame(width: 9, height: 9)
                        .position(x: center, y: 132)

                    Text("支点")
                        .font(.caption2)
                        .foregroundStyle(store.palette.secondaryText)
                        .position(x: center, y: 202)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 218)

            HStack(spacing: 8) {
                momentReadout(title: "LEFT", value: board.leftMoment, tint: .orange)
                momentReadout(title: "RIGHT", value: board.rightMoment, tint: .blue)
            }

            Text(statusText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(board.isBalanced ? store.palette.accent : store.palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2)
        }
        .padding(16)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
        .onAppear { animateBeam(for: board.momentDifference) }
        .onChange(of: board.momentDifference) { _, difference in
            animateBeam(for: difference)
        }
    }

    private func weightView(_ weight: BalanceWeight, movable: Bool) -> some View {
        let tint: Color = movable ? .blue : .orange
        return VStack(spacing: 2) {
            Image(systemName: movable ? "arrow.left.and.right.circle.fill" : "lock.fill")
                .font(.system(size: 11, weight: .bold))
            Text("\\(weight.mass) kg")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(tint)
        .frame(width: 48, height: 42)
        .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(tint.opacity(0.65), lineWidth: 1.2)
        )
        .shadow(color: .black.opacity(0.10), radius: 3, y: 2)
    }

    private func momentReadout(title: String, value: Int, tint: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2.bold())
                .tracking(1)
                .foregroundStyle(store.palette.secondaryText)
            Text("\\(value)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
            Text("kg・目盛")
                .font(.caption2)
                .foregroundStyle(store.palette.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(store.palette.canvas, in: RoundedRectangle(cornerRadius: 12))
    }

    private var statusText: String {
        if board.isBalanced { return "つり合いました！この天秤はクリアです。" }
        if board.momentDifference > 0 { return "右側の力が大きい！右側が下がっています。" }
        if board.momentDifference < 0 { return "左側の力が大きい！左側が下がっています。" }
        return "つり合い中です。"
    }

    private func animateBeam(for difference: Int) {
        let targetAngle = min(0.34, max(-0.34, Double(difference) * 0.045))
        withAnimation(.interpolatingSpring(stiffness: 38, damping: 5.5, initialVelocity: 0.12)) {
            beamAngle = targetAngle
        }
    }
}
