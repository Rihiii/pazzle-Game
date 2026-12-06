import SwiftUI

enum PuzzleTheme: String, CaseIterable, Identifiable {
    case forest
    case midnight
    case ocean
    case sakura

    var id: String { rawValue }

    var title: String {
        switch self {
        case .forest: return "フォレスト"
        case .midnight: return "ミッドナイト"
        case .ocean: return "オーシャン"
        case .sakura: return "サクラ"
        }
    }

    var subtitle: String {
        switch self {
        case .forest: return "落ち着いたグリーン"
        case .midnight: return "深みのあるダーク"
        case .ocean: return "爽やかなブルー"
        case .sakura: return "やわらかなピンク"
        }
    }

    var colorScheme: ColorScheme {
        self == .midnight ? .dark : .light
    }

    var palette: AppThemePalette {
        switch self {
        case .forest:
            return AppThemePalette(
                canvas: Color(red: 0.96, green: 0.97, blue: 0.95),
                surface: .white,
                primaryText: Color(red: 0.10, green: 0.15, blue: 0.13),
                secondaryText: Color(red: 0.42, green: 0.48, blue: 0.44),
                accent: Color(red: 0.12, green: 0.43, blue: 0.31),
                border: Color(red: 0.87, green: 0.90, blue: 0.87)
            )
        case .midnight:
            return AppThemePalette(
                canvas: Color(red: 0.07, green: 0.08, blue: 0.10),
                surface: Color(red: 0.13, green: 0.15, blue: 0.18),
                primaryText: Color(red: 0.94, green: 0.95, blue: 0.97),
                secondaryText: Color(red: 0.64, green: 0.68, blue: 0.73),
                accent: Color(red: 0.36, green: 0.72, blue: 0.60),
                border: Color(red: 0.25, green: 0.28, blue: 0.32)
            )
        case .ocean:
            return AppThemePalette(
                canvas: Color(red: 0.93, green: 0.97, blue: 0.99),
                surface: .white,
                primaryText: Color(red: 0.08, green: 0.17, blue: 0.24),
                secondaryText: Color(red: 0.38, green: 0.49, blue: 0.57),
                accent: Color(red: 0.10, green: 0.43, blue: 0.70),
                border: Color(red: 0.82, green: 0.89, blue: 0.94)
            )
        case .sakura:
            return AppThemePalette(
                canvas: Color(red: 1.00, green: 0.95, blue: 0.96),
                surface: .white,
                primaryText: Color(red: 0.25, green: 0.13, blue: 0.18),
                secondaryText: Color(red: 0.58, green: 0.40, blue: 0.46),
                accent: Color(red: 0.78, green: 0.30, blue: 0.48),
                border: Color(red: 0.94, green: 0.83, blue: 0.87)
            )
        }
    }
}

struct AppThemePalette {
    let canvas: Color
    let surface: Color
    let primaryText: Color
    let secondaryText: Color
    let accent: Color
    let border: Color
}
