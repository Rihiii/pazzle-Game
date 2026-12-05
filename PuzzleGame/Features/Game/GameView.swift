import SwiftUI

struct GameView: View {
    var body: some View {
        ScreenContainer(
            title: "Physics Puzzle",
            subtitle: "画面レイアウトの基礎確認"
        ) {
            VStack(alignment: .leading, spacing: 16) {
                layoutCard(
                    label: "HEADER AREA",
                    detail: "タイトルと説明",
                    symbol: "rectangle.topthird.inset.filled"
                )

                layoutCard(
                    label: "MAIN CONTENT",
                    detail: "この領域にパズル盤面を実装します",
                    symbol: "square.grid.3x3"
                )
                .frame(minHeight: 250)

                layoutCard(
                    label: "ACTION AREA",
                    detail: "操作ボタンなどを配置する領域",
                    symbol: "hand.tap"
                )
            }
        }
    }

    private func layoutCard(label: String, detail: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(AppTheme.accent)
                .frame(width: 34)

            VStack(alignment: .leading, spacing: 7) {
                Text(label)
                    .font(.caption.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(AppTheme.accent)

                Text(detail)
                    .font(.body)
                    .foregroundStyle(AppTheme.primaryText)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        }
    }
}
