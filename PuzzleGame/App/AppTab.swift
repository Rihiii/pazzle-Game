import Foundation

enum AppTab {
    case game
    case hints
    case records
    case settings

    var title: String {
        switch self {
        case .game: return "ゲーム"
        case .hints: return "ヒント"
        case .records: return "記録"
        case .settings: return "設定"
        }
    }

    var symbol: String {
        switch self {
        case .game: return "gamecontroller"
        case .hints: return "lightbulb"
        case .records: return "chart.bar"
        case .settings: return "paintpalette"
        }
    }
}
