import Foundation

enum BeamSide: String, CaseIterable, Identifiable {
    case left
    case right

    var id: String { rawValue }
    var title: String { self == .left ? "LEFT" : "RIGHT" }
}

struct GameWeight: Identifiable, Hashable {
    let id: UUID
    let mass: Int

    init(mass: Int) {
        self.id = UUID()
        self.mass = mass
    }
}

struct PlacedWeight: Identifiable, Hashable {
    let id: UUID
    let weight: GameWeight
    let side: BeamSide
    let distance: Int

    init(weight: GameWeight, side: BeamSide, distance: Int) {
        self.id = UUID()
        self.weight = weight
        self.side = side
        self.distance = distance
    }

    var moment: Int { weight.mass * distance }
}

struct PuzzleStage {
    let number: Int
    let weights: [GameWeight]
    let distances: [Int]

    static func make(number: Int) -> PuzzleStage {
        let level = max(1, number)
        let pairCount = min(2 + (level - 1) / 3, 4)
        let upperMass = min(3 + level, 10)
        let pairs = (0..<pairCount).map { _ in Int.random(in: 1...upperMass) }
        let pieces = pairs.flatMap { [GameWeight(mass: $0), GameWeight(mass: $0)] }
        let distanceCount = min(2 + level / 2, 5)

        return PuzzleStage(
            number: level,
            weights: pieces.shuffled(),
            distances: Array(1...distanceCount)
        )
    }
}
