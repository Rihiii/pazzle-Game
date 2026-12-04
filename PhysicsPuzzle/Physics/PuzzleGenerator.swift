import Foundation

enum PuzzleGenerator {
    // Every pair contains equal masses. The intended solution places each pair
    // at the same distance on opposite sides, guaranteeing a solvable puzzle.
    static func make(level: Int) -> BalancePuzzle {
        let safeLevel = max(1, level)
        let pairCount = min(1 + (safeLevel - 1) / 2, 4)
        let maxMass = min(3 + safeLevel, 12)
        let maxDistance = min(2 + safeLevel / 3, 5)
        var weights: [PuzzleWeight] = []

        for _ in 0..<pairCount {
            let mass = Int.random(in: 1...maxMass)
            weights.append(PuzzleWeight(mass: mass))
            weights.append(PuzzleWeight(mass: mass))
        }

        return BalancePuzzle(level: safeLevel, weights: weights.shuffled(),
                             slotDistances: Array(1...maxDistance))
    }
}
