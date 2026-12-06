# Physics Puzzle — SwiftUI Foundation

This repository is a clean native iOS foundation built with SwiftUI.

## Current scope

- Native SwiftUI application entry point.
- Standard SwiftUI `TabView` for Game, Hints, and Records.
- Shared screen container that respects system safe areas.
- Background fills the screen; foreground content remains in the safe area.
- No web view, CSS layout, screen-size constants, or offset-based layout corrections.

The game mechanics are intentionally not included yet. First verify the layout on iPhone simulator sizes, including compact devices. Add gameplay only after the foundation is confirmed.

## Build

The GitHub Actions workflow installs XcodeGen, generates the Xcode project from `project.yml`, and builds for the iOS Simulator.

Bundle identifier: `com.rihiii.physicspuzzle`


## Browser-operated Simulator

For a temporary, password-protected browser session that displays and controls the real iOS Simulator, see [the setup guide](docs/browser-simulator.md). Start it from GitHub Actions using **Browser iOS Simulator**.
