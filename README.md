# Physics Puzzle — Fresh SwiftUI implementation

This repository contains a newly implemented native SwiftUI balance puzzle game.

## Implementation boundary
- The app source is newly authored in `PuzzleGame/PuzzleGame.swift`.
- Previous app source files and the previous view/model/physics implementation are removed from the Xcode target and repository.
- The Xcode project shell retains the existing bundle identifier so this replacement can be installed as an update to the same app identity.
- GitHub Actions remains the build and unsigned IPA packaging environment; it does not participate in app layout.

## Game
- Place each weight on a distance slot on the left or right side.
- Moment = mass × distance.
- Complete the round when all weights are placed and left/right moments match.
- Includes game, hints, and records tabs.
- Progress is stored locally with AppStorage.

## Build
GitHub Actions builds the iOS Simulator target and an unsigned iPhone IPA with Xcode 26. Install the IPA only after signing it with AltStore or another supported signing method.
