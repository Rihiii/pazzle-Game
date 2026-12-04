import SwiftUI

@main
struct PhysicsPuzzleApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
        }
    }
}
