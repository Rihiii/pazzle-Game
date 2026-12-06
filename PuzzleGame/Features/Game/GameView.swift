import SwiftUI

struct GameView: View {
    @EnvironmentObject private var store: GameStore
    @State private var hasStarted = false

    var body: some View {
        ScreenContainer(
            title: hasStarted ? "LEVEL \(store.level)" : "Physics Puzzle",
            subtitle: hasStarted ? "このレベルの天秤をつり合わせよう" : "つり合いの法則を見つけよう"
        ) {
            if hasStarted {
                VStack(alignment: .leading, spacing: 16) {
                    levelCard
                    missionCard
                    balanceCard
                    choicesCard
                    actionArea
                }
            } else {
                startScreen
            }
        }
    }

    private var startScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: "scale.3d")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(store.palette.accent)
                Text("次の挑戦を始めよう")
                    .font(.title2.bold())
                    .foregroundStyle(store.palette.primaryText)
                Text("重さと距離の関係を考えて、天秤を水平にしよう。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            VStack(alignment: .leading, spacing: 8) {
                Text("CURRENT LEVEL")
                    .font(.caption.bold())
                    .tracking(1.4)
                    .foregroundStyle(store.palette.secondaryText)
                Text("LEVEL \(store.level)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(store.palette.primaryText)
                Text("前回の続きからプレイできます。")
                    .font(.subheadline)
                    .foregroundStyle(store.palette.secondaryText)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 22))

            Button {
                hasStarted = true
            } label: {
                HStack(spacing: 10) {
                    Text("ゲームをスタートする")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .foregroundStyle(.white)
                .background(store.palette.accent, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private var levelCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("CURRENT LEVEL").font(.caption.bold()).tracking(1.3).foregroundStyle(store.palette.secondaryText)
                Text(String(format: "%02d", store.level)).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(store.palette.primaryText)
            }
            Spacer()
            Label("挑戦中", systemImage: "flag.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(store.palette.accent)
                .padding(.horizontal, 13).padding(.vertical, 9)
                .background(store.palette.accent.opacity(0.1), in: Capsule())
        }
        .padding(18).background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var missionCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("MISSION").font(.caption.bold()).tracking(1.2).foregroundStyle(store.palette.accent)
            Text("右側におもりを置いて、天秤を水平にしよう。").font(.headline).foregroundStyle(store.palette.primaryText)
            Text("重さと支点からの距離を選んでください。").font(.subheadline).foregroundStyle(store.palette.secondaryText)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(store.palette.surface, in: RoundedRectangle(cornerRadius: 19))
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("BALANCE").font(.caption.bold()).tracking(1.2).foregroundStyle(store.palette.secondaryText)
                Spacer()
                Text("左：固定 / 右：あなた").font(.caption).foregroundStyle(store.palette.secondaryText)
            }
            GeometryReader { geo in
                let center = geo.size.width / 2
                let unit = geo.size.width * 0.075
                ZStack {
                    Path { p in p.move(to: CGPoint(x: 12,y:112)); p.addLine(to: CGPoint(x:geo.size.width-12,y:112)) }
                        .stroke(store.palette.border, style: StrokeStyle(lineWidth: 2, dash: [5,4]))
                    RoundedRectangle(cornerRadius: 5).fill(store.palette.accent)
                        .frame(width: geo.size.width-30, height: 9).position(x:center,y:112)
                    Path { p in
                        p.move(to: CGPoint(x:center,y:119))
                        p.addLine(to: CGPoint(x:center-25,y:165))
                        p.addLine(to: CGPoint(x:center+25,y:165))
                        p.closeSubpath()
                    }.fill(store.palette.accent.opacity(0.85))
                    weight(store.puzzle.fixedMass, color: .orange)
                        .position(x:center-CGFloat(store.puzzle.fixedDistance)*unit,y:65)
                    if let mass = store.selectedMass, let distance = store.selectedDistance {
                        weight(mass, color: store.solved ? store.palette.accent : .blue)
                            .position(x:center+CGFloat(distance)*unit,y:65)
                    } else {
                        Circle().stroke(store.palette.border, style: StrokeStyle(lineWidth:2,dash:[4,3]))
                            .frame(width:38,height:38).position(x:center+unit*2,y:65)
                    }
                    Text("支点").font(.caption2).foregroundStyle(store.palette.secondaryText).position(x:center,y:181)
                    Text("距離 \(store.puzzle.fixedDistance)").font(.caption2).foregroundStyle(store.palette.secondaryText)
                        .position(x:center-CGFloat(store.puzzle.fixedDistance)*unit,y:22)
                    if let d = store.selectedDistance {
                        Text("距離 \(d)").font(.caption2).foregroundStyle(store.palette.secondaryText)
                            .position(x:center+CGFloat(d)*unit,y:22)
                    }
                }
            }
            .frame(height: 195)
            HStack {
                Label("\(store.puzzle.fixedMass) kg", systemImage:"scalemass").foregroundStyle(.orange)
                Spacer()
                Text("モーメント = 重さ × 距離").font(.caption).foregroundStyle(store.palette.secondaryText)
            }.font(.subheadline.weight(.semibold))
        }
        .padding(18).background(store.palette.surface, in: RoundedRectangle(cornerRadius:19))
    }

    private func weight(_ mass: Int, color: Color) -> some View {
        VStack(spacing:3) {
            Image(systemName:"scalemass.fill").font(.system(size:24,weight:.semibold))
            Text("\(mass)").font(.caption.bold())
        }
        .foregroundStyle(color).frame(width:44,height:48)
        .background(color.opacity(0.12),in:RoundedRectangle(cornerRadius:11))
    }

    private var choicesCard: some View {
        VStack(alignment:.leading,spacing:13) {
            Text("① おもりの重さを選ぶ").font(.subheadline.bold()).foregroundStyle(store.palette.primaryText)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:8) {
                ForEach(store.puzzle.choices,id:\.self) { value in
                    choice("\(value) kg", selected:store.selectedMass == value) { store.chooseMass(value) }
                }
            }
            Text("② 支点からの距離を選ぶ").font(.subheadline.bold()).foregroundStyle(store.palette.primaryText).padding(.top,3)
            HStack(spacing:7) {
                ForEach(1...5,id:\.self) { value in
                    choice("\(value)",selected:store.selectedDistance == value) { store.chooseDistance(value) }
                }
            }
        }
        .padding(18).background(store.palette.surface,in:RoundedRectangle(cornerRadius:19))
    }

    private func choice(_ title:String, selected:Bool, action:@escaping()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.subheadline.bold()).foregroundStyle(selected ? .white : store.palette.primaryText)
                .frame(maxWidth:.infinity).frame(height:43)
                .background(selected ? store.palette.accent : store.palette.canvas,in:RoundedRectangle(cornerRadius:11))
                .overlay(RoundedRectangle(cornerRadius:11).stroke(selected ? store.palette.accent : store.palette.border,lineWidth:1))
        }.buttonStyle(.plain).disabled(store.solved)
    }

    private var actionArea: some View {
        VStack(spacing:10) {
            if store.solved {
                Label("正解！天秤がつり合いました",systemImage:"checkmark.seal.fill")
                    .font(.headline).foregroundStyle(store.palette.accent)
                Button(action:store.nextPuzzle) {
                    Label("次のステージへ",systemImage:"arrow.right").font(.headline)
                        .frame(maxWidth:.infinity).frame(height:54).foregroundStyle(.white)
                        .background(store.palette.accent,in:RoundedRectangle(cornerRadius:15))
                }.buttonStyle(.plain)
            } else {
                Button(action:store.checkAnswer) {
                    Text("答え合わせ").font(.headline).frame(maxWidth:.infinity).frame(height:54)
                        .foregroundStyle(.white).background(store.palette.accent,in:RoundedRectangle(cornerRadius:15))
                }.buttonStyle(.plain)
                    .disabled(store.selectedMass == nil || store.selectedDistance == nil)
                    .opacity(store.selectedMass == nil || store.selectedDistance == nil ? 0.45 : 1)
                if store.attempts > 0 {
                    Text("もう一度考えてみよう（\(store.attempts)回目）").font(.caption).foregroundStyle(store.palette.secondaryText)
                }
            }
        }.padding(.bottom,8)
    }
}
