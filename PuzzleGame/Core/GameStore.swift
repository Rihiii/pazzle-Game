import SwiftUI

struct BalancePuzzle: Identifiable, Codable {
    let id: UUID
    let level: Int
    let fixedMass: Int
    let fixedDistance: Int
    let answerMass: Int
    let answerDistance: Int
    let choices: [Int]
    var targetMoment: Int { fixedMass * fixedDistance }

    static func make(level: Int) -> BalancePuzzle {
        let patterns = [(2,2),(3,2),(2,3),(4,2),(3,3),(2,4),(5,2),(4,3),(3,4),(2,5),(5,3),(4,4),(3,5),(6,3),(5,4)]
        let p = patterns[(level - 1) % patterns.count]
        let moment = p.0 * p.1
        let distances = (1...5).filter { moment % $0 == 0 && (1...10).contains(moment / $0) }
        let distance = distances.randomElement() ?? 2
        let mass = moment / distance
        var choices: Set<Int> = [mass]
        while choices.count < 4 { choices.insert(Int.random(in: 1...10)) }
        return BalancePuzzle(id: UUID(), level: level, fixedMass: p.0, fixedDistance: p.1,
                             answerMass: mass, answerDistance: distance, choices: choices.shuffled())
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
    @Published private(set) var level: Int
    @Published private(set) var attempts = 0
    @Published private(set) var solved = false
    @Published private(set) var hintStep = 0
    @Published private(set) var records: [PuzzleRecord]
    @Published var selectedMass: Int?
    @Published var selectedDistance: Int?
    @Published var selectedTheme: PuzzleTheme {
        didSet { UserDefaults.standard.set(selectedTheme.rawValue, forKey: themeKey) }
    }

    private let recordsKey = "physicsPuzzle.records.v1"
    private let levelKey = "physicsPuzzle.level.v1"
    private let themeKey = "physicsPuzzle.theme.v1"

    var palette: AppThemePalette { selectedTheme.palette }

    init() {
        let saved = max(1, UserDefaults.standard.integer(forKey: levelKey))
        level = saved
        puzzle = BalancePuzzle.make(level: saved)
        selectedTheme = PuzzleTheme(rawValue: UserDefaults.standard.string(forKey: "physicsPuzzle.theme.v1") ?? "") ?? .forest
        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let decoded = try? JSONDecoder().decode([PuzzleRecord].self, from: data) {
            records = decoded
        } else { records = [] }
    }

    var totalSolved: Int { records.count }
    var bestLevel: Int { max(level, records.map(\.level).max() ?? 1) }

    func chooseMass(_ value: Int) { guard !solved else { return }; selectedMass = value }
    func chooseDistance(_ value: Int) { guard !solved else { return }; selectedDistance = value }
    func showNextHint() { hintStep = min(3, hintStep + 1) }

    func checkAnswer() {
        guard !solved, let mass = selectedMass, let distance = selectedDistance else { return }
        attempts += 1
        if mass * distance == puzzle.targetMoment {
            solved = true
            records.insert(PuzzleRecord(id: UUID(), level: level, attempts: attempts, date: Date()), at: 0)
            records = Array(records.prefix(100))
            save()
        }
    }

    func nextPuzzle() {
        guard solved else { return }
        level += 1
        puzzle = BalancePuzzle.make(level: level)
        attempts = 0; solved = false; hintStep = 0
        selectedMass = nil; selectedDistance = nil
        save()
    }

    func resetProgress() {
        level = 1; puzzle = BalancePuzzle.make(level: 1)
        attempts = 0; solved = false; hintStep = 0
        selectedMass = nil; selectedDistance = nil; records = []
        UserDefaults.standard.removeObject(forKey: recordsKey)
        UserDefaults.standard.set(1, forKey: levelKey)
    }

    private func save() {
        UserDefaults.standard.set(level, forKey: levelKey)
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: recordsKey)
        }
    }
}
