import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [store.palette.canvas, store.palette.canvas.opacity(0.92), store.palette.surface.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                if hasStarted {
                    playScreen(size: proxy.size)
                } else {
                    startScreen
                }
            }
        }
        .background(store.palette.canvas.ignoresSafeArea())
    }

    private var startScreen: some View {
        VStack(spacing: 0) {
            header(title: "PHYSICS PUZZLE", subtitle: "力のつながりを、見抜こう")
            Spacer(minLength: 24)
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "scale.3d")
                        .font(.system(size: 26, weight: .medium))
                        .foregroundStyle(store.palette.accent)
                    Spacer()
                    Text("STAGE \(String(format: "%02d", store.level))")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(store.palette.accent)
                }
                Text("ひとつの装置を、\nひとつの空間で。")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(store.palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text("天秤は糸でつながり、力を伝え合います。青いおもりを動かして、連結した装置全体をつり合わせましょう。")
                    .font(.system(size: 15))
                    .lineSpacing(5)
                    .foregroundStyle(store.palette.secondaryText)
                HStack(spacing: 8) {
                    Label(store.puzzle.topology.title, systemImage: "point.3.connected.trianglepath.dotted")
                    Text("・")
                    Text("天秤 \(store.boards.count)台")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(store.palette.accent)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(store.palette.border.opacity(0.8), lineWidth: 1))
            .padding(.horizontal, 22)
            Spacer(minLength: 24)
            Button { withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) { hasStarted = true } } label: {
                HStack {
                    Text("ゲームをスタートする")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(height: 60)
                .background(LinearGradient(colors: [store.palette.accent, store.palette.accent.opacity(0.78)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 19))
                .shadow(color: store.palette.accent.opacity(0.24), radius: 14, y: 7)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 22)
            .padding(.bottom, 24)
        }
    }

    private func playScreen(size: CGSize) -> some View {
        VStack(spacing: 0) {
            header(title: "STAGE \(String(format: "%02d", store.level))", subtitle: "連結された天秤を、ひとつの装置として操作")
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("BALANCE THE SYSTEM")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(1.6)
                        .foregroundStyle(store.palette.accent)
                    Text("装置全体をつり合わせよう")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(store.palette.primaryText)
                }
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(store.isBalanced ? Color.green : Color.orange).frame(width: 7, height: 7)
                    Text(store.isBalanced ? "BALANCED" : "IN MOTION")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(0.7)
                        .foregroundStyle(store.palette.secondaryText)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 12)

            ConnectedBeamCanvas()
                .environmentObject(store)
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 12)

            WeightTrayView()
                .environmentObject(store)
                .frame(height: 76)
                .padding(.horizontal, 14)

            VStack(spacing: 10) {
                if store.solved {
                    Label("連結システム全体がつり合いました", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(store.palette.accent)
                    Button(action: store.nextPuzzle) {
                        HStack {
                            Text("次のステージへ")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 52)
                        .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                } else {
                    Label("下のおもりを天秤へドラッグ", systemImage: "hand.draw")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(store.palette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(store.palette.surface.opacity(0.8), in: Capsule())
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 12)
        }
    }

    private func header(title: String, subtitle: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 23, weight: .black, design: .rounded))
                    .tracking(0.5)
                    .foregroundStyle(store.palette.primaryText)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(store.palette.secondaryText)
            }
            Spacer()
            Image(systemName: "scope")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(store.palette.accent)
                .frame(width: 42, height: 42)
                .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(store.palette.border, lineWidth: 1))
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }
}

