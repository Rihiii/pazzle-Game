import SwiftUI

struct RecordsView: View {
    var body: some View {
        ScreenContainer(
            title: "記録",
            subtitle: "プレイ記録画面のレイアウト確認"
        ) {
            Text("記録機能は、画面の土台を確認したあとに実装します。")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}
