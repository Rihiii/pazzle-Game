import SwiftUI

struct AppRootView: View {
    @State private var selectedTab = "game"
    @StateObject private var store = GameStore()

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { GameView().toolbar(.hidden, for: .navigationBar) }
                .tabItem { Label(AppTab.game.title, systemImage: AppTab.game.symbol) }.tag("game")
            NavigationStack { HintsView().toolbar(.hidden, for: .navigationBar) }
                .tabItem { Label(AppTab.hints.title, systemImage: AppTab.hints.symbol) }.tag("hints")
            NavigationStack { RecordsView().toolbar(.hidden, for: .navigationBar) }
                .tabItem { Label(AppTab.records.title, systemImage: AppTab.records.symbol) }.tag("records")
            NavigationStack { SettingsView().toolbar(.hidden, for: .navigationBar) }
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.symbol) }.tag("settings")
        }
        .environmentObject(store)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(store.palette.canvas.ignoresSafeArea())
        .toolbar(.visible, for: .tabBar)
        .toolbarBackground(store.palette.surface, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .tint(store.palette.accent)
        .preferredColorScheme(store.selectedTheme.colorScheme)
        .animation(.easeInOut(duration: 0.22), value: store.selectedTheme)
    }
}
