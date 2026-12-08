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
    /// The beam's suspension pivot position.
    let supportPosition: Int
    /// Rope eyelet position on this beam.
    let suspensionPosition: Int
    /// Uniform beam mass; its centre of mass is at position zero.
    let beamMass: Int
    /// Half-span in attachment units; each beam has its own physical length.
    let halfSpan: Int
    var weights: [BalanceWeight]
    var leftMoment: Int = 0
    var rightMoment: Int = 0
    var totalMass: Int = 0
    /// Actual tension transmitted upward through this beam's suspension rope.
    var transmittedTension: Double = 0

    var momentDifference: Int { rightMoment - leftMoment }
    /// Integrated angular state. Positive angles lower the right side.
    var beamAngle: Double = 0
    var angularVelocity: Double = 0
    var isBalanced: Bool {
        momentDifference == 0
            && abs(beamAngle) < 0.025
            && abs(angularVelocity) < 0.025
            && transmittedTension > 0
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
        let scale = 1 + ((safeLevel - 1) % 3)

        // The root hangs from the ceiling. One child beam is suspended from
        // each end of the root so the puzzle is a genuine two-sided system.
        func addBranch(parentID: UUID?, parentPosition: Int, suspensionPosition: Int,
                       depth: Int, nextNumber: inout Int) -> (id: UUID, mass: Int) {
            let id = UUID()
            let number = nextNumber
            nextNumber += 1
            let spanOptions = [5, 6, 7, 6, 5]
            let halfSpan = spanOptions[(safeLevel + number * 2) % spanOptions.count]
            var childMass = 0

            if depth > 1 {
                // The root branches to both ends. Deeper beams continue from
                // alternating ends, never from the suspension pivot itself.
                let connectionOffset = halfSpan - 2
                let positions = parentID == nil
                    ? [-connectionOffset, connectionOffset]
                    : [number.isMultiple(of: 2) ? -connectionOffset : connectionOffset]
                for position in positions {
                    let childSuspension = position < 0 ? 1 : -1
                    childMass += addBranch(
                        parentID: id,
                        parentPosition: position,
                        suspensionPosition: childSuspension,
                        depth: depth - 1,
                        nextNumber: &nextNumber
                    ).mass
                }
            }

            // Each beam has one visible fixed load. The player balances it
            // with blue movable loads on the opposite side of the suspension pivot.
            let beamMass = scale + (depth % 2)
            let fixedPosition: Int
            if parentID == nil {
                fixedPosition = 1
            } else if depth > 1 {
                fixedPosition = number.isMultiple(of: 2)
                    ? -(halfSpan - 3)
                    : (halfSpan - 3)
            } else {
                fixedPosition = suspensionPosition > 0
                    ? -(halfSpan - 3)
                    : (halfSpan - 3)
            }
            let weights: [BalanceWeight] = [
                BalanceWeight(mass: 1, position: fixedPosition, isMovable: false)
            ]
            let totalMass = beamMass + weights.reduce(0) { $0 + $1.mass } + childMass

            boards.append(BalanceBoard(
                id: id,
                number: number,
                parentID: parentID,
                parentPosition: parentPosition,
                supportPosition: suspensionPosition,
                suspensionPosition: suspensionPosition,
                beamMass: beamMass,
                halfSpan: halfSpan,
                weights: weights,
                totalMass: totalMass
            ))
            return (id, totalMass)
        }

        var number = 1
        _ = addBranch(
            parentID: nil,
            parentPosition: 0,
            suspensionPosition: 0,
            depth: min(5, 2 + (safeLevel - 1) / 2),
            nextNumber: &number
        )

        // A vertical suspension rope transmits the child's complete weight.
        // The parent moment is calculated at the actual rope eyelet.
        var cache: [UUID: (mass: Int, left: Int, right: Int)] = [:]
        func calculate(_ id: UUID) -> (mass: Int, left: Int, right: Int) {
            if let value = cache[id] { return value }
            guard let board = boards.first(where: { $0.id == id }) else { return (0, 0, 0) }

            var mass = board.beamMass + board.weights.reduce(0) { $0 + $1.mass }
            var left = 0
            var right = 0
            let beamArm = -board.suspensionPosition
            if beamArm < 0 { left += board.beamMass * abs(beamArm) }
            else if beamArm > 0 { right += board.beamMass * beamArm }

            for weight in board.weights {
                let arm = weight.position - board.suspensionPosition
                if arm < 0 { left += weight.mass * abs(arm) }
                else if arm > 0 { right += weight.mass * arm }
            }

            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                let arm = child.parentPosition - board.suspensionPosition
                if arm < 0 { left += load.mass * abs(arm) }
                else if arm > 0 { right += load.mass * arm }
            }

            let result = (mass, left, right)
            cache[id] = result
            return result
        }

        for index in boards.indices {
            let value = calculate(boards[index].id)
            boards[index].totalMass = value.mass
            boards[index].leftMoment = value.left
            boards[index].rightMoment = value.right
            boards[index].transmittedTension = Double(value.mass)
        }

        return BalancePuzzle(
            id: UUID(),
            level: safeLevel,
            topology: topology,
            initialBoards: boards.sorted { $0.number < $1.number }
        )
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
    @Published private(set) var availableWeights: [Int]
    @Published private(set) var level: Int
    @Published private(set) var attempts = 0
    @Published private(set) var solved = false
    @Published private(set) var hintStep = 0
    /// Keep the apparatus visually at rest until the player makes the first move.
    @Published private(set) var hasInteractedWithPuzzle = false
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
        availableWeights = Self.makeWeightTray(boardCount: initialPuzzle.initialBoards.count)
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

    private static func makeWeightTray(boardCount: Int) -> [Int] {
        let count = max(12, boardCount * 3)
        return (0..<count).map { [1, 2, 3, 4, 5, 6][$0 % 6] }
    }

    func placeWeight(boardID: UUID, mass: Int, at proposedPosition: Int) {
        guard !solved,
              let boardIndex = boards.firstIndex(where: { $0.id == boardID }),
              let trayIndex = availableWeights.firstIndex(of: mass) else { return }
        let board = boards[boardIndex]
        let position = min(board.halfSpan - 1, max(-(board.halfSpan - 1), proposedPosition))
        let structuralPositions = children(of: board).map(\.parentPosition)
            + [board.suspensionPosition, board.supportPosition]
        let fixedWeight = board.weights.first(where: { !$0.isMovable })
        if let fixedWeight {
            let fixedSide = fixedWeight.position - board.suspensionPosition
            let proposedSide = position - board.suspensionPosition
            guard fixedSide * proposedSide < 0 else { return }
        }
        guard !structuralPositions.contains(position),
              !board.weights.contains(where: { $0.position == position }) else { return }

        hasInteractedWithPuzzle = true
        withAnimation(.interactiveSpring(response: 0.38, dampingFraction: 0.68)) {
            boards[boardIndex].weights.append(
                BalanceWeight(mass: mass, position: position, isMovable: true)
            )
            availableWeights.remove(at: trayIndex)
            recalculateLoads()
        }
        attempts += 1
        if isBalanced { completePuzzle() }
    }

    func moveWeight(boardID: UUID, weightID: UUID, to proposedPosition: Int) {
        guard !solved,
              let boardIndex = boards.firstIndex(where: { $0.id == boardID }),
              let weightIndex = boards[boardIndex].weights.firstIndex(where: { $0.id == weightID }),
              boards[boardIndex].weights[weightIndex].isMovable else { return }
        let board = boards[boardIndex]
        let position = min(board.halfSpan - 1, max(-(board.halfSpan - 1), proposedPosition))
        guard boards[boardIndex].weights[weightIndex].position != position else { return }

        // Rope eyelets and the suspension point are structural connection
        // points, never valid weight slots.
        let ropeAttachmentPositions = children(of: board).map(\.parentPosition)
            + [board.suspensionPosition, board.supportPosition]
        if let fixedWeight = board.weights.first(where: { !$0.isMovable }) {
            let fixedSide = fixedWeight.position - board.suspensionPosition
            let proposedSide = position - board.suspensionPosition
            guard fixedSide * proposedSide < 0 else { return }
        }
        guard !ropeAttachmentPositions.contains(position) else { return }

        let occupied = board.weights.contains {
            $0.id != weightID && $0.position == position
        }
        guard !occupied else { return }
        hasInteractedWithPuzzle = true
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

            var mass = board.beamMass + board.weights.reduce(0) { $0 + $1.mass }
            var left = 0
            var right = 0
            let beamArm = -board.suspensionPosition
            if beamArm < 0 { left += board.beamMass * abs(beamArm) }
            else if beamArm > 0 { right += board.beamMass * beamArm }

            for weight in board.weights {
                let arm = weight.position - board.suspensionPosition
                if arm < 0 { left += weight.mass * abs(arm) }
                else if arm > 0 { right += weight.mass * arm }
            }

            for child in boards.filter({ $0.parentID == id }) {
                let load = calculate(child.id)
                mass += load.mass
                let arm = child.parentPosition - board.suspensionPosition
                if arm < 0 { left += load.mass * abs(arm) }
                else if arm > 0 { right += load.mass * arm }
            }

            let result = (mass, left, right)
            cache[id] = result
            return result
        }

        for index in boards.indices {
            let value = calculate(boards[index].id)
            boards[index].totalMass = value.mass
            boards[index].leftMoment = value.left
            boards[index].rightMoment = value.right
            // A vertical rope transmits the complete assembly weight in kgf.
            boards[index].transmittedTension = Double(value.mass)
        }
    }

    /// Integrates angular motion from gravity torque, rotational inertia and damping.
    var physicsSettled: Bool {
        guard hasInteractedWithPuzzle else { return true }
        let springStiffness = 120.0
        let angleLimit = 0.22
        return boards.allSatisfy { board in
            let gravityTorque = Double(board.momentDifference)
                * 9.80665 * 0.12 * cos(board.beamAngle)
            let netTorque = gravityTorque - springStiffness * board.beamAngle
            let heldAtMechanicalStop = abs(board.beamAngle) >= angleLimit - 0.0005
                && board.beamAngle * netTorque > 0
            return abs(board.angularVelocity) < 0.003
                && (abs(netTorque) < 0.015 || heldAtMechanicalStop)
        }
    }

    func advancePhysics(deltaTime: TimeInterval) {
        guard !solved, hasInteractedWithPuzzle else { return }
        let dt = min(1.0 / 30.0, max(0, deltaTime))
        guard dt > 0 else { return }
        let gravity = 9.80665
        let metresPerUnit = 0.12
        let damping = 5.0
        // A torsion-spring hinge provides a level resting position, while
        // mechanical stops prevent an unbalanced beam from turning edge-on.
        let springStiffness = 120.0
        let angleLimit = 0.22

        for index in boards.indices {
            let board = boards[index]
            let halfLength = Double(board.halfSpan) * metresPerUnit
            let fullLength = halfLength * 2
            let pivotOffset = Double(board.suspensionPosition) * metresPerUnit
            var inertia = Double(board.beamMass)
                * (fullLength * fullLength / 12.0 + pivotOffset * pivotOffset)

            for weight in board.weights {
                let arm = Double(weight.position - board.suspensionPosition) * metresPerUnit
                inertia += Double(weight.mass) * arm * arm
            }
            for child in children(of: board) {
                let arm = Double(child.parentPosition - board.suspensionPosition) * metresPerUnit
                inertia += Double(child.totalMass) * arm * arm
            }

            // Gravity torque is balanced by the hinge's restoring spring.
            let gravityTorque = Double(board.momentDifference)
                * gravity * metresPerUnit * cos(board.beamAngle)
            let springTorque = springStiffness * board.beamAngle
            let netTorque = gravityTorque - springTorque
            let angularAcceleration = netTorque / max(inertia, 0.002)
            var velocity = (board.angularVelocity + angularAcceleration * dt) * exp(-damping * dt)
            var angle = board.beamAngle + velocity * dt

            // The physical hinge has finite travel. At the stop, outward
            // motion is arrested; inward torque can still return the beam.
            if angle > angleLimit {
                angle = angleLimit
                if velocity > 0 { velocity = 0 }
            } else if angle < -angleLimit {
                angle = -angleLimit
                if velocity < 0 { velocity = 0 }
            }
            boards[index].angularVelocity = velocity
            boards[index].beamAngle = angle
        }

        if isBalanced { completePuzzle() }
    }

    func showNextHint() { hintStep = min(3, hintStep + 1) }

    func nextPuzzle() {
        guard solved else { return }
        level += 1
        puzzle = BalancePuzzle.make(level: level)
        boards = puzzle.initialBoards
        availableWeights = Self.makeWeightTray(boardCount: puzzle.initialBoards.count)
        attempts = 0
        solved = false
        hintStep = 0
        hasInteractedWithPuzzle = false
        save()
    }

    func resetProgress() {
        level = 1
        puzzle = BalancePuzzle.make(level: 1)
        boards = puzzle.initialBoards
        availableWeights = Self.makeWeightTray(boardCount: puzzle.initialBoards.count)
        attempts = 0
        solved = false
        hintStep = 0
        hasInteractedWithPuzzle = false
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
