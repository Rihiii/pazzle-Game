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
    /// Fixed reference tension for the rope suspending this beam.
    /// The root uses its ceiling rope; all other beams use their parent rope.
    var targetSuspensionTension: Int = 1
    /// Actual tension transmitted upward through this beam's suspension rope.
    var transmittedTension: Double = 0

    var momentDifference: Int { rightMoment - leftMoment }
    var isBalanced: Bool { momentDifference == 0 && transmittedTension > 0 }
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
        let topology: BalanceTopology = .chain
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
                    // One outgoing rope per beam: no left/right branching that
                    // creates overlapping suspended balances.
                    let childPositions = [-4]
                    for position in childPositions {
                        childIDs.append(addBranch(parentID: id, parentPosition: position, supportPosition: -1, depth: depth - 1, number: &number))
                    }
                }
                let childMasses = childIDs.compactMap { childID in boards.first(where: { $0.id == childID })?.totalMass }
                let totalChildMass = childMasses.reduce(0, +)
                // Keep the two upper beam ends free for rope eyelets.
                // Unequal branch masses make the root beam require its own adjustment.
                // A solved reference layout uses movable weights at slot 2.
                // The fixed masses and reference rope tensions make the load
                // transmitted by each child depend on its current torque, so
                // moving a lower weight changes the balance of every ancestor.
                let fixedMass = depth > 1 ? 2 : 1
                let weights = [
                    BalanceWeight(mass: fixedMass, position: -3, isMovable: false),
                    BalanceWeight(mass: 1, position: 3, isMovable: true)
                ]
                // The root hangs from the ceiling at an off-centre eyelet.
                // Child beams hang from their parent at their own eyelet.
                let suspensionPosition = parentID == nil ? -2 : 0
                var board = BalanceBoard(
                    id: id,
                    number: currentNumber,
                    parentID: parentID,
                    parentPosition: parentPosition,
                    supportPosition: supportPosition,
                    suspensionPosition: suspensionPosition,
                    weights: weights,
                    targetSuspensionTension: parentID == nil ? 2 : 1
                )
                board.totalMass = weights.reduce(0) { $0 + $1.mass } + totalChildMass
                boards.append(board)
                return id
            }
            var number = 1
            _ = addBranch(parentID: nil, parentPosition: 0, supportPosition: 0, depth: depth, number: &number)
        }

        // Solve the connected rope loads from the leaves upward.
        // Each child transmits the tension required by its own beam torque,
        // not its total mass. That tension changes the parent's torque.
        var calculated: [UUID: (mass: Int, left: Int, right: Int, tension: Double)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int, tension: Double) {
            if let cached = calculated[id] { return cached }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0, 0) }

            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights
                .filter { $0.position < board.supportPosition }
                .reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            var right = board.weights
                .filter { $0.position > board.supportPosition }
                .reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }

            var downwardMoment = board.weights.reduce(0) {
                $0 + $1.mass * ($1.position - board.supportPosition)
            }

            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                // A hanging rope pulls down on this beam with the child's
                // transmitted tension at the actual beam-to-beam eyelet.
                let tension = Int(load.tension.rounded())
                let arm = child.parentPosition - board.supportPosition
                downwardMoment += tension * arm
                if arm < 0 { left += tension * abs(arm) }
                else if arm > 0 { right += tension * arm }
            }

            // The parent/ceiling rope pulls upward at the suspension eyelet.
            // Its reference tension is a fixed puzzle constraint, not a value
            // that is silently recalculated to make each beam pass by itself.
            let suspensionArm = board.suspensionPosition - board.supportPosition
            if suspensionArm < 0 { right += board.targetSuspensionTension * abs(suspensionArm) }
            else if suspensionArm > 0 { left += board.targetSuspensionTension * suspensionArm }

            // A rope can pull but cannot push. A negative calculated
            // value means it has gone slack, so it transmits zero force.
            let requiredTension = suspensionArm == 0 ? 0 : Double(downwardMoment) / Double(suspensionArm)
            let tension = max(0, requiredTension)
            let result = (mass, left, right, tension)
            calculated[id] = result
            return result
        }

        for board in boards {
            let value = calculate(board.id)
            if let index = boards.firstIndex(where: { $0.id == board.id }) {
                boards[index].totalMass = value.mass
                boards[index].leftMoment = value.left
                boards[index].rightMoment = value.right
                boards[index].transmittedTension = value.tension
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
        var cache: [UUID: (mass: Int, left: Int, right: Int, tension: Double)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int, tension: Double) {
            if let value = cache[id] { return value }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0, 0) }

            var mass = board.weights.reduce(0) { $0 + $1.mass }
            var left = board.weights
                .filter { $0.position < board.supportPosition }
                .reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            var right = board.weights
                .filter { $0.position > board.supportPosition }
                .reduce(0) { $0 + $1.mass * abs($1.position - board.supportPosition) }
            var downwardMoment = board.weights.reduce(0) {
                $0 + $1.mass * ($1.position - board.supportPosition)
            }

            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                let tension = Int(load.tension.rounded())
                let arm = child.parentPosition - board.supportPosition
                downwardMoment += tension * arm
                if arm < 0 { left += tension * abs(arm) }
                else if arm > 0 { right += tension * arm }
            }

            let suspensionArm = board.suspensionPosition - board.supportPosition
            if suspensionArm < 0 { right += board.targetSuspensionTension * abs(suspensionArm) }
            else if suspensionArm > 0 { left += board.targetSuspensionTension * suspensionArm }

            // A rope can pull but cannot push. A negative calculated
            // value means it has gone slack, so it transmits zero force.
            let requiredTension = suspensionArm == 0 ? 0 : Double(downwardMoment) / Double(suspensionArm)
            let tension = max(0, requiredTension)
            let value = (mass, left, right, tension)
            cache[id] = value
            return value
        }

        for index in boards.indices {
            let value = calculate(boards[index].id)
            boards[index].totalMass = value.mass
            boards[index].leftMoment = value.left
            boards[index].rightMoment = value.right
            boards[index].transmittedTension = value.tension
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
