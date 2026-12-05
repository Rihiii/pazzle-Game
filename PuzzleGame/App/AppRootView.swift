import SwiftUI

struct AppRootView: View {
    @State private var selectedTab = "game"

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                GameView()
            }
            .tabItem {
                Label(AppTab.game.title, systemImage: AppTab.game.symbol)
            }
            .tag("game")

            NavigationStack {
                HintsView()
            }
            .tabItem {
                Label(AppTab.hints.title, systemImage: AppTab.hints.symbol)
            }
            .tag("hints")

            NavigationStack {
                RecordsView()
            }
            .tabItem {
                Label(AppTab.records.title, systemImage: AppTab.records.symbol)
            }
            .tag("records")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.canvas.ignoresSafeArea())
        .toolbar(.visible, for: .tabBar)
        .tint(AppTheme.accent)
        .preferredColorScheme(.light)
    }
}
