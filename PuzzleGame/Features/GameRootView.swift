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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(GamePalette.orange)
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

    // Each tab receives the full height offered by TabView. Scrolling is only
    // enabled when its content is genuinely taller than that viewport.
    private var gamePage: some View {
        FullScreenScroll {
            VStack(spacing: 13) {
                gameHeader
                objectiveCard
                BeamView(left: game.leftMoment, right: game.rightMoment)
                HStack(spacing: 9) {
                    MomentCard(name: "LEFT MOMENT", value: game.leftMoment, tint: GamePalette.blue)
                    MomentCard(name: "RIGHT MOMENT", value: game.rightMoment, tint: GamePalette.orange)
                }
                placementBoard
                weightShelf
                Button(action: game.reset) {
                    Label("配置をリセット", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private var gameHeader: some View {
        HStack(spacing: 11) {
            Image(systemName: "scale.3d")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(GamePalette.orange)
                .frame(width: 45, height: 45)
                .background(GamePalette.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.7)
                    .foregroundStyle(GamePalette.muted)
                Text("天秤のバランス")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer(minLength: 8)
            VStack(spacing: 1) {
                Text("STAGE")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(GamePalette.muted)
                Text(String(format: "%02d", game.stage.number))
                    .font(.system(size: 21, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(GamePalette.orange)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 11))
        }
    }

    private var objectiveCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "scope")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(GamePalette.orange)
            VStack(alignment: .leading, spacing: 3) {
                Text("左右のモーメントをそろえよう")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                Text("重さ × 支点からの距離")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            Spacer(minLength: 6)
            VStack(alignment: .trailing, spacing: 1) {
                Text("差")
                    .font(.system(size: 9))
                    .foregroundStyle(GamePalette.muted)
                Text("\(game.difference)")
                    .font(.system(size: 20, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(game.difference == 0 ? GamePalette.green : .white)
            }
        }
        .padding(12)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private var placementBoard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("重りを置く位置")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(game.selectedWeightID == nil ? "重りを選択" : "距離をタップ")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            HStack(alignment: .top, spacing: 8) {
                positionColumn(.left)
                positionColumn(.right)
            }
        }
    }

    private func positionColumn(_ side: BeamSide) -> some View {
        let tint = side == .left ? GamePalette.blue : GamePalette.orange
        return VStack(alignment: .leading, spacing: 6) {
            Text(side.title)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(tint)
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
                            .minimumScaleFactor(0.65)
                    }
                    .padding(.horizontal, 8)
                    .frame(minHeight: 36)
                    .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(tint.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 14))
    }

    private var weightShelf: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("残り \(game.remainingWeights.count) 個")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            if game.remainingWeights.isEmpty {
                Text("すべて配置しました")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(GamePalette.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 70), spacing: 7)], spacing: 7) {
                    ForEach(game.remainingWeights) { weight in
                        Button {
                            game.select(weight)
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: "scalemass.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                Text("\(weight.mass) kg")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(game.selectedWeightID == weight.id ? GamePalette.background : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                game.selectedWeightID == weight.id ? GamePalette.orange : GamePalette.card,
                                in: RoundedRectangle(cornerRadius: 11)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(11)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private var hintsPage: some View {
        let hints = [
            "モーメントは「重さ × 支点からの距離」で求めます。",
            "同じ重さでも、支点から遠い位置ほどモーメントは大きくなります。",
            "左右の合計値を見て、差が小さくなる置き方を探しましょう。",
            "すべての重りを配置し、左右の合計が一致すればクリアです。"
        ]
        return FullScreenScroll {
            VStack(alignment: .leading, spacing: 16) {
                pageTitle(kicker: "HOW TO SOLVE", title: "ヒント", subtitle: "考え方を順番に確認しよう")
                VStack(alignment: .leading, spacing: 13) {
                    Text("STEP 0\(game.hintStep + 1)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(GamePalette.orange)
                    Text(hints[game.hintStep])
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(19)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                Button {
                    game.hintStep = (game.hintStep + 1) % hints.count
                } label: {
                    Text("次のヒント")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(GamePalette.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(GamePalette.orange, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private var recordsPage: some View {
        FullScreenScroll {
            VStack(alignment: .leading, spacing: 15) {
                pageTitle(kicker: "YOUR PROGRESS", title: "プレイ記録", subtitle: "これまでの挑戦")
                VStack(spacing: 7) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(GamePalette.orange)
                    Text("BEST STAGE")
                        .font(.system(size: 9, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(GamePalette.muted)
                    Text(String(format: "%02d", game.bestStage))
                        .font(.system(size: 43, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                HStack(spacing: 9) {
                    statCard(title: "CURRENT", value: "\(game.stage.number)", caption: "STAGE")
                    statCard(title: "CLEARED", value: "\(game.clearedStages)", caption: "PUZZLES")
                }
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
    }

    private func pageTitle(kicker: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(kicker)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .tracking(1.8)
                .foregroundStyle(GamePalette.orange)
            Text(title)
                .font(.system(size: 29, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(GamePalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func statCard(title: String, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(GamePalette.muted)
            Text(value)
                .font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
            Text(caption)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(GamePalette.orange)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
    }
}

// Each tab owns a scroll viewport. The system tab bar remains native;
// the bottom inset keeps the last controls out of the iOS 26 floating tab bar.
private struct FullScreenScroll<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 15)
                .padding(.top, 10)
                .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .background(GamePalette.background)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // iOS 26 presents the native tab bar as a floating overlay.
            // Reserve its visual footprint so controls cannot sit beneath it.
            if #available(iOS 26.0, *) {
                Color.clear
                    .frame(height: 76)
                    .accessibilityHidden(true)
            }
        }
        .background(GamePalette.background.ignoresSafeArea())
    }
}
