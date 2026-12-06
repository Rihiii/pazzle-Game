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
    let depth: Int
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
    @State private var zoomScale: CGFloat = 1.0
    private let beamWidth: CGFloat = 220
    private let nodeHeight: CGFloat = 126
    private let columnSpacing: CGFloat = 320
    private let rowSpacing: CGFloat = 190

    var body: some View {
        GeometryReader { geometry in
            let layout = makeLayouts()
            let scaledWidth = layout.width * zoomScale
            let scaledHeight = layout.height * zoomScale

            VStack(spacing: 9) {
                ScrollView([.horizontal, .vertical]) {
                    ZStack(alignment: .topLeading) {
                        Path { path in
                            // Ceiling rail: the top-level beam is suspended by a cord,
                            // never balanced on a triangular floor stand.
                            if let root = layout.nodes.first(where: { $0.depth == 0 }) {
                                let anchor = beamPoint(
                                    center: root.center,
                                    supportPosition: root.board.supportPosition,
                                    pointPosition: root.board.suspensionPosition,
                                    angle: root.board.beamAngle
                                )
                                path.move(to: CGPoint(x: anchor.x - 76, y: 24))
                                path.addLine(to: CGPoint(x: anchor.x + 76, y: 24))
                                path.move(to: CGPoint(x: anchor.x, y: 24))
                                path.addLine(to: anchor)
                            }

                            // Every child beam hangs from a cord tied directly to
                            // a point on its parent beam.
                            for node in layout.nodes {
                                guard let parentID = node.board.parentID,
                                      let parent = layout.nodes.first(where: { $0.id == parentID }) else { continue }
                                let parentAnchor = beamPoint(
                                    center: parent.center,
                                    supportPosition: parent.board.supportPosition,
                                    pointPosition: node.board.parentPosition,
                                    angle: parent.board.beamAngle
                                )
                                let childAnchor = beamPoint(
                                    center: node.center,
                                    supportPosition: node.board.supportPosition,
                                    pointPosition: node.board.suspensionPosition,
                                    angle: node.board.beamAngle
                                )
                                path.move(to: parentAnchor)
                                path.addLine(to: childAnchor)
                            }
                        }
                        .stroke(store.palette.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))

                        ForEach(layout.nodes) { node in
                            if let parentID = node.board.parentID,
                               let parent = layout.nodes.first(where: { $0.id == parentID }) {
                                Circle()
                                    .fill(store.palette.surface)
                                    .frame(width: 12, height: 12)
                                    .overlay(Circle().stroke(store.palette.accent, lineWidth: 3))
                                    .position(beamPoint(
                                        center: parent.center,
                                        supportPosition: parent.board.supportPosition,
                                        pointPosition: node.board.parentPosition,
                                        angle: parent.board.beamAngle
                                    ))
                            }
                        }

                        ForEach(layout.nodes) { node in
                            beamNode(node)
                                .position(node.center)
                        }
                    }
                    .frame(width: layout.width, height: layout.height, alignment: .topLeading)
                    .scaleEffect(zoomScale, anchor: .topLeading)
                    .frame(width: scaledWidth, height: scaledHeight, alignment: .topLeading)
                    .background(store.palette.surface.opacity(0.72), in: RoundedRectangle(cornerRadius: 20))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .frame(height: min(430, max(300, geometry.size.height - 48)))
                .background(store.palette.surface.opacity(0.35), in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(store.palette.secondaryText.opacity(0.18), lineWidth: 1))

                HStack(spacing: 12) {
                    Button {
                        zoomScale = max(0.55, zoomScale - 0.1)
                    } label: {
                        Image(systemName: "minus.magnifyingglass")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 38, height: 34)
                    }
                    .buttonStyle(.plain)
                    .disabled(zoomScale <= 0.55)

                    Slider(value: $zoomScale, in: 0.55...1.5, step: 0.05)
                        .tint(store.palette.accent)
                        .accessibilityLabel("天秤フィールドのズーム")

                    Button {
                        zoomScale = min(1.5, zoomScale + 0.1)
                    } label: {
                        Image(systemName: "plus.magnifyingglass")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 38, height: 34)
                    }
                    .buttonStyle(.plain)
                    .disabled(zoomScale >= 1.5)

                    Button("リセット") {
                        zoomScale = 1.0
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.plain)
                }
                .foregroundStyle(store.palette.primaryText)
                .padding(.horizontal, 8)

                HStack(spacing: 12) {
                    legend(color: .orange, text: "固定おもり")
                    legend(color: .blue, text: "移動おもり")
                    legend(color: store.palette.accent, text: "吊り糸・天井")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(height: 486)
    }

    private func makeLayouts() -> (nodes: [BeamNodeLayout], width: CGFloat, height: CGFloat) {
        guard let root = store.rootBoards.first else {
            return ([], 360, 300)
        }

        var result: [BeamNodeLayout] = []
        var leafIndex = 0
        var minimumX: CGFloat = 0
        var maximumX: CGFloat = 0

        // Each child is positioned so its suspension eyelet is directly below
        // the exact point where its cord leaves the parent beam. This keeps
        // every cord vertical while branch points naturally spread sideways.
        func place(_ board: BalanceBoard, depth: Int, centerX: CGFloat) -> CGFloat {
            let children = store.children(of: board)
            let y: CGFloat

            if children.isEmpty {
                y = 112 + CGFloat(leafIndex) * rowSpacing
                leafIndex += 1
            } else {
                let childYs = children.map { child in
                    let childX = centerX
                        + CGFloat(child.parentPosition - child.supportPosition) * beamWidth / 8
                    return place(child, depth: depth + 1, centerX: childX)
                }
                y = childYs.reduce(0, +) / CGFloat(childYs.count)
            }

            minimumX = min(minimumX, centerX)
            maximumX = max(maximumX, centerX)
            result.append(BeamNodeLayout(
                board: board,
                center: CGPoint(x: centerX, y: y),
                depth: depth
            ))
            return y
        }

        _ = place(root, depth: 0, centerX: 0)
        let horizontalOffset = 150 - minimumX
        result = result.map { node in
            BeamNodeLayout(
                board: node.board,
                center: CGPoint(x: node.center.x + horizontalOffset, y: node.center.y),
                depth: node.depth
            )
        }
        let width = max(360, maximumX - minimumX + 300)
        let height = max(300, 150 + CGFloat(max(1, leafIndex)) * rowSpacing)
        return (result, width, height)
    }

    private func beamPoint(
        center: CGPoint,
        supportPosition: Int,
        pointPosition: Int,
        angle: Double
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

    private func beamNode(_ node: BeamNodeLayout) -> some View {
        let board = node.board
        let parent = board.parentID.flatMap { parentID in store.boards.first(where: { $0.id == parentID }) }
        let connectionSide = board.parentPosition < 0 ? "左側" : "右側"

        return VStack(spacing: 4) {
            Text("天秤 \(board.number) ・ \(board.totalMass)kg")
                .font(.caption.bold())
                .foregroundStyle(store.palette.primaryText)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(store.palette.surface, in: Capsule())

            if let parent {
                Text("天秤 \(parent.number) の\(connectionSide)に糸で接続")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(store.palette.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 5)
            } else {
                Text("天井から糸で吊り下げ")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(store.palette.accent)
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

                // The suspension cord is tied to the beam itself. No triangular
                // support is drawn beneath a beam that is hanging in mid-air.
                Circle()
                    .fill(store.palette.surface)
                    .frame(width: 15, height: 15)
                    .overlay(Circle().stroke(store.palette.primaryText, lineWidth: 2.5))
                    .offset(x: CGFloat(board.suspensionPosition - board.supportPosition) * beamWidth / 8)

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
