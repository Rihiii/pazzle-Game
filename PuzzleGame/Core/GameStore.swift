import SwiftUI

struct BalanceWeight: Identifiable {
    let id: UUID
    let mass: Int
    var position: Int
    let isMovable: Bool

    init(id: UUID = UUID(), mass: Int, position: Int, isMovable: Bool) {
        self.id = id
        self.mass = mass
        self.position = position
        self.isMovable = isMovable
    }

    var moment: Int { mass * abs(position) }
}

struct BalanceBoard: Identifiable {
    let id: UUID
    let number: Int
    var weights: [BalanceWeight]

    var leftMoment: Int {
        weights.filter { $0.position < 0 }.reduce(0) { $0 + $1.moment }
    }
    var rightMoment: Int {
        weights.filter { $0.position > 0 }.reduce(0) { $0 + $1.moment }
    }
    /// Positive means the right-hand side has greater torque and must descend.
    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { momentDifference == 0 }
}

struct BalancePuzzle: Identifiable {
    let id: UUID
    let level: Int
    let initialBoards: [BalanceBoard]

    static func make(level: Int) -> BalancePuzzle {
        // Add one balance every two levels, up to four simultaneous boards.
        let boardCount = min(4, 1 + (max(1, level) - 1) / 2)
        let patterns: [(Int, Int, Int, Int, Int, Int, Int, Int)] = [
            (3, 3, 1, 1, 2, 2, 1, 4), // 9 = 1 + 2×2 + 1×4
            (4, 3, 2, 1, 2, 3, 1, 4), // 12 = 2 + 2×3 + 1×4
            (2, 4, 1, 2, 2, 1, 1, 4), // 8 = 2 + 2×1 + 1×4
            (4, 2, 1, 1, 2, 2, 1, 3)  // 8 = 1 + 2×2 + 1×3
        ]

        let boards = (0..<boardCount).map { index -> BalanceBoard in
            let pattern = patterns[(max(1, level) + index - 1) % patterns.count]
            let weights = [
                BalanceWeight(mass: pattern.0, position: -pattern.1, isMovable: false),
                BalanceWeight(mass: pattern.2, position: pattern.3, isMovable: false),
                BalanceWeight(mass: pattern.4, position: 4, isMovable: true),
                BalanceWeight(mass: pattern.6, position: 3, isMovable: true)
            ]
            return BalanceBoard(id: UUID(), number: index + 1, weights: weights)
        }

        return BalancePuzzle(id: UUID(), level: level, initialBoards: boards)
    }
}

struct PuzzleRecord: Identifiable, Codable {
    let id: UUID
    let level: Int
    let attempts: Int
    let date: Date
}

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var puzzle: BalancePuzzle
    @Published private(set) var boards: [BalanceBoard]
    @Published private(set) var level: Int
    @Published private(set) var attempts = 0
    @Published private(set) var solved = false
    @Published private(set) var hintStep = 0
    @Published private(set) var records: [PuzzleRecord]
    @Published var selectedTheme: PuzzleTheme {
        didSet { UserDefaults.standard.set(selectedTheme.rawValue, forKey: themeKey) }
    }

    private let recordsKey = "physicsPuzzle.records.v1"
    private let levelKey = "physicsPuzzle.level.v1"
    private let themeKey = "physicsPuzzle.theme.v1"

    var palette: AppThemePalette { selectedTheme.palette }
    var leftMoment: Int { boards.reduce(0) { $0 + $1.leftMoment } }
    var rightMoment: Int { boards.reduce(0) { $0 + $1.rightMoment } }
    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { boards.allSatisfy(\.isBalanced) }
    var totalSolved: Int { records.count }
    var bestLevel: Int { max(level, records.map(\.level).max() ?? 1) }

    init() {
        let saved = max(1, UserDefaults.standard.integer(forKey: levelKey))
        level = saved
        let initialPuzzle = BalancePuzzle.make(level: saved)
        puzzle = initialPuzzle
        boards = initialPuzzle.initialBoards
        selectedTheme = PuzzleTheme(rawValue: UserDefaults.standard.string(forKey: "physicsPuzzle.theme.v1") ?? "") ?? .forest

        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let decoded = try? JSONDecoder().decode([PuzzleRecord].self, from: data) {
            records = decoded
        } else {
            records = []
        }
    }

    func moveWeight(boardID: UUID, weightID: UUID, to proposedPosition: Int) {
        guard !solved,
              let boardIndex = boards.firstIndex(where: { $0.id == boardID }),
              !boards[boardIndex].isBalanced,
              let weightIndex = boards[boardIndex].weights.firstIndex(where: { $0.id == weightID }),
              boards[boardIndex].weights[weightIndex].isMovable else { return }

        let position = min(4, max(1, proposedPosition))
        guard boards[boardIndex].weights[weightIndex].position != position else { return }
        let occupied = boards[boardIndex].weights.contains {
            $0.id != weightID && $0.position == position
        }
        guard !occupied else { return }

        boards[boardIndex].weights[weightIndex].position = position
        attempts += 1

        if boards.allSatisfy(\.isBalanced) {
            completePuzzle()
        }
    }

    func showNextHint() {
        hintStep = min(3, hintStep + 1)
    }

    func nextPuzzle() {
        guard solved else { return }
        level += 1
        puzzle = BalancePuzzle.make(level: level)
        boards = puzzle.initialBoards
        attempts = 0
        solved = false
        hintStep = 0
        save()
    }

    func resetProgress() {
        level = 1
        puzzle = BalancePuzzle.make(level: 1)
        boards = puzzle.initialBoards
        attempts = 0
        solved = false
        hintStep = 0
        records = []
        UserDefaults.standard.removeObject(forKey: recordsKey)
        UserDefaults.standard.set(1, forKey: levelKey)
    }

    private func completePuzzle() {
        guard !solved else { return }
        solved = true
        records.insert(PuzzleRecord(id: UUID(), level: level, attempts: attempts, date: Date()), at: 0)
        records = Array(records.prefix(100))
        save()
    }

    private func save() {
        UserDefaults.standard.set(level, forKey: levelKey)
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }
}
