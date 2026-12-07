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
    /// The triangular fulcrum position on this beam (-4...4).
    let supportPosition: Int
    /// Rope eyelet position, independent from the triangular fulcrum.
    let suspensionPosition: Int
    var weights: [BalanceWeight]
    var leftMoment: Int = 0
    var rightMoment: Int = 0
    var totalMass: Int = 0

    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { momentDifference == 0 }
    /// Positive values rotate clockwise, lowering the right side.
    var beamAngle: Double {
        let denominator = Double(max(1, totalMass * 4))
        let angle = atan(Double(momentDifference) / denominator) * 1.8
        return min(0.32, max(-0.32, angle))
    }
}

struct BalancePuzzle: Identifiable {
    let id: UUID
    let level: Int
    let topology: BalanceTopology
    let initialBoards: [BalanceBoard]

    static func make(level: Int) -> BalancePuzzle {
        let safeLevel = max(1, level)
        let topology: BalanceTopology = .branching
        var boards: [BalanceBoard] = []

        func addChain(parentID: UUID?, parentPosition: Int, supportPosition: Int, depth: Int, nextNumber: inout Int) -> (id: UUID, mass: Int) {
            let id = UUID()
            let number = nextNumber
            nextNumber += 1
            let childAttachPosition = 4
            let childMass = depth > 1
                ? addChain(parentID: id, parentPosition: childAttachPosition, supportPosition: -1, depth: depth - 1, nextNumber: &nextNumber).mass
                : 0
            // Choose a fixed counterweight mass that leaves an integer solution
            // for the movable weight (positions 1...4) after the child is attached
            // at the parent's far end. Integer ceiling division keeps every chain
            // level solvable without moving the fixed load.
            let fixedMass = supportPosition == 0
                ? (4 * childMass + 3) / 3
                : (5 * childMass + 4) / 3
            let fixedPosition = supportPosition == 0 ? -3 : -4
            let weights = [
                BalanceWeight(mass: fixedMass, position: fixedPosition, isMovable: false),
                BalanceWeight(mass: 1, position: 4, isMovable: true)
            ]
            let totalMass = fixedMass + 1 + childMass
            let suspensionPosition = parentID == nil ? 0 : -parentPosition
            boards.append(BalanceBoard(id: id, number: number, parentID: parentID, parentPosition: parentPosition, supportPosition: supportPosition, suspensionPosition: suspensionPosition, weights: weights, totalMass: totalMass))
            return (id, totalMass)
        }

        if topology == .chain {
            let count = min(5, 1 + (safeLevel + 1) / 2)
            var number = 1
            _ = addChain(parentID: nil, parentPosition: 0, supportPosition: 0, depth: count, nextNumber: &number)
        } else {
            let depth = min(3, 2 + max(0, safeLevel - 2) / 4)
            func addBranch(parentID: UUID?, parentPosition: Int, supportPosition: Int, depth: Int, number: inout Int) -> UUID {
                let id = UUID()
                let currentNumber = number
                number += 1
                var childIDs: [UUID] = []
                if depth > 1 {
                    let childPositions = [-4, 4]
                    for position in childPositions {
                        childIDs.append(addBranch(parentID: id, parentPosition: position, supportPosition: -1, depth: depth - 1, number: &number))
                    }
                }
                let childMasses = childIDs.compactMap { childID in boards.first(where: { $0.id == childID })?.totalMass }
                let totalChildMass = childMasses.reduce(0, +)
                // Keep the two upper beam ends free for rope eyelets.
                // Unequal branch masses make the root beam require its own adjustment.
                let leftChildMass = childIDs.first.flatMap { childID in
                    boards.first(where: { $0.id == childID })?.totalMass
                } ?? 0
                let rightChildMass = childIDs.dropFirst().first.flatMap { childID in
                    boards.first(where: { $0.id == childID })?.totalMass
                } ?? 0
                let fixedPosition = -3
                let fixedMass: Int
                let targetMovablePosition: Int

                if parentID == nil {
                    // The root's counterweight is derived from both end loads.
                    // This keeps the two-ended top beam solvable at every depth.
                    let loadDifference = (rightChildMass - leftChildMass) * 4
                    fixedMass = max(1, (loadDifference + 3) / 3)
                    targetMovablePosition = min(3, max(1, fixedMass * 3 - loadDifference))
                } else if depth > 1 {
                    // Child beams are supported at -1 while their two child
                    // ropes attach at -4 and +4 (lever arms 3 and 5).
                    let loadDifference = rightChildMass * 5 - leftChildMass * 3
                    targetMovablePosition = loadDifference.isMultiple(of: 2)
                        ? (parentPosition < 0 ? 1 : 3)
                        : 2
                    fixedMass = max(1, (loadDifference + targetMovablePosition + 1) / 2)
                } else {
                    targetMovablePosition = parentPosition < 0 ? 1 : 3
                    fixedMass = parentPosition < 0 ? 1 : 2
                }

                // Start one slot away from the equilibrium solution so every
                // connected beam requires an adjustment.
                let movableStart = targetMovablePosition == 2 ? 3 : 2
                let weights = [
                    BalanceWeight(mass: fixedMass, position: fixedPosition, isMovable: false),
                    BalanceWeight(mass: 1, position: movableStart, isMovable: true)
                ]
                // The ceiling/parent rope eyelet is deliberately separate from
                // the triangular fulcrum; the root is hung off-centre.
                let suspensionPosition = parentID == nil ? -2 : 0
                var board = BalanceBoard(id: id, number: currentNumber, parentID: parentID, parentPosition: parentPosition, supportPosition: supportPosition, suspensionPosition: suspensionPosition, weights: weights)
                board.totalMass = weights.reduce(0) { $0 + $1.mass } + totalChildMass
                boards.append(board)
                return id
            }
            var number = 1
            _ = addBranch(parentID: nil, parentPosition: 0, supportPosition: 0, depth: depth, number: &number)
        }

        // Rebuild the derived load and torque values from the leaves upward.
        var calculated: [UUID: (mass: Int, left: Int, right: Int)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int) {
            if let cached = calculated[id] { return cached }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0) }
            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights.filter { $0.position < board.supportPosition }.reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            var right = board.weights.filter { $0.position > board.supportPosition }.reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                let arm = child.parentPosition - board.supportPosition
                if arm < 0 {
                    left += load.mass * abs(arm)
                } else if arm > 0 {
                    right += load.mass * arm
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

        // Rope eyelets and the triangular support are structural connection
        // points, never valid weight slots.
        let board = boards[boardIndex]
        let ropeAttachmentPositions = children(of: board).map(\.parentPosition)
            + [board.suspensionPosition, board.supportPosition]
        guard !ropeAttachmentPositions.contains(position) else { return }

        let occupied = board.weights.contains {
            $0.id != weightID && $0.position == position
        }
        guard !occupied else { return }
        withAnimation(.interactiveSpring(response: 0.38, dampingFraction: 0.68)) {
            boards[boardIndex].weights[weightIndex].position = position
            recalculateLoads()
        }
        attempts += 1
        if isBalanced { completePuzzle() }
    }

    private func recalculateLoads() {
        var cache: [UUID: (mass: Int, left: Int, right: Int)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int) {
            if let value = cache[id] { return value }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0) }
            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights.filter { $0.position < board.supportPosition }.reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            var right = board.weights.filter { $0.position > board.supportPosition }.reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                let arm = child.parentPosition - board.supportPosition
                if arm < 0 { left += load.mass * abs(arm) }
                else if arm > 0 { right += load.mass * arm }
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
