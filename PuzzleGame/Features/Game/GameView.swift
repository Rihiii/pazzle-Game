import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        ScreenContainer(
            title: hasStarted ? "LEVEL \(store.level)" : "Physics Puzzle",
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

private struct DraggableWeightMarker: View {
    let weight: BalanceWeight
    let beamWidth: CGFloat
    let isEnabled: Bool
    let onDrop: (Int) -> Void

    @GestureState private var dragTranslation: CGFloat = 0
    private var unitWidth: CGFloat { beamWidth / 8 }

    var body: some View {
        let movable = weight.isMovable
        VStack(spacing: 2) {
            Image(systemName: movable ? "arrow.left.and.right.circle.fill" : "lock.fill")
                .font(.system(size: 13, weight: .bold))
            Text("\(weight.mass)kg")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(movable ? Color.blue : Color.orange)
        .frame(width: 60, height: 50)
        .background((movable ? Color.blue : Color.orange).opacity(0.16),
                    in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke((movable ? Color.blue : Color.orange).opacity(0.72), lineWidth: 1.4))
        // Enlarge only the invisible touch area; keep the visible weight compact.
        .padding(7)
        .contentShape(Rectangle())
        // Keep the model position fixed until release so the hit target cannot run away
        // from the finger while the drag is in progress.
        .offset(x: CGFloat(weight.position) * unitWidth + dragTranslation, y: -25)
        .highPriorityGesture(
            DragGesture(minimumDistance: 3)
                .updating($dragTranslation) { value, state, _ in
                    guard movable && isEnabled else { return }
                    state = value.translation.width
                }
                .onEnded { value in
                    guard movable && isEnabled else { return }
                    // Slightly forgiving snap threshold: a deliberate short drag can
                    // move one notch without requiring an exact half-beam-width swipe.
                    let rawSteps = value.translation.width / unitWidth
                    let snappedSteps = rawSteps >= 0
                        ? floor(rawSteps + 0.35)
                        : ceil(rawSteps - 0.35)
                    onDrop(weight.position + Int(snappedSteps))
                }
        )
        .zIndex(movable ? 20 : 0)
        .accessibilityLabel("\(weight.mass)キログラムのおもり")
        .accessibilityHint(movable ? "左右にドラッグして位置を変更" : "固定されています")
    }
}

private struct ConnectedBeamCanvas: View {
    @EnvironmentObject private var store: GameStore
    private let rowSpacing: CGFloat = 142
    private let nodeHeight: CGFloat = 126

    var body: some View {
        GeometryReader { geometry in
            let viewportWidth = geometry.size.width
            let beamWidth = min(viewportWidth * 0.72, 244)
            let canvasHeight = CGFloat(max(1, store.boards.count)) * rowSpacing + 34
            let nodes = makeLayouts(canvasWidth: viewportWidth, beamWidth: beamWidth)

            ZStack(alignment: .topLeading) {
                Path { path in
                    for node in nodes {
                        guard let parentID = node.board.parentID,
                              let parent = nodes.first(where: { $0.id == parentID }) else { continue }
                        let parentAnchor = beamPoint(
                            center: parent.center,
                            supportPosition: parent.board.supportPosition,
                            pointPosition: node.board.parentPosition,
                            angle: parent.board.beamAngle,
                            beamWidth: beamWidth
                        )
                        let childAnchor = beamPoint(
                            center: node.center,
                            supportPosition: node.board.supportPosition,
                            pointPosition: node.board.suspensionPosition,
                            angle: node.board.beamAngle,
                            beamWidth: beamWidth
                        )
                        path.move(to: parentAnchor)
                        path.addLine(to: childAnchor)
                    }
                }
                .stroke(store.palette.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))

                ForEach(nodes) { node in
                    if let parentID = node.board.parentID,
                       let parent = nodes.first(where: { $0.id == parentID }) {
                        Circle()
                            .fill(store.palette.surface)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(store.palette.accent, lineWidth: 3))
                            .position(beamPoint(
                                center: parent.center,
                                supportPosition: parent.board.supportPosition,
                                pointPosition: node.board.parentPosition,
                                angle: parent.board.beamAngle,
                                beamWidth: beamWidth
                            ))
                    }
                }

                ForEach(nodes) { node in
                    beamNode(node, beamWidth: beamWidth)
                        .position(node.center)
                }
            }
            .frame(width: viewportWidth, height: canvasHeight, alignment: .topLeading)
            .background(store.palette.surface.opacity(0.72), in: RoundedRectangle(cornerRadius: 20))
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: 12) {
                    legend(color: .orange, text: "固定おもり")
                    legend(color: .blue, text: "移動おもり")
                    legend(color: store.palette.accent, text: "片側吊り点・接続糸")
                }
                .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .frame(height: CGFloat(max(1, store.boards.count)) * rowSpacing + 34)
    }

    private func makeLayouts(canvasWidth: CGFloat, beamWidth: CGFloat) -> [BeamNodeLayout] {
        guard let root = store.rootBoards.first else { return [] }
        var result: [BeamNodeLayout] = []
        var row = 0
        let halfNodeWidth = (beamWidth + 56) / 2

        func place(_ board: BalanceBoard, preferredX: CGFloat) {
            let centerX = min(canvasWidth - halfNodeWidth, max(halfNodeWidth, preferredX))
            let center = CGPoint(x: centerX, y: 78 + CGFloat(row) * rowSpacing)
            result.append(BeamNodeLayout(board: board, center: center))
            row += 1

            for child in store.children(of: board) {
                // Siblings occupy separate rows; no horizontal scrolling is needed.
                let horizontalShift = CGFloat(child.parentPosition) * beamWidth / 8 * 0.55
                place(child, preferredX: centerX + horizontalShift)
            }
        }

        place(root, preferredX: canvasWidth / 2)
        return result
    }

    private func beamPoint(
        center: CGPoint,
        supportPosition: Int,
        pointPosition: Int,
        angle: Double,
        beamWidth: CGFloat
    ) -> CGPoint {
        let pivot = CGPoint(
            x: center.x + CGFloat(supportPosition) * beamWidth / 8,
            y: center.y + 13
        )
        let horizontalDistance = CGFloat(pointPosition - supportPosition) * beamWidth / 8
        let cosine = CGFloat(cos(angle))
        let sine = CGFloat(sin(angle))
        return CGPoint(
            x: pivot.x + horizontalDistance * cosine,
            y: pivot.y + horizontalDistance * sine
        )
    }

    private func beamNode(_ node: BeamNodeLayout, beamWidth: CGFloat) -> some View {
        let board = node.board
        let parent = board.parentID.flatMap { parentID in store.boards.first(where: { $0.id == parentID }) }
        let connectionSide = board.parentPosition < 0 ? "左端" : "右端"
        let ropeSide = board.suspensionPosition < 0 ? "左端" : (board.suspensionPosition > 0 ? "右端" : "なし")
        let supportSide = board.supportPosition < 0 ? "左寄り" : (board.supportPosition > 0 ? "右寄り" : "中央")

        return VStack(spacing: 4) {
            Text("天秤 \(board.number) ・ \(board.totalMass)kg")
                .font(.caption.bold())
                .foregroundStyle(store.palette.primaryText)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(store.palette.surface, in: Capsule())

            if let parent {
                Text("天秤 \(parent.number) の\(connectionSide)接続 → 自身の\(ropeSide)接続")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(store.palette.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 5)
            } else {
                Text("固定支点")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(store.palette.secondaryText)
            }

            ZStack {
                Capsule().fill(store.palette.accent).frame(width: beamWidth, height: 8)

                ForEach(store.children(of: board)) { child in
                    Circle()
                        .fill(store.palette.surface)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(store.palette.accent, lineWidth: 2.5))
                        .offset(x: CGFloat(child.parentPosition) * beamWidth / 8)
                }

                // The rope eyelet and triangular fulcrum are separate physical points.
                if board.parentID != nil {
                    Circle()
                        .fill(store.palette.surface)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(store.palette.accent, lineWidth: 2.5))
                        .offset(x: CGFloat(board.suspensionPosition) * beamWidth / 8)
                }

                Circle()
                    .fill(store.palette.surface)
                    .frame(width: 15, height: 15)
                    .overlay(Circle().stroke(store.palette.primaryText, lineWidth: 2.5))
                    .offset(x: CGFloat(board.supportPosition) * beamWidth / 8)

                ForEach(board.weights) { weight in
                    DraggableWeightMarker(
                        weight: weight,
                        beamWidth: beamWidth,
                        isEnabled: !store.solved,
                        onDrop: { newPosition in
                            store.moveWeight(boardID: board.id, weightID: weight.id, to: newPosition)
                        }
                    )
                }

                Image(systemName: "triangle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(store.palette.accent.opacity(0.72))
                    .offset(x: CGFloat(board.supportPosition) * beamWidth / 8, y: 16)
            }
            .frame(width: beamWidth + 48, height: 50)
            .rotationEffect(
                .radians(board.beamAngle),
                anchor: UnitPoint(
                    x: 0.5 + CGFloat(board.supportPosition) * beamWidth / 8 / (beamWidth + 48),
                    y: 0.5
                )
            )
            .animation(.spring(response: 0.42, dampingFraction: 0.72), value: board.momentDifference)

            HStack(spacing: 12) {
                Text("左 \(board.leftMoment)")
                Text("右 \(board.rightMoment)")
                Text(board.isBalanced ? "均衡" : "傾きあり")
                    .foregroundStyle(board.isBalanced ? store.palette.accent : store.palette.secondaryText)
            }
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(store.palette.secondaryText)
        }
        .frame(width: beamWidth + 56, height: nodeHeight)
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.caption2).foregroundStyle(store.palette.secondaryText)
        }
    }
}
