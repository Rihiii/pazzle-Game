import SwiftUI

struct RecordsView: View {
    @EnvironmentObject private var store: GameStore
    @State private var showingResetAlert = false

    var body: some View {
        ScreenContainer(title:"プレイ記録",subtitle:"これまでの挑戦を振り返ろう") {
            VStack(alignment:.leading,spacing:17) {
                HStack(spacing:12) {
                    stat(title:"クリア数",value:"\(store.totalSolved)",symbol:"checkmark.circle.fill")
                    stat(title:"到達レベル",value:"\(store.bestLevel)",symbol:"flag.fill")
                }
                VStack(alignment:.leading,spacing:13) {
                    HStack {
                        Text("最近のクリア").font(.headline).foregroundStyle(store.palette.primaryText)
                        Spacer()
                        Text("\(store.records.count) 件").font(.caption.bold()).foregroundStyle(store.palette.secondaryText)
                    }
                    if store.records.isEmpty {
                        VStack(spacing:11) {
                            Image(systemName:"chart.bar.xaxis").font(.system(size:34)).foregroundStyle(store.palette.accent.opacity(0.7))
                            Text("まだ記録がありません").font(.headline).foregroundStyle(store.palette.primaryText)
                            Text("ステージをクリアすると、ここに記録されます。")
                                .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(store.palette.secondaryText)
                        }.frame(maxWidth:.infinity).padding(.vertical,28)
                    } else {
                        ForEach(store.records.prefix(20)) { record in
                            HStack(spacing:12) {
                                Image(systemName:"medal.fill").font(.title2).foregroundStyle(.orange).frame(width:38)
                                VStack(alignment:.leading,spacing:4) {
                                    Text("LEVEL \(record.level)").font(.subheadline.bold()).foregroundStyle(store.palette.primaryText)
                                    Text(record.date.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(store.palette.secondaryText)
                                }
                                Spacer()
                                Text("\(record.attempts) 回").font(.caption.bold()).foregroundStyle(store.palette.accent)
                            }.padding(.vertical,7)
                        }
                    }
                }.padding(18).background(store.palette.surface,in:RoundedRectangle(cornerRadius:19))

                Button(role:.destructive) { showingResetAlert = true } label: {
                    Label("記録と進行状況をリセット",systemImage:"arrow.counterclockwise")
                        .font(.subheadline.bold()).frame(maxWidth:.infinity).padding(.vertical,14)
                }.buttonStyle(.plain)
                    .alert("進行状況をリセットしますか？",isPresented:$showingResetAlert) {
                        Button("キャンセル",role:.cancel) {}
                        Button("リセット",role:.destructive) { store.resetProgress() }
                    } message: {
                        Text("クリア記録と現在のレベルがすべて削除されます。この操作は取り消せません。")
                    }
            }
        }
    }

    private func stat(title:String,value:String,symbol:String) -> some View {
        VStack(alignment:.leading,spacing:11) {
            Image(systemName:symbol).font(.title2).foregroundStyle(store.palette.accent)
            Text(value).font(.system(size:30,weight:.bold,design:.rounded)).foregroundStyle(store.palette.primaryText)
            Text(title).font(.caption.bold()).foregroundStyle(store.palette.secondaryText)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(17)
            .background(store.palette.surface,in:RoundedRectangle(cornerRadius:18))
    }
}
