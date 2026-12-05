import SwiftUI

struct AppRootView: View {
    var body: some View {
        ZStack {
            AppTheme.canvas
                .ignoresSafeArea()

            TabView {
                GameView()
                    .tabItem {
                        Label(AppTab.game.title, systemImage: AppTab.game.symbol)
                    }

                HintsView()
                    .tabItem {
                        Label(AppTab.hints.title, systemImage: AppTab.hints.symbol)
                    }

                RecordsView()
                    .tabItem {
                        Label(AppTab.records.title, systemImage: AppTab.records.symbol)
                    }
            }
            .tint(AppTheme.accent)
        }
        .preferredColorScheme(.light)
    }
}
