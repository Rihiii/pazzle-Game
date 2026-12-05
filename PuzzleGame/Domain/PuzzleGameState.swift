import Foundation
import Combine

@MainActor
final class PuzzleGameState: ObservableObject {
    @Published private(set) var stage: PuzzleStage
    @Published private(set) var placed: [PlacedWeight] = []
    @Published var selectedWeightID: UUID?
    @Published var hintStep = 0
    @Published private(set) var clearedStages = 0
    @Published private(set) var bestStage = 1

    private let defaults = UserDefaults.standard
    private let stageKey = "puzzle.stage"

    init() {
        let saved = max(1, UserDefaults.standard.integer(forKey: "puzzle.stage"))
        stage = PuzzleStage.make(number: saved)
        bestStage = max(1, UserDefaults.standard.integer(forKey: "puzzle.best"))
        clearedStages = UserDefaults.standard.integer(forKey: "puzzle.cleared")
    }

    var remainingWeights: [GameWeight] {
        stage.weights.filter { item in !placed.contains { $0.weight.id == item.id } }
    }

    var leftMoment: Int {
        placed.filter { $0.side == .left }.reduce(0) { $0 + $1.moment }
    }

    var rightMoment: Int {
        placed.filter { $0.side == .right }.reduce(0) { $0 + $1.moment }
    }

    var difference: Int { abs(leftMoment - rightMoment) }

    var isComplete: Bool {
        remainingWeights.isEmpty && !placed.isEmpty && difference == 0
    }

    func select(_ weight: GameWeight) {
        selectedWeightID = selectedWeightID == weight.id ? nil : weight.id
    }

    func place(on side: BeamSide, distance: Int) {
        guard let id = selectedWeightID,
              let weight = remainingWeights.first(where: { $0.id == id }) else {
            removeLast(on: side, distance: distance)
            return
        }

        placed.append(PlacedWeight(weight: weight, side: side, distance: distance))
        selectedWeightID = nil

        if isComplete {
            clearedStages += 1
            bestStage = max(bestStage, stage.number)
            defaults.set(clearedStages, forKey: "puzzle.cleared")
            defaults.set(bestStage, forKey: "puzzle.best")
        }
    }

    func removeLast(on side: BeamSide, distance: Int) {
        guard let item = placed.last(where: { $0.side == side && $0.distance == distance }) else { return }
        placed.removeAll { $0.id == item.id }
    }

    func reset() {
        placed.removeAll()
        selectedWeightID = nil
    }

    func advance() {
        let next = stage.number + 1
        defaults.set(next, forKey: stageKey)
        stage = PuzzleStage.make(number: next)
        reset()
    }
}
