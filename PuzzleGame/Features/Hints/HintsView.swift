import SwiftUI

struct HintsView: View {
    @EnvironmentObject private var store: GameStore
    private let steps = [
        ("01", "モーメントを考える", "おもりの重さ × 支点からの距離で、天秤を回転させる力が決まります。"),
        ("02", "左右の合計を比べる", "固定おもりも動かせるおもりも、すべてのモーメントを左右別に合計します。"),
        ("03", "動かせるおもりを調整", "左右の合計が同じになる位置まで、青いおもりをスライドさせましょう。")
    ]

    var body: some View {
        ScreenContainer(title: "ヒント", subtitle: "天秤の物理とモーメントの基本") {
            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("このステージのヒント", systemImage: "lightbulb.fill")
                        .font(.headline)
                        .foregroundStyle(store.palette.accent)
                    Text("固定されたおもりも含め、左右すべてのおもりの回転させる力を計算します。")
                        .font(.subheadline)
                        .foregroundStyle(store.palette.secondaryText)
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
            return "モーメント = 質量 × 距離（このゲームでは kg・目盛で表示）"
        case 1:
            return "左：\\(store.leftMoment) ／ 右：\\(store.rightMoment)"
        default:
            return "左右の差：\\(abs(store.momentDifference))。差が0になるとクリア！"
        }
    }
}
