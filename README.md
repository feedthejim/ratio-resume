# RatioResume

A macOS menu bar app that remembers your window layout and proportionally restores it when you switch displays.

```
  ┌──── 27" ultrawide ─────────────────┐     ┌─── 14" laptop ───┐
  │ ┌─────────┐  ┌────────────────────┐│     │ ┌────┐ ┌────────┐│
  │ │ Slack   │  │      VS Code       ││ --> │ │Slk │ │VS Code ││
  │ │  (30%)  │  │       (70%)        ││     │ │30% │ │  70%   ││
  │ └─────────┘  └────────────────────┘│     │ └────┘ └────────┘│
  └────────────────────────────────────┘     └──────────────────┘
```

When you unplug your external monitor, macOS piles all your windows on top of each other. RatioResume fixes this by tracking window positions as ratios (0.0-1.0) relative to screen bounds, then restoring them proportionally when your display changes.

## How it works

1. Runs silently in your menu bar
2. Every 3 seconds, snapshots all window positions as ratios of their screen
3. When you connect or disconnect a display, it detects the new "display profile"
4. Looks up the last layout you had for that profile and restores it proportionally

A window using the left 40% of your ultrawide will use the left 40% of your laptop screen.

## Install

### Build from source

Requires Xcode 15+ and macOS 14 Sonoma or later.

```bash
git clone https://github.com/feedthejim/ratio-resume.git
cd ratio-resume
make build
make run
```

Or open `RatioResume.xcodeproj` in Xcode and hit Run.

### First launch

RatioResume needs **Accessibility permission** to read and move windows. On first launch, it will prompt you to grant access in System Settings > Privacy & Security > Accessibility.

## Usage

Once running, you'll see a small icon in your menu bar. That's it: the app works automatically.

**Menu bar options:**
- Current display profile (e.g., "1470x956 + 3440x1440")
- **Restore Layout**: manually re-apply the saved layout for your current display
- **Start at Login**: toggle launch at login
- **Quit**

**Testing without an external monitor**: change your display resolution in System Settings > Displays. Each resolution is treated as a different display profile.

## Architecture

```
RatioResume/
  RatioResumeApp.swift          App entry point, menu bar UI, wiring
  Models.swift                  WindowEntry, StoredLayout, DisplayProfile
  DisplayProfileManager.swift   Detects displays, generates profile IDs, fires on change
  WindowTracker.swift           Polls window positions via Accessibility API
  WindowMover.swift             Restores windows from saved ratios
  LayoutStore.swift             JSON persistence to ~/Library/Application Support/
  AXHelpers.swift               Shared Accessibility API utilities
  AccessibilityChecker.swift    Permission check and prompt
```

**Key design decisions:**
- All coordinate math uses Quartz coordinates (origin top-left, Y down) to avoid the Cocoa/Quartz mismatch that breaks many window managers
- Window identity uses `CGWindowID` for stability across focus changes, with fallback to window index
- Layouts persist to `~/Library/Application Support/RatioResume/layouts.json`
- Disk writes only happen when the layout actually changes (diff-based)

## Known limitations

- Only tracks windows in the current Space (macOS Accessibility API limitation)
- Two monitors with identical resolutions share a profile (arrangement not distinguished)
- Full-screen and minimized windows are skipped
- No animation during restoration

## Requirements

- macOS 14 Sonoma or later
- Accessibility permission

## License

MIT
