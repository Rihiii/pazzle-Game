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
                subtitle: "ヒント画面"
            )
            .tabItem {
                Label("ヒント", systemImage: "lightbulb.fill")
            }
            .tag(1)

            PlaceholderLayoutScreen(
                symbol: "trophy.fill",
                eyebrow: "YOUR RECORDS",
                title: "プレイ記録",
                subtitle: "プレイ記録画面"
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

// MARK: - Game screen: layout only

private struct GameLayoutScreen: View {
    var body: some View {
        GeometryReader { geometry in
            let availableHeight = geometry.size.height
            let compact = availableHeight < 680

            // Each section receives a deliberate height. No minimum-height
            // Spacer is allowed to push the content outside the safe area.
            let sceneHeight = min(max(availableHeight * 0.255, compact ? 138 : 160), compact ? 172 : 205)
            let headerHeight: CGFloat = 46
            let progressHeight: CGFloat = 24
            let momentHeight: CGFloat = compact ? 56 : 64
            let placementHeight: CGFloat = compact ? 98 : 108
            let trayHeight: CGFloat = compact ? 76 : 84
            let footerHeight: CGFloat = 34

            VStack(spacing: 0) {
                header
                    .frame(height: headerHeight)

                Spacer(minLength: 0)

                stageProgress
                    .frame(height: progressHeight)

                Spacer(minLength: 0)

                balanceScene
                    .frame(height: sceneHeight)

                Spacer(minLength: 0)

                momentPanel
                    .frame(height: momentHeight)

                Spacer(minLength: 0)

                placementPanel(compact: compact)
                    .frame(height: placementHeight)

                Spacer(minLength: 0)

                weightTray(compact: compact)
                    .frame(height: trayHeight)

                Spacer(minLength: 0)

                footerControl
                    .frame(height: footerHeight)
            }
            .padding(.horizontal, 16)
            .padding(.top, compact ? 5 : 8)
            .padding(.bottom, compact ? 4 : 7)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(GamePalette.background)
        }
        // GeometryReader measures the TabView's actual content area.
        // Only the background extends behind the system safe areas.
        .background(GamePalette.background.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(GamePalette.orange.opacity(0.16))
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(GamePalette.orange)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 2) {
                Text("PHYSICS PUZZLE")
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(GamePalette.muted)
                Text("天秤のバランス")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 4)

            VStack(spacing: 1) {
                Text("STAGE")
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(GamePalette.muted)
                Text("01")
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(GamePalette.orange)
            }
            .frame(width: 54, height: 44)
            .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
    }

    private var stageProgress: some View {
        VStack(spacing: 6) {
            HStack {
                Text("PUZZLE 01")
                Spacer()
                Text("BALANCE CHALLENGE")
            }
            .font(.system(size: 8, weight: .heavy, design: .rounded))
            .tracking(1)
            .foregroundStyle(GamePalette.muted)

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
            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [GamePalette.card, GamePalette.panel],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .fill(GamePalette.orange.opacity(0.07))
                    .frame(width: 170, height: 170)
                    .blur(radius: 2)

                VStack(spacing: 0) {
                    HStack {
                        weightIllustration(color: GamePalette.blue, value: "5")
                        Spacer()
                        Text("BALANCE")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(2)
                            .foregroundStyle(GamePalette.muted)
                        Spacer()
                        weightIllustration(color: GamePalette.orange, value: "3")
                    }
                    .padding(.horizontal, 18)

                    Spacer(minLength: 2)

                    ZStack {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.white, Color(red: 0.63, green: 0.70, blue: 0.78)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: proxy.size.width * 0.78, height: 10)
                            .shadow(color: .black.opacity(0.25), radius: 4, y: 3)

                        Circle()
                            .fill(.white.opacity(0.9))
                            .frame(width: 15, height: 15)

                        VStack(spacing: 0) {
                            Spacer().frame(height: 10)
                            TriangleShape()
                                .fill(GamePalette.orange)
                                .frame(width: 48, height: 49)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(GamePalette.orange.opacity(0.85))
                                .frame(width: 72, height: 6)
                                .offset(y: -2)
                        }
                        .offset(y: 23)
                    }

                    Spacer(minLength: 2)

                    Text("左右のバランスをそろえよう")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(GamePalette.muted)
                        .padding(.bottom, 10)
                }
                .padding(.top, 12)
                .padding(.bottom, 2)
            }
            .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .stroke(.white.opacity(0.06), lineWidth: 1)
            }
        }
    }

    private func weightIllustration(color: Color, value: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(color)
            Text("\(value) kg")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: 48)
    }

    private var momentPanel: some View {
        HStack(spacing: 0) {
            momentValue(title: "LEFT MOMENT", value: "15", color: GamePalette.blue)
            divider
            momentValue(title: "RIGHT MOMENT", value: "09", color: GamePalette.orange)
            divider

            VStack(spacing: 3) {
                Text("DIFF")
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(GamePalette.muted)
                Text("06")
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 8)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(width: 1, height: 34)
    }

    private func momentValue(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 7, weight: .heavy, design: .rounded))
                .tracking(0.4)
                .foregroundStyle(GamePalette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(.system(size: 19, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private func placementPanel(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("重りを置く位置")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("PLACEMENT AREA")
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(GamePalette.muted)
            }

            HStack(spacing: 8) {
                placementColumn(side: "LEFT", color: GamePalette.blue)
                placementColumn(side: "RIGHT", color: GamePalette.orange)
            }
        }
        .padding(10)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private func placementColumn(side: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(side)
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(1)
                    .foregroundStyle(color)
            }

            HStack(spacing: 4) {
                ForEach(["3 m", "2 m", "1 m"], id: \.self) { distance in
                    VStack(spacing: 4) {
                        Text(distance)
                            .font(.system(size: 7, weight: .medium, design: .rounded))
                            .foregroundStyle(GamePalette.muted)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(GamePalette.card)
                            .frame(height: 23)
                            .overlay {
                                Image(systemName: "plus")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(color.opacity(0.8))
                            }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(7)
        .frame(maxWidth: .infinity)
        .background(GamePalette.card.opacity(0.62), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func weightTray(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 5 : 7) {
            HStack {
                Text("手元の重り")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text("WEIGHT TRAY")
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(0.9)
                    .foregroundStyle(GamePalette.muted)
            }

            HStack(spacing: 7) {
                weightTile("1", selected: false)
                weightTile("2", selected: true)
                weightTile("3", selected: false)
                weightTile("5", selected: false)
                weightTile("8", selected: false)
            }
        }
        .padding(9)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func weightTile(_ value: String, selected: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 12, weight: .semibold))
            Text("\(value) kg")
                .font(.system(size: 8, weight: .bold, design: .rounded))
        }
        .foregroundStyle(selected ? GamePalette.background : .white)
        .frame(maxWidth: .infinity)
        .frame(height: 39)
        .background(
            selected ? GamePalette.orange : GamePalette.card,
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
    }

    private var footerControl: some View {
        HStack(spacing: 7) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 10, weight: .semibold))
            Text("配置をリセット")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(GamePalette.muted)
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .background(GamePalette.card.opacity(0.8), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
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
            let compact = geometry.size.height < 680

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 11) {
                    Image(systemName: symbol)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(GamePalette.orange)
                        .frame(width: 46, height: 46)
                        .background(GamePalette.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(eyebrow)
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .tracking(1.4)
                            .foregroundStyle(GamePalette.muted)
                        Text(title)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }

                RoundedRectangle(cornerRadius: 21, style: .continuous)
                    .fill(GamePalette.panel)
                    .frame(height: min(geometry.size.height * 0.27, compact ? 170 : 205))
                    .overlay {
                        VStack(spacing: 9) {
                            Image(systemName: symbol)
                                .font(.system(size: 32, weight: .medium))
                                .foregroundStyle(GamePalette.orange)
                            Text(subtitle)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, compact ? 8 : 16)
            .frame(maxWidth: 480, maxHeight: .infinity, alignment: .topLeading)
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
