import SwiftUI

struct GameRootView: View {
    @StateObject private var game = PuzzleGameState()
    @State private var tab = 0
    @State private var showingClear = false

    var body: some View {
        TabView(selection: $tab) {
            gamePage
                .tabItem { Label("ゲーム", systemImage: "gamecontroller.fill") }
                .tag(0)
            hintsPage
                .tabItem { Label("ヒント", systemImage: "lightbulb.fill") }
                .tag(1)
            recordsPage
                .tabItem { Label("記録", systemImage: "trophy.fill") }
                .tag(2)
        }
        // Keep the native tab container expanded to the full available window.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(GamePalette.orange)
        // Make the native tab bar's background continuous through the home-indicator area.
        .toolbarBackground(GamePalette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .background(GamePalette.background.ignoresSafeArea())
        .onChange(of: game.isComplete) { _, complete in
            if complete { showingClear = true }
        }
        .alert("ステージクリア！", isPresented: $showingClear) {
            Button("次のステージへ") {
                game.advance()
                tab = 0
            }
            Button("閉じる", role: .cancel) { }
        } message: {
            Text("左右のモーメントが一致しました。")
        }
    }

    // The game screen is rebuilt as one compact, responsive composition.
    // It scrolls only when a later stage genuinely exceeds the available height.
    private var gamePage: some View {
        FullScreenScroll { viewport in
            VStack(spacing: viewport < 700 ? 7 : 9) {
                gameHeader
                BeamView(left: game.leftMoment, right: game.rightMoment)
                    .frame(maxWidth: .infinity)
                balanceSummary
                placementBoard
                weightShelf
                resetControl
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private var gameHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "scale.3d")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(GamePalette.orange)
                .frame(width: 40, height: 40)
                .background(GamePalette.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(GamePalette.muted)
                Text("天秤のバランス")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 6)
            VStack(spacing: 0) {
                Text("STAGE")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(GamePalette.muted)
                Text(String(format: "%02d", game.stage.number))
                    .font(.system(size: 20, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(GamePalette.orange)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private var balanceSummary: some View {
        HStack(spacing: 8) {
            Label("重さ × 距離", systemImage: "scope")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(GamePalette.muted)
            Spacer(minLength: 2)
            momentValue(title: "LEFT", value: game.leftMoment, tint: GamePalette.blue)
            Text("·")
                .foregroundStyle(GamePalette.muted)
            momentValue(title: "RIGHT", value: game.rightMoment, tint: GamePalette.orange)
            Text("差")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(GamePalette.muted)
            Text("\(game.difference)")
                .font(.system(size: 15, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(game.difference == 0 ? GamePalette.green : .white)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 13))
    }

    private func momentValue(title: String, value: Int, tint: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(tint).frame(width: 6, height: 6)
            Text("\(value)")
                .font(.system(size: 14, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value)")
    }

    private var placementBoard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("重りを置く位置")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(game.selectedWeightID == nil ? "重りを選んでから位置をタップ" : "左右どちらかの距離をタップ")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            HStack(alignment: .top, spacing: 7) {
                positionColumn(.left)
                positionColumn(.right)
            }
        }
    }

    private func positionColumn(_ side: BeamSide) -> some View {
        let tint = side == .left ? GamePalette.blue : GamePalette.orange
        return VStack(alignment: .leading, spacing: 4) {
            Text(side.title)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1)
                .foregroundStyle(tint)
                .padding(.horizontal, 2)
            ForEach(game.stage.distances.reversed(), id: \.self) { distance in
                let items = game.placed.filter { $0.side == side && $0.distance == distance }
                Button {
                    game.place(on: side, distance: distance)
                } label: {
                    HStack(spacing: 3) {
                        Text("距離 \(distance)")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(GamePalette.muted)
                        Spacer(minLength: 1)
                        Text(items.isEmpty ? "＋" : items.map { "\($0.weight.mass)" }.joined(separator: " + "))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 30)
                    .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(tint.opacity(0.28), lineWidth: 1))
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(side.title), 距離 \(distance), \(items.map { "\($0.weight.mass) kg" }.joined(separator: ", "))")
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var weightShelf: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("残り \(game.remainingWeights.count) 個")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            if game.remainingWeights.isEmpty {
                Label("すべて配置しました", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(GamePalette.green)
                    .frame(maxWidth: .infinity, minHeight: 48)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 7) {
                        ForEach(game.remainingWeights) { weight in
                            let selected = game.selectedWeightID == weight.id
                            Button {
                                game.select(weight)
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: "scalemass.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("\(weight.mass) kg")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(selected ? GamePalette.background : .white)
                                .frame(width: 62, height: 48)
                                .background(
                                    selected ? GamePalette.orange : GamePalette.card,
                                    in: RoundedRectangle(cornerRadius: 10)
                                )
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? GamePalette.orange : GamePalette.muted.opacity(0.14), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(weight.mass)キログラムの重り\(selected ? "選択中" : "")")
                        }
                    }
                    .padding(.vertical, 1)
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(9)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 13))
    }

    private var resetControl: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                game.reset()
            }
        } label: {
            Label("配置をリセット", systemImage: "arrow.counterclockwise")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(GamePalette.muted)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private var hintsPage: some View {
        let hints = [
            "モーメントは「重さ × 支点からの距離」で求めます。",
            "同じ重さでも、支点から遠い位置ほどモーメントは大きくなります。",
            "左右の合計値を見て、差が小さくなる置き方を探しましょう。",
            "すべての重りを配置し、左右の合計が一致すればクリアです。"
        ]
        return FullScreenScroll { _ in
            VStack(alignment: .leading, spacing: 14) {
                pageTitle(kicker: "HOW TO SOLVE", title: "ヒント", subtitle: "考え方を順番に確認しよう")
                VStack(alignment: .leading, spacing: 11) {
                    Text("STEP 0\(game.hintStep + 1)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(GamePalette.orange)
                    Text(hints[game.hintStep])
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(17)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 17))
                Button {
                    game.hintStep = (game.hintStep + 1) % hints.count
                } label: {
                    Label("次のヒント", systemImage: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(GamePalette.background)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(GamePalette.orange, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private var recordsPage: some View {
        FullScreenScroll { _ in
            VStack(alignment: .leading, spacing: 12) {
                pageTitle(kicker: "YOUR PROGRESS", title: "プレイ記録", subtitle: "これまでの挑戦")
                HStack(spacing: 9) {
                    recordCard(title: "CURRENT", value: String(format: "%02d", game.stage.number), caption: "STAGE", symbol: "flag.fill", tint: GamePalette.blue)
                    recordCard(title: "CLEARED", value: "\(game.clearedStages)", caption: "PUZZLES", symbol: "checkmark.seal.fill", tint: GamePalette.green)
                }
                HStack(spacing: 11) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(GamePalette.orange)
                        .frame(width: 48, height: 48)
                        .background(GamePalette.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("BEST STAGE")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(1.3)
                            .foregroundStyle(GamePalette.muted)
                        Text(String(format: "%02d", game.bestStage))
                            .font(.system(size: 30, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                    Spacer()
                }
                .padding(14)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private func recordCard(title: String, value: String, caption: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .foregroundStyle(GamePalette.muted)
            }
            Text(value)
                .font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
            Text(caption)
                .font(.system(size: 8, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
        .padding(12)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 14))
    }

    private func pageTitle(kicker: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(kicker)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(1.7)
                .foregroundStyle(GamePalette.orange)
            Text(title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(GamePalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// A single viewport owner is shared by all tabs. Geometry is measured from
// the actual safe-area viewport; no guessed tab-bar spacer or screen-height offset.
private struct FullScreenScroll<Content: View>: View {
    let content: (CGFloat) -> Content

    init(@ViewBuilder content: @escaping (CGFloat) -> Content) {
        self.content = content
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                content(geometry.size.height)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 14)
                    // The scroll view already begins at the safe-area boundary.
                    // Avoid adding a second artificial gap above the header or below content.
                    .padding(.top, 0)
                    .padding(.bottom, 0)
                    .frame(minHeight: geometry.size.height, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .background(GamePalette.background)
        }
        .background(GamePalette.background.ignoresSafeArea())
    }
}
