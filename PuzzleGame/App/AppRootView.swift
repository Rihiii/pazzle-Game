import SwiftUI
import UIKit

struct AppRootView: View {
    var body: some View {
        NativeTabBarController()
            .preferredColorScheme(.light)
    }
}

/// UIKit owns the actual tab bar. Each tab hosts its existing SwiftUI screen.
private struct NativeTabBarController: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UITabBarController {
        let tabBarController = UITabBarController()

        let gameController = UIHostingController(rootView: GameView())
        gameController.tabBarItem = UITabBarItem(
            title: AppTab.game.title,
            image: UIImage(systemName: AppTab.game.symbol),
            selectedImage: nil
        )

        let hintsController = UIHostingController(rootView: HintsView())
        hintsController.tabBarItem = UITabBarItem(
            title: AppTab.hints.title,
            image: UIImage(systemName: AppTab.hints.symbol),
            selectedImage: nil
        )

        let recordsController = UIHostingController(rootView: RecordsView())
        recordsController.tabBarItem = UITabBarItem(
            title: AppTab.records.title,
            image: UIImage(systemName: AppTab.records.symbol),
            selectedImage: nil
        )

        tabBarController.setViewControllers(
            [gameController, hintsController, recordsController],
            animated: false
        )

        // Keep UIKit's native tab bar appearance and safe-area behavior.
        // Do not install a custom UITabBarAppearance or overlay another bar.
        tabBarController.tabBar.tintColor = UIColor(AppTheme.accent)
        tabBarController.view.backgroundColor = UIColor(AppTheme.canvas)

        return tabBarController
    }

    func updateUIViewController(
        _ uiViewController: UITabBarController,
        context: Context
    ) {
        // The hosted screens are stable; UIKit retains the selected tab.
    }
}
