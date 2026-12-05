import SwiftUI

/// A clean viewport-only root.
///
/// This view intentionally contains no game views, game state, navigation,
/// scoring, puzzle data, or gameplay controls. It establishes the app's
/// available SwiftUI content region while allowing only the background
/// to extend behind the system safe areas.
struct ScreenViewportRootView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 0.035, green: 0.045, blue: 0.055)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Rectangle()
                        .fill(Color.orange.opacity(0.9))
                        .frame(height: 1)

                    Spacer(minLength: 0)

                    VStack(spacing: 8) {
                        Text("SCREEN VIEWPORT")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .tracking(1.8)
                            .foregroundStyle(.white.opacity(0.55))

                        Text("\(Int(geometry.size.width.rounded())) × \(Int(geometry.size.height.rounded()))")
                            .font(.system(size: 17, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.9))
                    }

                    Spacer(minLength: 0)

                    Rectangle()
                        .fill(Color.orange.opacity(0.9))
                        .frame(height: 1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(red: 0.035, green: 0.045, blue: 0.055).ignoresSafeArea())
    }
}
