# RatioResume

A macOS menu bar app that proportionally adapts your window layout when you switch displays.

```
  ┌──── 27" ultrawide ─────────────────┐     ┌─── 14" laptop ───┐
  │ ┌─────────┐  ┌────────────────────┐│     │ ┌────┐ ┌────────┐│
  │ │ Slack   │  │      VS Code       ││ --> │ │Slk │ │VS Code ││
  │ │  (30%)  │  │       (70%)        ││     │ │30% │ │  70%   ││
  │ └─────────┘  └────────────────────┘│     │ └────┘ └────────┘│
  └────────────────────────────────────┘     └──────────────────┘
```

When you unplug your external monitor or change display resolution, macOS piles all your windows on top of each other. RatioResume fixes this by taking your current window layout and proportionally mapping it to the new screen size, instantly.

## How it works

1. Runs silently in your menu bar
2. Continuously tracks all window positions as ratios (0.0-1.0) of screen bounds
3. When the display changes (resolution switch, monitor plug/unplug), it takes the current ratios and applies them to the new screen dimensions
4. Windows are clamped to stay within the usable area (respecting menu bar and dock)

A window using the left 40% of your ultrawide will use the left 40% of your laptop screen. No configuration needed.

## Install

### Build from source

Requires Xcode 15+ and macOS 14 Sonoma or later.

```bash
git clone https://github.com/feedthejim/ratio-resume.git
cd ratio-resume
make build
make install   # copies to /Applications
```

Then launch "RatioResume" from Spotlight, Raycast, or the Applications folder.

### First launch

RatioResume needs **Accessibility permission** to read and move windows. The menu bar icon will show the status and a button to open System Settings if permission isn't granted.

## Usage

Once running, you'll see a small icon in your menu bar. The app works automatically.

**Menu bar options:**
- Accessibility status and settings link (when not granted)
- Current display profile (e.g., "3008x1692")
- **Restore Layout**: manually re-apply proportional positioning
- **Start at Login**: toggle launch at login
- **Quit**

## Architecture

```
RatioResume/
  RatioResumeApp.swift          App entry point, menu bar UI, wiring
  Models.swift                  WindowEntry, DisplayProfile
  DisplayProfileManager.swift   Detects displays, fires on change
  WindowTracker.swift           Polls window positions via Accessibility API
  WindowMover.swift             Restores windows from ratios with clamping
  AXHelpers.swift               Shared Accessibility API utilities
  AccessibilityChecker.swift    Permission check, settings link, relaunch
  Log.swift                     Debug logging (file output in DEBUG builds only)
```

**Key design decisions:**
- All coordinate math uses Quartz coordinates (origin top-left, Y down) to match the Accessibility API
- Window identity uses `CGWindowID` for stability across focus changes, with fallback to window index
- Display change callback uses a top-level C function for correct register/unregister pairing
- 0.3s debounce on display changes to let macOS settle before adapting

## Known limitations

- Only tracks windows in the current Space (macOS Accessibility API limitation)
- Full-screen and minimized windows are skipped
- No animation during restoration

## Requirements

- macOS 14 Sonoma or later
- Accessibility permission

## License

MIT
