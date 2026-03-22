# Contributing to RatioResume

## Setup

1. Clone the repo
2. Open `RatioResume.xcodeproj` in Xcode, or build from the command line:

```bash
make build
```

The project uses ad-hoc code signing (`CODE_SIGN_IDENTITY = "-"`), so no Apple Developer account is needed to build or run.

## Development workflow

```bash
make run      # Build and launch (Debug)
make rerun    # Relaunch without rebuilding (preserves accessibility permission)
make install  # Build Release and install to /Applications
```

**Accessibility permission**: the app requires Accessibility access to function. After a rebuild, macOS may revoke the permission since the binary changed. Use `make rerun` to relaunch without rebuilding during development. The menu bar shows the current permission status.

## Testing

There are no automated tests yet. To test manually:

1. Run the app and grant Accessibility permission
2. Arrange several windows (browsers, editors, Terminal)
3. Go to **System Settings > Displays** and change the resolution
4. Verify windows proportionally reposition to the new resolution
5. Switch back and verify they adapt again

Debug logs (DEBUG builds only) are written to:
```
~/Library/Application Support/RatioResume/debug.log
```

## Architecture

The app has a simple pipeline:

- **WindowTracker** polls window positions every 3s via the Accessibility API, storing them as ratios (0.0-1.0) of screen bounds
- **DisplayProfileManager** listens for display changes via `CGDisplayRegisterReconfigurationCallback`
- On change, **WindowMover** takes the last known ratios and applies them to the new screen dimensions, clamping to the usable area

All coordinate math uses Quartz coordinates (origin top-left, Y down) to match the Accessibility API. Do not mix in NSScreen/Cocoa coordinates without converting.

## Pull requests

- Keep changes focused
- Test with at least two different display resolutions before submitting
- Update the README if behavior changes
