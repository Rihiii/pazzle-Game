import Foundation

struct Weight: Identifiable, Hashable {
    let id: UUID
    let mass: Int

    init(mass: Int) {
        self.id = UUID()
        self.mass = mass
    }
}

struct WeightPlacement: Identifiable, Hashable {
    let id: UUID
    let weight: Weight
    let side: BeamSide
    let distance: Int

    init(weight: Weight, side: BeamSide, distance: Int) {
        self.id = UUID()
        self.weight = weight
        self.side = side
        self.distance = distance
    }
}

enum BeamSide: String, CaseIterable {
    case left
    case right

    var title: String { self == .left ? "左" : "右" }
}
