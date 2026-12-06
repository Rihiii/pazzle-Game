import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        ScreenContainer(
            title: hasStarted ? "LEVEL \(store.level)" : "Physics Puzzle",
            subtitle: hasStarted ? "糸でつながった天秤全体をつり合わせよう" : "つり合いの法則を見つけよう"
        ) {
            if hasStarted {
                VStack(alignment: .leading, spacing: 16) {
                    levelCard
                    missionCard
                    connectedStructure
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
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(store.palette.accent)
                Text("次の挑戦を始めよう")
                    .font(.title2.bold())
                    .foregroundStyle(store.palette.primaryText)
                Text("天秤同士が糸でつながった、ひとつの連結パズルです。青いおもりを動かすと、その天秤を吊るす糸を通じて上の天秤にも荷重が伝わります。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 8) {
                Text("CURRENT LEVEL").font(.caption.bold()).tracking(1.4).foregroundStyle(store.palette.secondaryText)
                Text("LEVEL \(store.level)").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundStyle(store.palette.primaryText)
                Label("\(store.puzzle.topology.title) ・ 天秤 \(store.boards.count)台", systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(store.palette.accent)
                Text(store.puzzle.topology.description)
                    .font(.subheadline).foregroundStyle(store.palette.secondaryText)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            Button { hasStarted = true } label: {
                HStack(spacing: 10) {
                    Text("ゲームをスタートする")
                    Image(systemName: "arrow.right")
                }
                .font(.headline).frame(maxWidth: .infinity).frame(height: 58)
                .foregroundStyle(.white)
                .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private var levelCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("CURRENT LEVEL").font(.caption.bold()).tracking(1.3).foregroundStyle(store.palette.secondaryText)
                Text(String(format: "%02d", store.level)).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(store.palette.primaryText)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Label(store.puzzle.topology.title, systemImage: "point.3.connected.trianglepath.dotted")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(store.palette.accent)
                Text("接続された天秤：\(store.boards.count)台")
                    .font(.caption).foregroundStyle(store.palette.secondaryText)
            }
        }
        .padding(18)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var missionCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("MISSION").font(.caption.bold()).tracking(1.2).foregroundStyle(store.palette.accent)
            Text("連結された天秤全体を水平にしよう。").font(.headline).foregroundStyle(store.palette.primaryText)
            Text("オレンジ色は固定おもり、青色は移動できるおもりです。下の天秤の重さは糸を通じて上へ伝わります。個別クリアではなく、すべての接続を含む全体のつり合いで判定します。")
                .font(.subheadline).foregroundStyle(store.palette.secondaryText)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var connectedStructure: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("CONNECTED MOBILE").font(.caption.bold()).tracking(1.2).foregroundStyle(store.palette.secondaryText)
                Spacer()
                Text("全体判定").font(.caption.bold()).foregroundStyle(store.palette.accent)
            }
            ForEach(store.rootBoards) { root in
                BeamTreeView(board: root, depth: 0)
            }
            HStack(spacing: 8) {
                legend(color: .orange, text: "固定おもり")
                legend(color: .blue, text: "移動できるおもり")
                legend(color: store.palette.accent, text: "接続糸")
            }
            .padding(.top, 4)
        }
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.caption2).foregroundStyle(store.palette.secondaryText)
        }
    }

    private var actionArea: some View {
        VStack(spacing: 10) {
            if store.solved {
                Label("連結システム全体がつり合いました！", systemImage: "checkmark.seal.fill")
                    .font(.headline).foregroundStyle(store.palette.accent)
                Button(action: store.nextPuzzle) {
                    Label("次のステージへ", systemImage: "arrow.right")
                        .font(.headline).frame(maxWidth: .infinity).frame(height: 54)
                        .foregroundStyle(.white)
                        .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
            } else {
                Label("青いおもりをドラッグして調整しよう", systemImage: "hand.draw")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(store.palette.secondaryText)
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
            }
        }
        .padding(.bottom, 8)
    }
}

private struct BeamTreeView: View {
    @EnvironmentObject private var store: GameStore
    let board: BalanceBoard
    let depth: Int
    @State private var dragOrigins: [UUID: Int] = [:]
    @State private var beamAngle: Double = 0

    private var children: [BalanceBoard] { store.children(of: board) }

