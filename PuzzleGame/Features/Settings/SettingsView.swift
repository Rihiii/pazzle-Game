import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore

    var body: some View {
        ScreenContainer(title: "テーマ設定", subtitle: "アプリ全体の見た目を変更できます") {
            VStack(alignment: .leading, spacing: 16) {
                Text("テーマを選択")
                    .font(.headline)
                    .foregroundStyle(store.palette.primaryText)

                ForEach(PuzzleTheme.allCases) { theme in
                    themeRow(theme)
                }

                Text("選択したテーマは自動的に保存され、次回起動時も引き継がれます。ゲーム画面・ヒント・記録・タブバーに反映されます。")
                    .font(.footnote)
                    .foregroundStyle(store.palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
        }
    }

    private func themeRow(_ theme: PuzzleTheme) -> some View {
        let colors = theme.palette
        let selected = store.selectedTheme == theme

        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                store.selectedTheme = theme
            }
        } label: {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(colors.canvas)
                    .frame(width: 58, height: 58)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(colors.accent)
                            .frame(width: 27, height: 27)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(colors.border, lineWidth: 1))

                VStack(alignment: .leading, spacing: 4) {
                    Text(theme.title)
                        .font(.headline)
                        .foregroundStyle(store.palette.primaryText)
                    Text(theme.subtitle)
                        .font(.caption)
                        .foregroundStyle(store.palette.secondaryText)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(store.palette.accent)
                }
            }
            .padding(14)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(selected ? store.palette.accent : store.palette.border, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
