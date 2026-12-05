import SwiftUI

struct HintsView: View {
    var body: some View {
        ScreenContainer(
            title: "ヒント",
            subtitle: "ヒント画面のレイアウト確認"
        ) {
            Text("ヒント機能は、画面の土台を確認したあとに実装します。")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryText)
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}