private struct WeightTrayView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("WEIGHT TRAY")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(store.palette.accent)
                Text("使うおもり")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(store.palette.secondaryText)
            }
            .frame(width: 68, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(Array(store.availableWeights.enumerated()), id: \.offset) { _, mass in
                        VStack(spacing: 2) {
                            Image(systemName: "scalemass.fill")
                                .font(.system(size: 15, weight: .bold))
                            Text("\(mass) kg")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.20, green: 0.62, blue: 0.98), Color(red: 0.08, green: 0.34, blue: 0.78)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 13)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(.white.opacity(0.55), lineWidth: 1))
                        .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
                        .draggable(String(mass))
                        .accessibilityLabel("\(mass)キログラムのおもり。天秤にドラッグ")
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(store.palette.surface.opacity(0.94), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(store.palette.border, lineWidth: 1))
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
    let halfSpan: Int
    let isEnabled: Bool
    let onDrop: (Int) -> Void
    @GestureState private var dragTranslation: CGFloat = 0
    private var unitWidth: CGFloat { beamWidth / CGFloat(halfSpan * 2) }

    var body: some View {
        let movable = weight.isMovable
        VStack(spacing: 3) {
            Image(systemName: movable ? "arrow.left.and.right" : "lock.fill")
                .font(.system(size: 11, weight: .black))
            Text("\(weight.mass)kg")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(.white)
        .frame(width: 54, height: 45)
        .background(
            LinearGradient(
                colors: movable
                    ? [Color(red: 0.20, green: 0.62, blue: 0.98), Color(red: 0.08, green: 0.34, blue: 0.78)]
                    : [Color(red: 0.98, green: 0.66, blue: 0.22), Color(red: 0.72, green: 0.34, blue: 0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 11)
        )
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(.white.opacity(0.55), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 5, y: 3)
        .padding(8)
        .contentShape(Rectangle())
        .offset(x: CGFloat(weight.position) * unitWidth + dragTranslation, y: -26)
        .highPriorityGesture(
            DragGesture(minimumDistance: 3)
                .updating($dragTranslation) { value, state, _ in
                    guard movable && isEnabled else { return }
                    state = value.translation.width
                }
                .onEnded { value in
                    guard movable && isEnabled else { return }
                    let steps = value.translation.width / unitWidth
                    let snapped = steps >= 0 ? floor(steps + 0.35) : ceil(steps - 0.35)
                    onDrop(weight.position + Int(snapped))
                },
            including: movable && isEnabled ? .all : .none
        )
        .zIndex(movable ? 20 : 0)
        .accessibilityLabel("\(weight.mass)キログラムのおもり")
    }
}

private struct ConnectedBeamCanvas: View {
    @EnvironmentObject private var store: GameStore
    @State private var zoomScale: CGFloat = 1
    private let rowSpacing: CGFloat = 194

    private func beamWidth(for board: BalanceBoard) -> CGFloat {
        CGFloat(board.halfSpan * 2) * 29.5
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: store.physicsSettled || store.solved)) { timeline in
        GeometryReader { geo in
            let layout = makeLayouts()
            let scaledWidth = layout.width * zoomScale
            let scaledHeight = layout.height * zoomScale

            VStack(spacing: 8) {
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        apparatusBackdrop(size: CGSize(width: layout.width, height: layout.height))
                        connectionRopes(layout.nodes)
                        ForEach(layout.nodes) { node in
                            beamNode(node).position(node.center)
                        }
                    }
                    .frame(width: layout.width, height: layout.height, alignment: .topLeading)
                    .scaleEffect(zoomScale, anchor: .topLeading)
                    .frame(width: scaledWidth, height: scaledHeight, alignment: .topLeading)
                }
                .frame(height: max(250, geo.size.height - 74))
                .background(
                    LinearGradient(
                        colors: [store.palette.surface.opacity(0.96), store.palette.canvas.opacity(0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: RoundedRectangle(cornerRadius: 24)
                )
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(store.palette.border, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                HStack(spacing: 12) {
                    Label("糸の接続点", systemImage: "link").foregroundStyle(.orange)
                    Label("移動できるおもり", systemImage: "arrow.left.and.right").foregroundStyle(.blue)
                    Spacer(minLength: 4)
                    Button { zoomScale = max(0.6, zoomScale - 0.1) } label: {
                        Image(systemName: "minus.magnifyingglass").frame(width: 32, height: 30)
                    }
                    Button { zoomScale = min(1.5, zoomScale + 0.1) } label: {
                        Image(systemName: "plus.magnifyingglass").frame(width: 32, height: 30)
                    }
                    Button("戻す") { zoomScale = 1 }
                        .font(.system(size: 11, weight: .bold))
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(store.palette.secondaryText)
                .buttonStyle(.plain)
                .padding(.horizontal, 4)
            }
        }
        .onChange(of: timeline.date) { oldDate, newDate in
            store.advancePhysics(deltaTime: newDate.timeIntervalSince(oldDate))
        }
        }
    }

    private func apparatusBackdrop(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            var grid = Path()
            stride(from: 0.0, through: canvasSize.width, by: 28).forEach { x in
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: canvasSize.height))
            }
            stride(from: 0.0, through: canvasSize.height, by: 28).forEach { y in
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: canvasSize.width, y: y))
            }
            context.stroke(grid, with: .color(store.palette.secondaryText.opacity(0.075)), lineWidth: 0.6)
        }
        .overlay(alignment: .top) {
            LinearGradient(colors: [store.palette.accent.opacity(0.09), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 100)
        }
    }

    /// Ideal, taut, inextensible cords. In this quasi-static puzzle model
    /// the load is stationary, so each hanging cord is vertical. Its upper
    /// endpoint follows the rotated parent eyelet and its lower endpoint is
    /// the child beam's actual suspension pivot.
    private func connectionRopes(_ nodes: [BeamNodeLayout]) -> some View {
        Canvas { context, _ in
            if let root = nodes.first(where: { $0.board.parentID == nil }) {
                let pivot = beamPoint(
                    center: beamAxisCenter(root),
                    supportPosition: root.board.supportPosition,
                    pointPosition: root.board.suspensionPosition,
                    angle: root.board.beamAngle,
                    halfSpan: root.board.halfSpan,
                    beamWidth: beamWidth(for: root.board)
                )
                var ceiling = Path()
                ceiling.move(to: CGPoint(x: pivot.x - 88, y: 22))
                ceiling.addLine(to: CGPoint(x: pivot.x + 88, y: 22))
                context.stroke(
                    ceiling,
                    with: .color(store.palette.secondaryText.opacity(0.62)),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                drawTautCord(from: CGPoint(x: pivot.x, y: 22), to: pivot, in: &context)
            }

            for node in nodes {
                guard let parentID = node.board.parentID,
                      let parent = nodes.first(where: { $0.id == parentID }) else { continue }
                let upperEyelet = beamPoint(
                    center: beamAxisCenter(parent),
                    supportPosition: parent.board.supportPosition,
                    pointPosition: node.board.parentPosition,
                    angle: parent.board.beamAngle,
                    halfSpan: parent.board.halfSpan,
                    beamWidth: beamWidth(for: parent.board)
                )
                let lowerEyelet = beamPoint(
                    center: beamAxisCenter(node),
                    supportPosition: node.board.supportPosition,
                    pointPosition: node.board.suspensionPosition,
                    angle: node.board.beamAngle,
                    halfSpan: node.board.halfSpan,
                    beamWidth: beamWidth(for: node.board)
                )
                drawTautCord(from: upperEyelet, to: lowerEyelet, in: &context)
            }
        }
    }

    private func drawTautCord(from start: CGPoint, to end: CGPoint, in context: inout GraphicsContext) {
        var cord = Path()
        cord.move(to: start)
        cord.addLine(to: end)
        context.stroke(
            cord,
            with: .color(Color(red: 0.38, green: 0.32, blue: 0.24)),
            style: StrokeStyle(lineWidth: 3, lineCap: .round)
        )
        var highlight = Path()
        highlight.move(to: CGPoint(x: start.x - 0.8, y: start.y))
        highlight.addLine(to: CGPoint(x: end.x - 0.8, y: end.y))
        context.stroke(highlight, with: .color(.white.opacity(0.52)), lineWidth: 0.8)

        for point in [start, end] {
            let eyelet = CGRect(x: point.x - 3.5, y: point.y - 3.5, width: 7, height: 7)
            context.fill(Path(ellipseIn: eyelet), with: .color(Color(red: 0.26, green: 0.23, blue: 0.19)))
            context.stroke(Path(ellipseIn: eyelet), with: .color(.white.opacity(0.7)), lineWidth: 0.8)
        }
    }

    /// Place every child from the parent's rotated rope eyelet. The rope
    /// length is fixed; when a parent tilts, the attachment point moves and
    /// the entire child assembly follows it instead of remaining on a row.
    private func makeLayouts() -> (nodes: [BeamNodeLayout], width: CGFloat, height: CGFloat) {
        guard let root = store.rootBoards.first else { return ([], 360, 300) }
        var result: [BeamNodeLayout] = []
        let rootAxis = CGPoint(x: 0, y: 120)
        let ropeLength = rowSpacing

        func place(_ board: BalanceBoard, depth: Int, axisCenter: CGPoint) {
            let nodeCenter = CGPoint(x: axisCenter.x, y: axisCenter.y - 8)
            let node = BeamNodeLayout(board: board, center: nodeCenter, depth: depth)
            result.append(node)

            for child in store.children(of: board) {
                let parentEyelet = beamPoint(
                    center: axisCenter,
                    supportPosition: board.supportPosition,
                    pointPosition: child.parentPosition,
                    angle: board.beamAngle,
                    halfSpan: board.halfSpan,
                    beamWidth: beamWidth(for: board)
                )
                // An ideal inextensible cord keeps its length while the child follows
                // the actual rotated attachment point.
                let childPivot = CGPoint(x: parentEyelet.x, y: parentEyelet.y + ropeLength)
                let childAxis = CGPoint(
                    x: childPivot.x - CGFloat(child.suspensionPosition) * beamWidth(for: child) / CGFloat(child.halfSpan * 2),
                    y: childPivot.y
                )
                place(child, depth: depth + 1, axisCenter: childAxis)
            }
        }

        let rootAxisCenter = CGPoint(
            x: rootAxis.x - CGFloat(root.suspensionPosition) * beamWidth(for: root) / CGFloat(root.halfSpan * 2),
            y: rootAxis.y
        )
        place(root, depth: 0, axisCenter: rootAxisCenter)

        // The generated tree is constrained to two vertical lanes. Keep the
        // drawing surface a fixed width so deeper levels only add scroll height.
        let offsetX: CGFloat = 330
        result = result.map {
            BeamNodeLayout(
                board: $0.board,
                center: CGPoint(x: $0.center.x + offsetX, y: $0.center.y),
                depth: $0.depth
            )
        }
        let maxDepth = result.map(\.depth).max() ?? 0
        return (
            result,
            660,
            max(420, 230 + CGFloat(maxDepth) * ropeLength)
        )
    }

    private func beamAxisCenter(_ node: BeamNodeLayout) -> CGPoint {
        // Compensate for the outer VStack so the calculated axis matches the visible beam.
        CGPoint(x: node.center.x, y: node.center.y + 8)
    }

    private func beamPoint(
        center: CGPoint,
        supportPosition: Int,
        pointPosition: Int,
        angle: Double,
        halfSpan: Int,
        beamWidth: CGFloat
    ) -> CGPoint {
        // The suspension eyelet is the rotation pivot. Eyelet coordinates
        // rotate with the beam and remain the rope's exact endpoints.
        let unit = beamWidth / CGFloat(halfSpan * 2)
        let pivot = CGPoint(
            x: center.x + CGFloat(supportPosition) * unit,
            y: center.y
        )
        let arm = CGFloat(pointPosition - supportPosition) * unit
        let localY: CGFloat = -1
        let radians = CGFloat(angle)
        return CGPoint(
            x: pivot.x + arm * cos(radians) - localY * sin(radians),
            y: pivot.y + arm * sin(radians) + localY * cos(radians)
        )
    }

    private func beamNode(_ node: BeamNodeLayout) -> some View {
        let board = node.board
        let beamWidth = beamWidth(for: board)
        let unitWidth = beamWidth / CGFloat(board.halfSpan * 2)
        return VStack(spacing: 0) {
            HStack(spacing: 7) {
                Text("BALANCE \(board.number)")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(1)
                Text("· \(board.totalMass) kg")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
            }
            .foregroundStyle(store.palette.primaryText)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(store.palette.surface.opacity(0.96), in: Capsule())
            .overlay(Capsule().stroke(store.palette.border, lineWidth: 1))
            .shadow(color: .black.opacity(0.08), radius: 5, y: 2)
            .padding(.bottom, 9)

            ZStack {
                // A metallic beam with a bright upper edge and dark lower edge.
                RoundedRectangle(cornerRadius: 5)
                    .fill(LinearGradient(colors: [Color(white: 0.94), Color(white: 0.62), Color(white: 0.34)], startPoint: .top, endPoint: .bottom))
                    .frame(width: beamWidth, height: 12)
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.9)).frame(height: 2).padding(.horizontal, 5)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.black.opacity(0.3), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 4)

                ForEach(store.children(of: board)) { child in
                    attachmentEyelet
                        .offset(x: CGFloat(child.parentPosition) * unitWidth, y: -1)
                }
                attachmentEyelet
                    .offset(x: CGFloat(board.suspensionPosition) * unitWidth, y: -1)

                // Draw both fixed orange and movable blue weights. Every load
                // included in the moment calculation is visible on the beam.
                ForEach(board.weights) { weight in
                    DraggableWeightMarker(weight: weight, beamWidth: beamWidth, halfSpan: board.halfSpan, isEnabled: !store.solved) { newPosition in
                        store.moveWeight(boardID: board.id, weightID: weight.id, to: newPosition)
                    }
                }
            }
            .frame(width: beamWidth + 28, height: 64)
            .dropDestination(for: String.self) { items, location in
                guard let rawMass = items.first, let mass = Int(rawMass) else { return false }
                let unit = beamWidth / CGFloat(board.halfSpan * 2)
                let rawPosition = (location.x - (beamWidth + 28) / 2) / unit
                let position = min(board.halfSpan - 1, max(-(board.halfSpan - 1), Int(rawPosition.rounded())))
                store.placeWeight(boardID: board.id, mass: mass, at: position)
                return true
            }
            // Rotate around the beam's rope connection; there is no triangular fulcrum.
            .rotationEffect(
                .radians(board.beamAngle),
                anchor: UnitPoint(
                    x: 0.5 + CGFloat(board.suspensionPosition) * unitWidth / (beamWidth + 28),
                    y: 0.5
                )
            )
            .animation(.linear(duration: 1.0 / 60.0), value: board.beamAngle)

            // Suspended beams have no floor stand; the rope eyelet is the rotation pivot.
            Color.clear.frame(height: 4)

            HStack(spacing: 9) {
                Text("左 \(board.leftMoment)")
                Text("右 \(board.rightMoment)")
                Text("張力 \(String(format: "%.1f", board.transmittedTension))kgf")
                Text(
                    board.isBalanced
                        ? "均衡"
                        : (board.transmittedTension <= 0 ? "糸ゆるみ" : "傾き")
                )
                .foregroundStyle(
                    board.isBalanced
                        ? .green
                        : (board.transmittedTension <= 0 ? .red : .orange)
                )
            }
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .foregroundStyle(store.palette.secondaryText)
            .padding(.top, 4)
        }
        .frame(width: beamWidth + 54, height: 142)
    }

    private var attachmentEyelet: some View {
        Circle()
            .fill(LinearGradient(colors: [.white, Color(white: 0.55)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: 12, height: 12)
            .overlay(Circle().stroke(Color(white: 0.25), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
    }
}
