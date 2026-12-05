import SwiftUI

// MARK: - Root navigation

struct GameRootView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            GameLayoutScreen()
                .tabItem {
                    Label("ゲーム", systemImage: "gamecontroller.fill")
                }
                .tag(0)

            PlaceholderLayoutScreen(
                symbol: "lightbulb.fill",
                eyebrow: "HOW TO PLAY",
                title: "ヒント",
                subtitle: "ヒント画面のレイアウト"
            )
            .tabItem {
                Label("ヒント", systemImage: "lightbulb.fill")
            }
            .tag(1)

            PlaceholderLayoutScreen(
                symbol: "trophy.fill",
                eyebrow: "YOUR RECORDS",
                title: "プレイ記録",
                subtitle: "記録画面のレイアウト"
            )
            .tabItem {
                Label("記録", systemImage: "trophy.fill")
            }
            .tag(2)
        }
        .tint(GamePalette.orange)
        .toolbarBackground(GamePalette.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .background(GamePalette.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

// MARK: - Game screen layout only

private struct GameLayoutScreen: View {
    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 720

            VStack(spacing: 0) {
                header
                    .padding(.top, compact ? 5 : 9)

                stageProgress
                    .padding(.top, compact ? 12 : 17)

                Spacer(minLength: compact ? 9 : 15)

                balanceScene
                    .frame(height: min(max(geometry.size.height * 0.29, 172), 228))

                Spacer(minLength: compact ? 9 : 15)

                momentPanel

                Spacer(minLength: compact ? 9 : 15)

                placementPanel

                Spacer(minLength: compact ? 9 : 15)

                weightTray

                footerControl
                    .padding(.top, compact ? 10 : 15)
                    .padding(.bottom, compact ? 5 : 9)
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(GamePalette.background)
        }
        .background(GamePalette.background.ignoresSafeArea())
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(GamePalette.orange.opacity(0.16))
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(GamePalette.orange)
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 3) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(GamePalette.muted)
                Text("天秤のバランス")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Spacer(minLength: 8)

            VStack(spacing: 2) {
                Text("STAGE")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(GamePalette.muted)
                Text("01")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(GamePalette.orange)
            }
            .frame(width: 58, height: 48)
            .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var stageProgress: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("PUZZLE 01")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(GamePalette.muted)
                Spacer()
                Text("BALANCE CHALLENGE")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(GamePalette.muted)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(GamePalette.panel)
                    Capsule()
                        .fill(GamePalette.orange)
                        .frame(width: proxy.size.width * 0.18)
                }
            }
            .frame(height: 5)
        }
    }

    private var balanceScene: some View {
        GeometryReader { proxy in
            let beamWidth = proxy.size.width * 0.82

            ZStack {
                RoundedRectangle(cornerRadius: 25, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [GamePalette.card, GamePalette.panel],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .fill(GamePalette.orange.opacity(0.07))
                    .frame(width: 190, height: 190)
                    .blur(radius: 2)
                    .offset(y: -8)

                VStack(spacing: 0) {
                    HStack {
                        weightIllustration(color: GamePalette.blue, value: "5")
                        Spacer()
                        Text("BALANCE")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(2.2)
                            .foregroundStyle(GamePalette.muted)
                        Spacer()
                        weightIllustration(color: GamePalette.orange, value: "3")
                    }
                    .padding(.horizontal, 22)

                    Spacer(minLength: 5)

                    ZStack {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(red: 0.63, green: 0.70, blue: 0.78)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: beamWidth, height: 11)
                            .shadow(color: .black.opacity(0.28), radius: 5, y: 4)

                        Circle()
                            .fill(.white.opacity(0.9))
                            .frame(width: 17, height: 17)
                            .overlay(Circle().stroke(GamePalette.background.opacity(0.35), lineWidth: 2))

                        VStack(spacing: 0) {
                            Spacer().frame(height: 12)
                            TriangleShape()
                                .fill(
                                    LinearGradient(
                                        colors: [GamePalette.orange, Color(red: 0.78, green: 0.27, blue: 0.12)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 55, height: 62)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(GamePalette.orange.opacity(0.85))
                                .frame(width: 82, height: 7)
                                .offset(y: -2)
                        }
                        .offset(y: 28)
                    }

                    Spacer(minLength: 31)

                    Text("左右のバランスをそろえよう")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(GamePalette.muted)
                        .padding(.bottom, 16)
                }
                .padding(.top, 17)
            }
            .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 25, style: .continuous)
                    .stroke(.white.opacity(0.06), lineWidth: 1)
            }
        }
    }

    private func weightIllustration(color: Color, value: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(color)
            Text("\(value) kg")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: 52)
    }

    private var momentPanel: some View {
        HStack(spacing: 0) {
            momentValue(title: "LEFT MOMENT", value: "15", color: GamePalette.blue)

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(width: 1, height: 38)

            momentValue(title: "RIGHT MOMENT", value: "09", color: GamePalette.orange)

            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(width: 1, height: 38)

            VStack(spacing: 4) {
                Text("DIFF")
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(GamePalette.muted)
                Text("06")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 13)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private func momentValue(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 8, weight: .heavy, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(GamePalette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private var placementPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("重りを置く位置")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("PLACEMENT AREA")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(GamePalette.muted)
            }

            HStack(spacing: 9) {
                placementColumn(side: "LEFT", color: GamePalette.blue)
                placementColumn(side: "RIGHT", color: GamePalette.orange)
            }
        }
        .padding(12)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func placementColumn(side: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(side)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(color)
            }

            HStack(spacing: 5) {
                ForEach(["3 m", "2 m", "1 m"], id: \.self) { distance in
                    VStack(spacing: 5) {
                        Text(distance)
                            .font(.system(size: 8, weight: .medium, design: .rounded))
                            .foregroundStyle(GamePalette.muted)
                        RoundedRectangle(cornerRadius: 7)
                            .fill(GamePalette.card)
                            .frame(height: 27)
                            .overlay {
                                Image(systemName: "plus")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(color.opacity(0.8))
                            }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity)
        .background(GamePalette.card.opacity(0.62), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var weightTray: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("WEIGHT TRAY")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(GamePalette.muted)
            }

            HStack(spacing: 8) {
                weightTile("1", selected: false)
                weightTile("2", selected: true)
                weightTile("3", selected: false)
                weightTile("5", selected: false)
                weightTile("8", selected: false)
            }
        }
        .padding(12)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func weightTile(_ value: String, selected: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 14, weight: .semibold))
            Text("\(value) kg")
                .font(.system(size: 9, weight: .bold, design: .rounded))
        }
        .foregroundStyle(selected ? GamePalette.background : .white)
        .frame(maxWidth: .infinity)
        .frame(height: 49)
        .background(
            selected ? GamePalette.orange : GamePalette.card,
            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
        )
    }

    private var footerControl: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 11, weight: .semibold))
            Text("配置をリセット")
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(GamePalette.muted)
        .frame(maxWidth: .infinity)
        .frame(height: 38)
        .background(GamePalette.card.opacity(0.8), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Static secondary tab layouts

private struct PlaceholderLayoutScreen: View {
    let symbol: String
    let eyebrow: String
    let title: String
    let subtitle: String

    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(GamePalette.orange)
                        .frame(width: 48, height: 48)
                        .background(GamePalette.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(eyebrow)
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(GamePalette.muted)
                        Text(title)
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(GamePalette.panel)
                    .frame(height: min(geometry.size.height * 0.28, 210))
                    .overlay {
                        VStack(spacing: 10) {
                            Image(systemName: symbol)
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(GamePalette.orange)
                            Text(subtitle)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .frame(maxWidth: 560, maxHeight: .infinity, alignment: .topLeading)
            .frame(maxWidth: .infinity)
            .background(GamePalette.background)
        }
        .background(GamePalette.background.ignoresSafeArea())
    }
}

private struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
