import SwiftUI

struct HintsView: View {
    @EnvironmentObject private var store: GameStore
    private let steps = [
        ("01", "糸は荷重を伝える", "下の天秤とおもりの重さは、接続された糸を通じて上の天秤に伝わります。"),
        ("02", "支点からの距離を見る", "モーメントは「質量 × 支点からの距離」です。糸で吊られた下の構造は、その合計質量が接続位置に作用します。"),
        ("03", "全体のつり合いを作る", "青いおもりを動かして、接続されたすべての梁の左右のモーメントを一致させましょう。個別クリアではなく、連結システム全体で判定します。")
    ]

    var body: some View {
        ScreenContainer(title: "ヒント", subtitle: "糸でつながった天秤の考え方") {
            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("このステージの構造", systemImage: "lightbulb.fill")
                        .font(.headline).foregroundStyle(store.palette.accent)
                    Text("\(store.puzzle.topology.title) ・ 天秤 \(store.boards.count)台")
                        .font(.subheadline.bold()).foregroundStyle(store.palette.primaryText)
                    Text(store.puzzle.topology.description)
                        .font(.subheadline).foregroundStyle(store.palette.secondaryText)
                    Text("現在の全体荷重：\(store.rootBoards.first?.totalMass ?? 0) kg")
                        .font(.caption.bold()).foregroundStyle(store.palette.accent)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))

                ForEach(steps.indices, id: \.self) { index in
                    HStack(alignment: .top, spacing: 13) {
                        Text(steps[index].0)
                            .font(.caption.bold()).foregroundStyle(.white)
                            .frame(width: 34, height: 34).background(store.palette.accent, in: Circle())
                        VStack(alignment: .leading, spacing: 6) {
                            Text(steps[index].1).font(.headline).foregroundStyle(store.palette.primaryText)
                            Text(steps[index].2).font(.subheadline).foregroundStyle(store.palette.secondaryText)
                            if store.hintStep > index {
                                Text(hintDetail(for: index))
                                    .font(.subheadline.bold()).foregroundStyle(store.palette.accent).padding(.top, 3)
                            }
                        }
                    }
                    .padding(17).frame(maxWidth: .infinity, alignment: .leading)
                    .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 18))
                }

                Button(action: store.showNextHint) {
                    Label(store.hintStep >= 3 ? "ヒントを確認しました" : "次のヒントを見る",
                          systemImage: store.hintStep >= 3 ? "checkmark" : "arrow.down")
                        .font(.headline).frame(maxWidth: .infinity).frame(height: 52)
                        .foregroundStyle(.white)
                        .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain).disabled(store.hintStep >= 3)
                .opacity(store.hintStep >= 3 ? 0.5 : 1)
            }
        }
    }

    private func hintDetail(for index: Int) -> String {
        switch index {
        case 0: return "糸の張力は、下側に吊られた構造全体の重さに対応します。"
        case 1:
            return store.boards.map { "天秤\($0.number)：左\($0.leftMoment) / 右\($0.rightMoment)" }.joined(separator: "　")
        default:
            return "残りのモーメント差：\(store.boards.reduce(0) { $0 + abs($1.momentDifference) })"
        }
    }
}
