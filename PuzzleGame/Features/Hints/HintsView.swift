import SwiftUI

struct HintsView: View {
    @EnvironmentObject private var store: GameStore
    private let steps = [
        ("01", "天秤ごとに考える", "レベルが上がると天秤が増えます。複数台ある場合も、1台ずつ別々に左右のモーメントを計算します。"),
        ("02", "左右の合計を比べる", "固定おもりも動かせるおもりも、その天秤に乗っているすべてのおもりを合計します。"),
        ("03", "動かせるおもりを調整", "青いおもりを動かし、その天秤の左右のモーメントを同じにしましょう。すべての天秤をクリアするとステージクリアです。")
    ]

    var body: some View {
        ScreenContainer(title: "ヒント", subtitle: "複数の天秤とモーメントの基本") {
            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("このステージのヒント", systemImage: "lightbulb.fill")
                        .font(.headline)
                        .foregroundStyle(store.palette.accent)
                    Text("現在は天秤が\\(store.boards.count)台あります。各天秤を個別につり合わせてください。")
                        .font(.subheadline)
                        .foregroundStyle(store.palette.secondaryText)
                    Text("クリア済み：\\(store.boards.filter(\\.isBalanced).count) / \\(store.boards.count) 台")
                        .font(.caption.bold())
                        .foregroundStyle(store.palette.accent)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))

                ForEach(steps.indices, id: \\.self) { index in
                    HStack(alignment: .top, spacing: 13) {
                        Text(steps[index].0)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(store.palette.accent, in: Circle())
                        VStack(alignment: .leading, spacing: 6) {
                            Text(steps[index].1)
                                .font(.headline)
                                .foregroundStyle(store.palette.primaryText)
                            Text(steps[index].2)
                                .font(.subheadline)
                                .foregroundStyle(store.palette.secondaryText)
                            if store.hintStep > index {
                                Text(hintDetail(for: index))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(store.palette.accent)
                                    .padding(.top, 3)
                            }
                        }
                    }
                    .padding(17)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))
                }

                Button(action: store.showNextHint) {
                    Label(
                        store.hintStep >= 3 ? "ヒントを確認しました" : "次のヒントを見る",
                        systemImage: store.hintStep >= 3 ? "checkmark" : "arrow.down"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .foregroundStyle(.white)
                    .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
                .disabled(store.hintStep >= 3)
                .opacity(store.hintStep >= 3 ? 0.5 : 1)
            }
        }
    }

    private func hintDetail(for index: Int) -> String {
        switch index {
        case 0:
            return "モーメント = 質量 × 支点からの距離"
        case 1:
            return store.boards.map {
                "天秤\\($0.number)：左\\($0.leftMoment) / 右\\($0.rightMoment)"
            }.joined(separator: "　")
        default:
            return store.boards.map {
                "天秤\\($0.number)：差\\(abs($0.momentDifference))"
            }.joined(separator: "　")
        }
    }
}
