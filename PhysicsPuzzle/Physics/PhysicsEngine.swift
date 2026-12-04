import Foundation

enum PhysicsEngine {
    static func moment(mass: Int, distance: Int) -> Int { mass * distance }

    static func totalMoment(for side: BeamSide, placements: [WeightPlacement]) -> Int {
        placements.filter { $0.side == side }
            .reduce(0) { $0 + moment(mass: $1.weight.mass, distance: $1.distance) }
    }

    static func isBalanced(_ placements: [WeightPlacement]) -> Bool {
        totalMoment(for: .left, placements: placements) == totalMoment(for: .right, placements: placements)
    }
}
