import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        ScreenContainer(
            title: hasStarted ? "LEVEL \\(store.level)" : "Physics Puzzle",
            subtitle: hasStarted ? "ひとつの画面で、つながった天秤全体を操作" : "つり合いの法則を見つけよう"
        ) {
            if hasStarted {
                VStack(alignment: .leading, spacing: 14) {
                    levelCard
                    missionCard
                    ConnectedBeamCanvas()
                        .environmentObject(store)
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
                Text("すべての天秤がひとつの大きな装置として糸でつながっています。青いおもりを動かすと、糸を通じてほかの天秤にも荷重が伝わります。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 8) {
                Text("CURRENT LEVEL").font(.caption.bold()).tracking(1.4).foregroundStyle(store.palette.secondaryText)
                Text("LEVEL \\(store.level)").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundStyle(store.palette.primaryText)
                Label("\\(store.puzzle.topology.title) ・ 天秤 \\(store.boards.count)台", systemImage: "point.3.connected.trianglepath.dotted")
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
                Text("接続された天秤：\\(store.boards.count)台")
                    .font(.caption).foregroundStyle(store.palette.secondaryText)
            }
        }
        .padding(16)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var missionCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("MISSION").font(.caption.bold()).tracking(1.2).foregroundStyle(store.palette.accent)
            Text("この装置全体をつり合わせよう").font(.headline).foregroundStyle(store.palette.primaryText)
            Text("天秤を別々のカードには分けず、糸・梁・おもりをひとつのフィールドにまとめています。青いおもりをドラッグしてください。")
                .font(.subheadline).foregroundStyle(store.palette.secondaryText)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))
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

private struct BeamNodeLayout: Identifiable {
    let board: BalanceBoard
    let center: CGPoint
    var id: UUID { board.id }
}

private struct ConnectedBeamCanvas: View {
    @EnvironmentObject private var store: GameStore
    @State private var dragOrigins: [UUID: Int] = [:]

    private let rowSpacing: CGFloat = 166
    private var maxDepth: Int {
        func depth(of board: BalanceBoard) -> Int {
            guard let parentID = board.parentID,
                  let parent = store.boards.first(where: { $0.id == parentID }) else { return 0 }
            return depth(of: parent) + 1
        }
        return store.boards.map { depth(of: $0) }.max() ?? 0
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let beamWidth = min(width * 0.62, 244)
            let height = CGFloat(maxDepth + 1) * rowSpacing + 34
            let nodes = makeLayouts(width: width, beamWidth: beamWidth)

            ZStack(alignment: .topLeading) {
                // All cords are drawn in the same shared field, connecting beam to beam.
                Path { path in
                    for node in nodes {
                        guard let parentID = node.board.parentID,
                              let parent = nodes.first(where: { $0.id == parentID }) else { continue }
                        let attachX = parent.center.x + CGFloat(node.board.parentPosition) * beamWidth / 8
                        let attach = CGPoint(x: attachX, y: parent.center.y + 13)
                        let pivot = CGPoint(x: node.center.x, y: node.center.y - 23)
                        path.move(to: attach)
                        path.addLine(to: pivot)
                    }
                }
                .stroke(store.palette.accent.opacity(0.85), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

                ForEach(nodes) { node in
                    beamNode(node, beamWidth: beamWidth)
                        .position(node.center)
                }
            }
            .frame(width: width, height: height, alignment: .topLeading)
            .background(store.palette.surface.opacity(0.72), in: RoundedRectangle(cornerRadius: 20))
            .overlay(alignment: .topLeading) {
                HStack(spacing: 12) {
                    legend(color: .orange, text: "固定")
                    legend(color: .blue, text: "移動")
                    legend(color: store.palette.accent, text: "接続糸")
                }
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .frame(height: height)
        }
        .frame(height: CGFloat(maxDepth + 1) * rowSpacing + 34)
    }

    private func makeLayouts(width: CGFloat, beamWidth: CGFloat) -> [BeamNodeLayout] {
        guard let root = store.rootBoards.first else { return [] }
        var result: [BeamNodeLayout] = []
        let centerX = width / 2

        func place(_ board: BalanceBoard, x: CGFloat, depth: Int, span: CGFloat) {
            let center = CGPoint(x: x, y: 78 + CGFloat(depth) * rowSpacing)
            result.append(BeamNodeLayout(board: board, center: center))
            let children = store.children(of: board)
            if children.count == 1, let child = children.first {
                let direction: CGFloat = child.parentPosition < 0 ? -1 : 1
                place(child, x: min(width - beamWidth * 0.36, max(beamWidth * 0.36, x + direction * span * 0.20)),
                      depth: depth + 1, span: span * 0.72)
            } else if children.count > 1 {
                for child in children {
                    let direction: CGFloat = child.parentPosition < 0 ? -1 : 1
                    place(child, x: x + direction * span * 0.24,
                          depth: depth + 1, span: span * 0.58)
                }
            }
        }

        place(root, x: centerX, depth: 0, span: min(width * 0.72, 300))
        return result
    }

    private func beamNode(_ node: BeamNodeLayout, beamWidth: CGFloat) -> some View {
        let board = node.board
        return VStack(spacing: 4) {
            HStack(spacing: 5) {
                Text("天秤 \\(board.number)")
                    .font(.caption.bold()).foregroundStyle(store.palette.primaryText)
                Text("\\(board.totalMass)kg")
                    .font(.caption2.bold()).foregroundStyle(store.palette.secondaryText)
            }
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(store.palette.background, in: Capsule())

            ZStack {
                Capsule().fill(store.palette.accent).frame(width: beamWidth, height: 8)
                ForEach(board.weights) { weight in
                    let xOffset = CGFloat(weight.position) * beamWidth / 8
                    VStack(spacing: 1) {
                        Image(systemName: weight.isMovable ? "arrow.left.and.right.circle.fill" : "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("\\(weight.mass)kg").font(.system(size: 10, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(weight.isMovable ? Color.blue : Color.orange)
                    .frame(width: 43, height: 34)
                    .background((weight.isMovable ? Color.blue : Color.orange).opacity(0.13),
                                in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8)
                        .stroke((weight.isMovable ? Color.blue : Color.orange).opacity(0.55), lineWidth: 1))
                    .offset(x: xOffset, y: -25)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            guard weight.isMovable, !store.solved else { return }
                            let origin = dragOrigins[weight.id] ?? {
                                dragOrigins[weight.id] = weight.position
                                return weight.position
                            }()
                            let unit = beamWidth / 8
                            let steps = Int((value.translation.width / unit).rounded())
                            store.moveWeight(boardID: board.id, weightID: weight.id, to: origin + steps)
                        }
                        .onEnded { _ in dragOrigins.removeValue(forKey: weight.id) })
                }
                Circle().fill(store.palette.accent).frame(width: 12, height: 12)
                Image(systemName: "triangle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(store.palette.accent.opacity(0.72))
                    .offset(y: 16)
            }
            HStack(spacing: 12) {
                Text("左 \\(board.leftMoment)")
                Text("右 \\(board.rightMoment)")
                Text(board.isBalanced ? "均衡" : "調整中")
                    .foregroundStyle(board.isBalanced ? store.palette.accent : store.palette.secondaryText)
            }
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(store.palette.secondaryText)
        }
        .frame(width: beamWidth + 12, height: 112)
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.caption2).foregroundStyle(store.palette.secondaryText)
        }
    }
}
