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
        .tint(GamePalette.orange)
        .toolbarBackground(GamePalette.panel, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .background(GamePalette.background)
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

    private var gamePage: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                objectiveCard
                BeamView(left: game.leftMoment, right: game.rightMoment)
                HStack(spacing: 10) {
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
                        .padding(.vertical, 14)
                        .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(GamePalette.background.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "scale.3d")
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(GamePalette.orange)
                .frame(width: 48, height: 48)
                .background(GamePalette.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(GamePalette.muted)
                Text("天秤のバランス")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("STAGE")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(GamePalette.muted)
                Text(String(format: "%02d", game.stage.number))
                    .font(.system(size: 23, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(GamePalette.orange)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var objectiveCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "scope")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(GamePalette.orange)
            VStack(alignment: .leading, spacing: 4) {
                Text("左右のモーメントをそろえよう")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Text("重さ × 支点からの距離")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("差")
                    .font(.system(size: 10))
                    .foregroundStyle(GamePalette.muted)
                Text("\(game.difference)")
                    .font(.system(size: 22, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(game.difference == 0 ? GamePalette.green : .white)
            }
        }
        .padding(14)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 17))
    }

    private var placementBoard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("重りを置く位置")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(game.selectedWeightID == nil ? "重りを選択してください" : "距離をタップ")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            HStack(alignment: .top, spacing: 9) {
                positionColumn(.left)
                positionColumn(.right)
            }
        }
    }

    private func positionColumn(_ side: BeamSide) -> some View {
        let tint = side == .left ? GamePalette.blue : GamePalette.orange
        return VStack(alignment: .leading, spacing: 7) {
            Text(side.title)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(tint)
            ForEach(game.stage.distances.reversed(), id: \.self) { distance in
                let items = game.placed.filter { $0.side == side && $0.distance == distance }
                Button {
                    game.place(on: side, distance: distance)
                } label: {
                    HStack(spacing: 4) {
                        Text("距離 \(distance)")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(GamePalette.muted)
                        Spacer(minLength: 1)
                        Text(items.isEmpty ? "＋" : items.map { "\($0.weight.mass)" }.joined(separator: " + "))
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 9)
                    .frame(minHeight: 40)
                    .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private var weightShelf: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("残り \(game.remainingWeights.count) 個")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(GamePalette.muted)
            }
            if game.remainingWeights.isEmpty {
                Text("すべて配置しました")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(GamePalette.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                    ForEach(game.remainingWeights) { weight in
                        Button {
                            game.select(weight)
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "scalemass.fill")
                                    .font(.system(size: 17, weight: .semibold))
                                Text("\(weight.mass) kg")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(game.selectedWeightID == weight.id ? GamePalette.background : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                game.selectedWeightID == weight.id ? GamePalette.orange : GamePalette.card,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(13)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 17))
    }

    private var hintsPage: some View {
        let hints = [
            "モーメントは「重さ × 支点からの距離」で求めます。",
            "同じ重さでも、支点から遠い位置ほどモーメントは大きくなります。",
            "左右の合計値を見て、差が小さくなる置き方を探しましょう。",
            "すべての重りを配置し、左右の合計が一致すればクリアです。"
        ]
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageTitle(kicker: "HOW TO SOLVE", title: "ヒント", subtitle: "考え方を順番に確認しよう")
                VStack(alignment: .leading, spacing: 14) {
                    Text("STEP 0\(game.hintStep + 1)")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(GamePalette.orange)
                    Text(hints[game.hintStep])
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                Button {
                    game.hintStep = (game.hintStep + 1) % hints.count
                } label: {
                    Text("次のヒント")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(GamePalette.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(GamePalette.orange, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
            .padding(18)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
        .background(GamePalette.background.ignoresSafeArea())
    }

    private var recordsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                pageTitle(kicker: "YOUR PROGRESS", title: "プレイ記録", subtitle: "これまでの挑戦")
                VStack(spacing: 8) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(GamePalette.orange)
                    Text("BEST STAGE")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(GamePalette.muted)
                    Text(String(format: "%02d", game.bestStage))
                        .font(.system(size: 45, weight: .black, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 19))
                HStack(spacing: 10) {
                    statCard(title: "CURRENT", value: "\(game.stage.number)", caption: "STAGE")
                    statCard(title: "CLEARED", value: "\(game.clearedStages)", caption: "PUZZLES")
                }
            }
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
            .padding(18)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
        .background(GamePalette.background.ignoresSafeArea())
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
    }

    private func statCard(title: String, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(GamePalette.muted)
            Text(value)
                .font(.system(size: 28, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
            Text(caption)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(GamePalette.orange)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 16))
    }
}
