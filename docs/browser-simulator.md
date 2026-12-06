# Browser-operated iOS Simulator

This workflow builds the app on a temporary GitHub-hosted macOS runner, boots an actual iPhone 17 Pro Simulator, and exposes its screen and touch controls through a temporary HTTPS URL.

The browser bridge uses Facebook's idb tooling to capture Simulator screenshots and synthesize taps and swipes. It does not expose the Mac desktop or an unrestricted shell.

## One-time setup

1. Open the repository's **Settings**.
2. Open **Secrets and variables → Actions**.
3. Select **New repository secret**.
4. Set the name to `SIMULATOR_WEB_PASSWORD`.
5. Set a strong password with at least 20 characters. Keep it private.

The repository is public, so do not put the password in workflow inputs, source files, issues, or logs. The temporary URL is protected by HTTP Basic Authentication and is only useful while the workflow is running.

## Start a session

1. Open the repository's **Actions** tab.
2. Select **Browser iOS Simulator**.
3. Select **Run workflow** and choose 10, 20, 30, or 45 minutes.
4. Wait for the workflow to build and start the Simulator.
5. Open the browser link in the workflow run summary.
6. Sign in with username `simulator` and the password stored in `SIMULATOR_WEB_PASSWORD`.
7. Tap **ゲームをスタートする** in the Simulator image. Then tap or drag directly on the image; the blue weights can be moved with a swipe.

The page refreshes the real Simulator screen periodically. Gestures are sent to the same running iOS Simulator through idb.

## Stop a session early

Open **Actions → Stop Browser Simulator → Run workflow**. The active browser Simulator workflow is cancelled, which ends the tunnel and destroys the temporary runner. Every session also stops automatically when its selected duration expires.

## Screenshots

The workflow uploads before-session and after-session screenshots as the artifact **PhysicsPuzzle-Browser-Simulator-Screenshots**.

## Notes

- This is a temporary session, not an always-on Mac. No paid Mac hosting is used.
- The browser URL is temporary and expires with the workflow.
- The bridge only exposes the Simulator screenshot, app launch, Home action, tap, and swipe endpoints.
- Apple documents that enabling Remote Management with the `kickstart` command can leave Screen Sharing view-only. This implementation therefore uses idb's Simulator-specific UI automation rather than relying on macOS VNC control.
