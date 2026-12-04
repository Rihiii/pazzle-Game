import Foundation

enum BeamSide: String, CaseIterable, Identifiable {
    case left, right
    var id: String { rawValue }
    var title: String { self == .left ? "左" : "右" }
}

struct PuzzleWeight: Identifiable, Hashable {
    let id: UUID
    let mass: Int
    init(mass: Int) { self.id = UUID(); self.mass = mass }
}

struct WeightPlacement: Identifiable, Hashable {
    let id: UUID
    let weight: PuzzleWeight
    let side: BeamSide
    let distance: Int
    init(weight: PuzzleWeight, side: BeamSide, distance: Int) {
        self.id = UUID(); self.weight = weight; self.side = side; self.distance = distance
    }
}

struct BalancePuzzle {
    let level: Int
    let weights: [PuzzleWeight]
    let slotDistances: [Int]
}
