import SwiftUI

struct BeamView: View {
    let left: Int
    let right: Int

    private var angle: Double {
        let delta = Double(right - left)
        return max(-8, min(8, delta * 0.1))
    }

    var body: some View {
        VStack(spacing: 7) {
            HStack {
                Image(systemName: "scalemass.fill").foregroundStyle(GamePalette.blue)
                Spacer()
                Image(systemName: "scalemass.fill").foregroundStyle(GamePalette.orange)
            }
            .font(.system(size: 21, weight: .semibold))
            .padding(.horizontal, 25)

            ZStack {
                Capsule()
                    .fill(LinearGradient(colors: [.white.opacity(0.55), .white], startPoint: .top, endPoint: .bottom))
                    .frame(height: 9)
                    .rotationEffect(.degrees(angle))
                    .animation(.spring(response: 0.4, dampingFraction: 0.72), value: angle)
                SupportShape()
                    .fill(GamePalette.orange)
                    .frame(width: 32, height: 28)
                    .offset(y: 17)
            }
            .padding(.horizontal, 10)

            Text("BALANCE")
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .tracking(2)
                .foregroundStyle(GamePalette.muted)
                .padding(.top, 14)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(GamePalette.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct SupportShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

struct MomentCard: View {
    let name: String
    let value: Int
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Circle().fill(tint).frame(width: 7, height: 7)
                Text(name)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(tint)
            }
            Text("\(value)")
                .font(.system(size: 27, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(GamePalette.panel, in: RoundedRectangle(cornerRadius: 15))
    }
}
