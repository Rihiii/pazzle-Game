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

struct BalancePuzzle: Identifiable {
    let id: UUID
    let level: Int
    let initialWeights: [BalanceWeight]

    static func make(level: Int) -> BalancePuzzle {
        // Each pattern has a guaranteed solution. Both movable weights begin
        // away from at least one of their target positions.
        let patterns: [(Int, Int, Int, Int, Int, Int, Int, Int)] = [
            (3, 3, 1, 1, 2, 2, 1, 4), // 9 = 1 + 2×2 + 1×4
            (4, 3, 2, 1, 2, 3, 1, 4), // 12 = 2 + 2×3 + 1×4
            (2, 4, 1, 2, 2, 1, 1, 4), // 8 = 2 + 2×1 + 1×4
            (4, 2, 1, 1, 2, 2, 1, 3)  // 8 = 1 + 2×2 + 1×3
        ]
        let p = patterns[(max(1, level) - 1) % patterns.count]

        let weights = [
            BalanceWeight(mass: p.0, position: -p.1, isMovable: false),
            BalanceWeight(mass: p.2, position: p.3, isMovable: false),
            BalanceWeight(mass: p.4, position: 4, isMovable: true),
            BalanceWeight(mass: p.6, position: 3, isMovable: true)
        ]
        return BalancePuzzle(id: UUID(), level: level, initialWeights: weights)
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
    @Published private(set) var weights: [BalanceWeight]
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
    var leftMoment: Int { weights.filter { $0.position < 0 }.reduce(0) { $0 + $1.moment } }
    var rightMoment: Int { weights.filter { $0.position > 0 }.reduce(0) { $0 + $1.moment } }
    /// Positive means the right-hand side has greater torque and must descend.
    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { momentDifference == 0 }
    var totalSolved: Int { records.count }
    var bestLevel: Int { max(level, records.map(\.level).max() ?? 1) }

    init() {
        let saved = max(1, UserDefaults.standard.integer(forKey: levelKey))
        level = saved
        let initialPuzzle = BalancePuzzle.make(level: saved)
        puzzle = initialPuzzle
        weights = initialPuzzle.initialWeights
        selectedTheme = PuzzleTheme(rawValue: UserDefaults.standard.string(forKey: "physicsPuzzle.theme.v1") ?? "") ?? .forest

        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let decoded = try? JSONDecoder().decode([PuzzleRecord].self, from: data) {
            records = decoded
        } else {
            records = []
        }
    }

    func moveWeight(_ id: UUID, to proposedPosition: Int) {
        guard !solved,
              let index = weights.firstIndex(where: { $0.id == id }),
              weights[index].isMovable else { return }

        let position = min(4, max(1, proposedPosition))
        guard weights[index].position != position else { return }
        let occupied = weights.contains { $0.id != id && $0.position == position }
        guard !occupied else { return }

        weights[index].position = position
        attempts += 1
        if isBalanced {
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
        weights = puzzle.initialWeights
        attempts = 0
        solved = false
        hintStep = 0
        save()
    }

    func resetProgress() {
        level = 1
        puzzle = BalancePuzzle.make(level: 1)
        weights = puzzle.initialWeights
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
