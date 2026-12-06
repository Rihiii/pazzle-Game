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

enum BalanceTopology: String {
    case chain
    case branching

    var title: String { self == .chain ? "縦連結型" : "枝分かれ型" }
    var description: String {
        self == .chain
        ? "上の天秤から糸で下の天秤を吊り下げています。"
        : "1つの天秤から複数の天秤へ糸が分岐しています。"
    }
}

struct BalanceBoard: Identifiable {
    let id: UUID
    let number: Int
    let parentID: UUID?
    /// The cord is attached to the parent beam at this signed position.
    let parentPosition: Int
    var weights: [BalanceWeight]
    var leftMoment: Int = 0
    var rightMoment: Int = 0
    var totalMass: Int = 0

    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { momentDifference == 0 }
}

struct BalancePuzzle: Identifiable {
    let id: UUID
    let level: Int
    let topology: BalanceTopology
    let initialBoards: [BalanceBoard]

    static func make(level: Int) -> BalancePuzzle {
        let safeLevel = max(1, level)
        let topology: BalanceTopology = safeLevel.isMultiple(of: 2) ? .branching : .chain
        var boards: [BalanceBoard] = []

        func addChain(parentID: UUID?, parentPosition: Int, depth: Int, nextNumber: inout Int) -> UUID {
            let id = UUID()
            let number = nextNumber
            nextNumber += 1
            let childID: UUID? = depth > 1
                ? addChain(parentID: id, parentPosition: 1, depth: depth - 1, nextNumber: &nextNumber)
                : nil
            // In a chain, the child assembly hangs on the right. The fixed load
            // is chosen so the movable 1 kg weight balances at position +2.
            // Its starting position is +4, so the puzzle begins unsolved.
            let childMass = childID.flatMap { child in boards.first(where: { $0.id == child })?.totalMass } ?? 0
            let fixedMass = max(2, childMass + 2)
            let weights = [
                BalanceWeight(mass: fixedMass, position: -1, isMovable: false),
                BalanceWeight(mass: 1, position: 4, isMovable: true)
            ]
            boards.append(BalanceBoard(id: id, number: number, parentID: parentID, parentPosition: parentPosition, weights: weights))
            return id
        }

        if topology == .chain {
            let count = min(5, 1 + (safeLevel + 1) / 2)
            var number = 1
            _ = addChain(parentID: nil, parentPosition: 0, depth: count, nextNumber: &number)
        } else {
            let depth = min(3, 1 + safeLevel / 4)
            func addBranch(parentID: UUID?, parentPosition: Int, depth: Int, number: inout Int) -> UUID {
                let id = UUID()
                let currentNumber = number
                number += 1
                var childIDs: [UUID] = []
                if depth > 1 {
                    childIDs.append(addBranch(parentID: id, parentPosition: -1, depth: depth - 1, number: &number))
                    childIDs.append(addBranch(parentID: id, parentPosition: 1, depth: depth - 1, number: &number))
                }
                let childMasses = childIDs.compactMap { childID in boards.first(where: { $0.id == childID })?.totalMass }
                let totalChildMass = childMasses.reduce(0, +)
                // Symmetric branches cancel each other's torque at the parent.
                let weights = [
                    BalanceWeight(mass: 2, position: -1, isMovable: false),
                    BalanceWeight(mass: 1, position: 4, isMovable: true)
                ]
                var board = BalanceBoard(id: id, number: currentNumber, parentID: parentID, parentPosition: parentPosition, weights: weights)
                board.totalMass = weights.reduce(0) { $0 + $1.mass } + totalChildMass
                boards.append(board)
                return id
            }
            var number = 1
            _ = addBranch(parentID: nil, parentPosition: 0, depth: depth, number: &number)
        }

        // Rebuild the derived load and torque values from the leaves upward.
        var calculated: [UUID: (mass: Int, left: Int, right: Int)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int) {
            if let cached = calculated[id] { return cached }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0) }
            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights.filter { $0.position < 0 }.reduce(0) { $0 + $1.moment }
            var right = board.weights.filter { $0.position > 0 }.reduce(0) { $0 + $1.moment }
            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                if child.parentPosition < 0 {
                    left += load.mass * abs(child.parentPosition)
                } else {
                    right += load.mass * abs(child.parentPosition)
                }
            }
            let result = (mass, left, right)
            calculated[id] = result
            return result
        }
        for board in boards {
            let value = calculate(board.id)
            if let index = boards.firstIndex(where: { $0.id == board.id }) {
                boards[index].totalMass = value.mass
                boards[index].leftMoment = value.left
                boards[index].rightMoment = value.right
            }
        }
        return BalancePuzzle(id: UUID(), level: safeLevel, topology: topology, initialBoards: boards.sorted { $0.number < $1.number })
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
    var isBalanced: Bool { boards.allSatisfy(\.isBalanced) }
    var totalSolved: Int { records.count }
    var bestLevel: Int { max(level, records.map(\.level).max() ?? 1) }
    var rootBoards: [BalanceBoard] { boards.filter { $0.parentID == nil } }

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

    func children(of board: BalanceBoard) -> [BalanceBoard] {
        boards.filter { $0.parentID == board.id }.sorted { $0.parentPosition < $1.parentPosition }
    }

    func moveWeight(boardID: UUID, weightID: UUID, to proposedPosition: Int) {
        guard !solved,
              let boardIndex = boards.firstIndex(where: { $0.id == boardID }),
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
        recalculateLoads()
        if isBalanced { completePuzzle() }
    }

    private func recalculateLoads() {
        var cache: [UUID: (mass: Int, left: Int, right: Int)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int) {
            if let value = cache[id] { return value }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0) }
            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights.filter { $0.position < 0 }.reduce(0) { $0 + $1.moment }
            var right = board.weights.filter { $0.position > 0 }.reduce(0) { $0 + $1.moment }
            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                if child.parentPosition < 0 { left += load.mass * abs(child.parentPosition) }
                else { right += load.mass * abs(child.parentPosition) }
            }
            let value = (mass, left, right)
            cache[id] = value
            return value
        }
        for index in boards.indices {
            let value = calculate(boards[index].id)
            boards[index].totalMass = value.mass
            boards[index].leftMoment = value.left
            boards[index].rightMoment = value.right
        }
    }

    func showNextHint() { hintStep = min(3, hintStep + 1) }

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
