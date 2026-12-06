import SwiftUI

struct HintsView: View {
    @EnvironmentObject private var store: GameStore
    private let steps = [
        ("01","モーメントを考える","重さ × 支点からの距離で、回転させる力の大きさが決まります。"),
        ("02","左側の数値を計算","左側のおもりの重さと距離を掛け算して、基準の値を出します。"),
        ("03","右側も同じ値にする","右側も「重さ × 距離」が左側と同じなら、天秤は水平につり合います。")
    ]

    var body: some View {
        ScreenContainer(title:"ヒント",subtitle:"解き方のヒントと物理の基本") {
            VStack(alignment:.leading,spacing:15) {
                VStack(alignment:.leading,spacing:8) {
                    Label("このステージのヒント",systemImage:"lightbulb.fill").font(.headline).foregroundStyle(store.palette.accent)
                    Text("ヒントは順番に確認できます。考え方から理解していきましょう。")
                        .font(.subheadline).foregroundStyle(store.palette.secondaryText)
                }.padding(18).frame(maxWidth:.infinity,alignment:.leading)
                    .background(store.palette.surface,in:RoundedRectangle(cornerRadius:18))

                ForEach(steps.indices,id:\.self) { index in
                    HStack(alignment:.top,spacing:13) {
                        Text(steps[index].0).font(.caption.bold()).foregroundStyle(.white)
                            .frame(width:34,height:34).background(store.palette.accent,in:Circle())
                        VStack(alignment:.leading,spacing:6) {
                            Text(steps[index].1).font(.headline).foregroundStyle(store.palette.primaryText)
                            Text(steps[index].2).font(.subheadline).foregroundStyle(store.palette.secondaryText)
                            if store.hintStep > index {
                                Text(index == 1 ? "\(store.puzzle.fixedMass) × \(store.puzzle.fixedDistance) = \(store.puzzle.targetMoment)" :
                                     index == 2 ? "右側も同じ値になる組み合わせを探そう。" : "まずは左側のおもりに注目！")
                                    .font(.subheadline.bold()).foregroundStyle(store.palette.accent).padding(.top,3)
                            }
                        }
                    }.padding(17).frame(maxWidth:.infinity,alignment:.leading)
                        .background(store.palette.surface,in:RoundedRectangle(cornerRadius:18))
                }

                Button(action:store.showNextHint) {
                    Label(store.hintStep >= 3 ? "ヒントを確認しました" : "次のヒントを見る",
                          systemImage:store.hintStep >= 3 ? "checkmark" : "arrow.down")
                        .font(.headline).frame(maxWidth:.infinity).frame(height:52)
                        .foregroundStyle(.white).background(store.palette.accent,in:RoundedRectangle(cornerRadius:15))
                }.buttonStyle(.plain).disabled(store.hintStep >= 3).opacity(store.hintStep >= 3 ? 0.5 : 1)
            }
        }
    }
}