    var body: some View {
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("天秤 \(board.number)")
                        .font(.headline).foregroundStyle(store.palette.primaryText)
                    Spacer()
                    Text("総荷重 \(board.totalMass) kg")
                        .font(.caption.bold()).foregroundStyle(store.palette.secondaryText)
                }
                GeometryReader { geo in
                    let center = geo.size.width / 2
                    let unit = (geo.size.width - 64) / 8
                    ZStack {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(store.palette.accent)
                            .frame(width: geo.size.width - 28, height: 9)
                            .position(x: center, y: 90)
                            .rotationEffect(.radians(beamAngle), anchor: UnitPoint(x: 0.5, y: 0.5))
                        ForEach(board.weights) { weight in
                            let x = center + CGFloat(weight.position) * unit
                            Rectangle()
                                .fill(weight.isMovable ? Color.blue : Color.orange)
                                .frame(width: 2, height: 22)
                                .position(x: x, y: 75)
                            weightChip(weight)
                                .position(x: x, y: 48)
                                .gesture(DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        guard weight.isMovable, !store.solved else { return }
                                        let origin = dragOrigins[weight.id] ?? {
                                            dragOrigins[weight.id] = weight.position
                                            return weight.position
                                        }()
                                        let steps = Int((value.translation.width / unit).rounded())
                                        store.moveWeight(boardID: board.id, weightID: weight.id, to: origin + steps)
                                    }
                                    .onEnded { _ in dragOrigins.removeValue(forKey: weight.id) })
                        }
                        Circle().fill(store.palette.accent).frame(width: 13, height: 13).position(x: center, y: 90)
                        Path { path in
                            path.move(to: CGPoint(x: center, y: 98))
                            path.addLine(to: CGPoint(x: center - 18, y: 126))
                            path.addLine(to: CGPoint(x: center + 18, y: 126))
                            path.closeSubpath()
                        }
                        .fill(store.palette.accent.opacity(0.65))
                    }
                }
                .frame(height: 132)
                HStack {
                    torqueLabel("左", value: board.leftMoment, color: .orange)
                    Spacer()
                    torqueLabel("右", value: board.rightMoment, color: .blue)
                }
                Text(board.isBalanced ? "この梁のモーメントは均衡" : (board.momentDifference > 0 ? "右側のモーメントが大きい" : "左側のモーメントが大きい"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(store.palette.secondaryText)
            }
            .padding(14)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 16))
            .onAppear { animateBeam() }
            .onChange(of: board.momentDifference) { _, _ in animateBeam() }

            if !children.isEmpty {
                HStack(spacing: 0) {
                    Rectangle().fill(store.palette.accent.opacity(0.65)).frame(width: 2, height: 18)
                    Text(children.count == 1 ? "糸で下の天秤へ接続" : "糸が \(children.count) 方向へ分岐")
                        .font(.caption2.weight(.semibold)).foregroundStyle(store.palette.accent)
                        .padding(.leading, 7)
                }
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(children) { child in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Image(systemName: child.parentPosition < 0 ? "arrow.down.left" : "arrow.down.right")
                                    .font(.caption2.bold())
                                Text(child.parentPosition < 0 ? "左側の糸で接続" : "右側の糸で接続")
                                    .font(.caption2.weight(.semibold))
                            }
                            .foregroundStyle(store.palette.accent)
                            BeamTreeView(board: child, depth: depth + 1)
                        }
                    }
                }
                .padding(.leading, depth == 0 ? 0 : 8)
            }
        }
    }

    private func weightChip(_ weight: BalanceWeight) -> some View {
        let tint: Color = weight.isMovable ? .blue : .orange
        return VStack(spacing: 1) {
            Image(systemName: weight.isMovable ? "arrow.left.and.right.circle.fill" : "lock.fill")
                .font(.system(size: 10, weight: .bold))
            Text("\(weight.mass)kg").font(.system(size: 10, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(tint)
        .frame(width: 46, height: 38)
        .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(tint.opacity(0.55), lineWidth: 1))
    }

    private func torqueLabel(_ title: String, value: Int, color: Color) -> some View {
        Text("\(title)側 \(value) kg・目盛")
            .font(.caption2.bold()).foregroundStyle(color)
    }

    private func animateBeam() {
        let angle = min(0.30, max(-0.30, Double(board.momentDifference) * 0.008))
        withAnimation(.interpolatingSpring(stiffness: 42, damping: 7)) { beamAngle = angle }
    }
}
