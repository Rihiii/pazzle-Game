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
                    Label("青いおもりを左右にドラッグ", systemImage: "hand.draw")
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
                }
        )
        .zIndex(movable ? 20 : 0)
        .accessibilityLabel("\(weight.mass)キログラムのおもり")
    }
}

private struct ConnectedBeamCanvas: View {
    @EnvironmentObject private var store: GameStore
    @State private var zoomScale: CGFloat = 1
    @State private var ropeMotionStart = Date.timeIntervalSinceReferenceDate
    private let beamWidth: CGFloat = 236
    private let rowSpacing: CGFloat = 194

    var body: some View {
        GeometryReader { geo in
            let layout = makeLayouts()
            let scaledWidth = layout.width * zoomScale
            let scaledHeight = layout.height * zoomScale

            VStack(spacing: 8) {
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        apparatusBackdrop(size: CGSize(width: layout.width, height: layout.height))
                        TimelineView(
                            .animation(
                                minimumInterval: 1.0 / 30.0,
                                paused: Date.timeIntervalSinceReferenceDate - ropeMotionStart > 3.5
                            )
                        ) { timeline in
                            connectionRopes(
                                layout.nodes,
                                time: timeline.date.timeIntervalSinceReferenceDate,
                                motionStart: ropeMotionStart
                            )
                        }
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
                    Label("固定", systemImage: "lock.fill").foregroundStyle(.orange)
                    Label("ドラッグ", systemImage: "arrow.left.and.right").foregroundStyle(.blue)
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
        .onChange(of: store.boards.map(\.momentDifference)) { _, _ in
            // A new drag impulse restarts the rope's damped oscillation.
            ropeMotionStart = Date.timeIntervalSinceReferenceDate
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

    private func connectionRopes(_ nodes: [BeamNodeLayout], time: TimeInterval, motionStart: TimeInterval) -> some View {
        Canvas { context, _ in
            // The uppermost balance hangs from a ceiling rail at its own
            // off-centre eyelet. This is not the triangular fulcrum.
            if let root = nodes.first(where: { $0.board.parentID == nil }) {
                let anchor = beamPoint(
                    center: root.center,
                    supportPosition: root.board.supportPosition,
                    pointPosition: root.board.suspensionPosition,
                    angle: root.board.beamAngle
                )
                var ceiling = Path()
                ceiling.move(to: CGPoint(x: anchor.x - 88, y: 22))
                ceiling.addLine(to: CGPoint(x: anchor.x + 88, y: 22))
                context.stroke(
                    ceiling,
                    with: .color(store.palette.secondaryText.opacity(0.62)),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                var hanger = Path()
                hanger.move(to: CGPoint(x: anchor.x, y: 22))
                hanger.addLine(to: anchor)
                context.stroke(
                    hanger,
                    with: .color(Color(red: 0.48, green: 0.43, blue: 0.34)),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                var hangerHighlight = Path()
                hangerHighlight.move(to: CGPoint(x: anchor.x - 0.8, y: 22))
                hangerHighlight.addLine(to: CGPoint(x: anchor.x - 0.8, y: anchor.y))
                context.stroke(hangerHighlight, with: .color(.white.opacity(0.55)), lineWidth: 0.8)
            }

            // Each inter-beam cord joins beam eyelets, never the triangular
            // support. Small damped movement keeps the cord visually alive.
            for node in nodes {
                guard let parentID = node.board.parentID,
                      let parent = nodes.first(where: { $0.id == parentID }) else { continue }
                let start = beamPoint(
                    center: parent.center,
                    supportPosition: parent.board.supportPosition,
                    pointPosition: node.board.parentPosition,
                    angle: parent.board.beamAngle
                )
                let end = beamPoint(
                    center: node.center,
                    supportPosition: node.board.supportPosition,
                    pointPosition: node.board.suspensionPosition,
                    angle: node.board.beamAngle
                )
                let elapsed = max(0, time - motionStart)
                let damping = exp(-elapsed * 1.65)
                let motionAmplitude = min(
                    2.8,
                    abs(parent.board.beamAngle - node.board.beamAngle) * 7.0
                        + abs(node.board.beamAngle) * 4.0
                )
                let oscillation = sin(elapsed * 5.2 + Double(node.board.number) * 0.73)
                    * motionAmplitude
                    * damping
                    * exp(-Double(node.depth) * 0.18)
                // Higher tension keeps the cord straighter; a lightly loaded
                // cord shows a little more natural catenary sag.
                let tensionSag = max(1.5, 6.0 - node.board.transmittedTension * 0.8)
                let sag = CGFloat(tensionSag + oscillation * 0.45)
                let control = CGPoint(
                    x: (start.x + end.x) / 2 + CGFloat(oscillation) * 1.1,
                    y: (start.y + end.y) / 2 + sag
                )
                var rope = Path()
                rope.move(to: start)
                rope.addQuadCurve(to: end, control: control)
                context.stroke(
                    rope,
                    with: .color(Color(red: 0.42, green: 0.37, blue: 0.29)),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                var highlight = Path()
                highlight.move(to: CGPoint(x: start.x - 0.8, y: start.y))
                highlight.addQuadCurve(
                    to: CGPoint(x: end.x - 0.8, y: end.y),
                    control: CGPoint(x: control.x - 0.8, y: control.y - 0.4)
                )
                context.stroke(highlight, with: .color(.white.opacity(0.48)), lineWidth: 0.8)
            }
        }
    }

    private func makeLayouts() -> (nodes: [BeamNodeLayout], width: CGFloat, height: CGFloat) {
        guard let root = store.rootBoards.first else { return ([], 360, 300) }
        var result: [BeamNodeLayout] = []
        var minX: CGFloat = 0
        var maxX: CGFloat = 0
        var maxDepth = 0

        func place(_ board: BalanceBoard, depth: Int, centerX: CGFloat) {
            maxDepth = max(maxDepth, depth)
            minX = min(minX, centerX)
            maxX = max(maxX, centerX)
            result.append(BeamNodeLayout(board: board, center: CGPoint(x: centerX, y: 112 + CGFloat(depth) * rowSpacing), depth: depth))
            for child in store.children(of: board) {
                // The child's own rope eyelet is aligned directly beneath the
                // exact attachment point on the parent beam: no diagonal shortcut.
                let childX = centerX + CGFloat(child.parentPosition - child.suspensionPosition) * beamWidth / 8
                place(child, depth: depth + 1, centerX: childX)
            }
        }
        place(root, depth: 0, centerX: 0)
        let offset = 190 - minX
        result = result.map { BeamNodeLayout(board: $0.board, center: CGPoint(x: $0.center.x + offset, y: $0.center.y), depth: $0.depth) }
        return (result, max(380, maxX - minX + 380), max(330, 230 + CGFloat(maxDepth) * rowSpacing))
    }

    private func beamPoint(center: CGPoint, supportPosition: Int, pointPosition: Int, angle: Double) -> CGPoint {
        // The fulcrum tip is the rotation pivot. Eyelets sit 6pt above it
        // on the beam centerline, so both coordinates rotate together.
        let pivot = CGPoint(
            x: center.x + CGFloat(supportPosition) * beamWidth / 8,
            y: center.y
        )
        let arm = CGFloat(pointPosition - supportPosition) * beamWidth / 8
        let localY: CGFloat = -6
        let radians = CGFloat(angle)
        return CGPoint(
            x: pivot.x + arm * cos(radians) - localY * sin(radians),
            y: pivot.y + arm * sin(radians) + localY * cos(radians)
        )
    }

    private func beamNode(_ node: BeamNodeLayout) -> some View {
        let board = node.board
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
                        .offset(x: CGFloat(child.parentPosition) * beamWidth / 8, y: -1)
                }
                attachmentEyelet
                    .offset(x: CGFloat(board.suspensionPosition) * beamWidth / 8, y: -1)

                ForEach(board.weights) { weight in
                    DraggableWeightMarker(weight: weight, beamWidth: beamWidth, isEnabled: !store.solved) { newPosition in
                        store.moveWeight(boardID: board.id, weightID: weight.id, to: newPosition)
                    }
                }
            }
            .frame(width: beamWidth + 28, height: 64)
            // Rotate around the actual contact point: the triangle tip
            // touches the underside of the beam at this exact location.
            .rotationEffect(
                .radians(board.beamAngle),
                anchor: UnitPoint(
                    x: 0.5 + CGFloat(board.supportPosition) * beamWidth / 8 / (beamWidth + 28),
                    y: 0.59375
                )
            )
            .animation(.spring(response: 0.42, dampingFraction: 0.76), value: board.momentDifference)

            // Each balance keeps its own fulcrum. The connecting cord is tied to
            // the beam at its specified eyelet, never to this triangular support.
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: 22, y: 28))
                    path.addLine(to: CGPoint(x: -22, y: 28))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(white: 0.86), Color(white: 0.42)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: 0))
                        path.addLine(to: CGPoint(x: 22, y: 28))
                        path.addLine(to: CGPoint(x: -22, y: 28))
                        path.closeSubpath()
                    }.stroke(Color.black.opacity(0.32), lineWidth: 1)
                }
                Circle().fill(Color(white: 0.24)).frame(width: 9, height: 9).offset(y: 1)
            }
            // Lift the triangular fulcrum until its tip physically
            // contacts the beam underside; no visible floating gap.
            .offset(x: CGFloat(board.supportPosition) * beamWidth / 8, y: -26)
            .frame(height: 28)

            HStack(spacing: 9) {
                Text("左 \(board.leftMoment)")
                Text("右 \(board.rightMoment)")
                Text("張力 \(String(format: "%.1f", board.transmittedTension))")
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
