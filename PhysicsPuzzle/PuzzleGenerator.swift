import Foundation

struct BalancePuzzle {
    let level: Int
    let weights: [Weight]
    let solution: [WeightPlacement]
    let slotDistances: [Int]

    var totalWeightCount: Int { weights.count }
}

enum PuzzleGenerator {
    static func make(level: Int) -> BalancePuzzle {
        let count = min(2 + level / 2, 6)
        let maxDistance = min(2 + level / 3, 4)
        let distances = Array(1...maxDistance)

        // Build a guaranteed-solvable puzzle first, then shuffle its weights.
        var solution: [WeightPlacement] = []
        var leftTorque = 0
        var rightTorque = 0
        var generatedWeights: [Weight] = []

        for index in 0..<count {
            let mass = Int.random(in: 1...min(5 + level, 12))
            let distance = distances.randomElement() ?? 1
            let side: BeamSide

            if leftTorque <= rightTorque {
                side = .left
                leftTorque += mass * distance
            } else {
                side = .right
                rightTorque += mass * distance
            }

            let weight = Weight(mass: mass)
            generatedWeights.append(weight)
            solution.append(WeightPlacement(weight: weight, side: side, distance: distance))
        }

        // Balance the totals by adding a correction weight to the lighter side.
        if leftTorque != rightTorque {
            let difference = abs(leftTorque - rightTorque)
            let lighterSide: BeamSide = leftTorque < rightTorque ? .left : .right
            let correctionDistance = distances.first ?? 1
            let correctionMass = max(1, Int(ceil(Double(difference) / Double(correctionDistance))))
            let correction = Weight(mass: correctionMass)
            generatedWeights.append(correction)
            solution.append(WeightPlacement(weight: correction, side: lighterSide, distance: correctionDistance))
        }

        return BalancePuzzle(
            level: level,
            weights: generatedWeights.shuffled(),
            solution: solution,
            slotDistances: distances
        )
    }
}
