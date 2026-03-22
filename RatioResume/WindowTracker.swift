import AppKit
import ApplicationServices
import CoreGraphics

@MainActor
final class WindowTracker {
    private var timer: Timer?
    private var previousEntries: [WindowEntry] = []

    var onLayoutChanged: (([WindowEntry]) -> Void)?
    var displayProfile: DisplayProfile?

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.poll()
            }
        }
        poll()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func snapshot() -> [WindowEntry] {
        guard let profile = displayProfile else { return [] }

        let cgWindows = AXHelpers.cgWindowList()
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated
        }

        var entries: [WindowEntry] = []

        for app in apps {
            guard let bundleId = app.bundleIdentifier else { continue }
            let pid = app.processIdentifier
            let axApp = AXUIElementCreateApplication(pid)

            guard let axWindows = AXHelpers.getWindows(of: axApp) else { continue }

            for (windowIndex, axWindow) in axWindows.enumerated() {
                if AXHelpers.getBool(kAXMinimizedAttribute, of: axWindow) == true { continue }
                if AXHelpers.getBool("AXFullScreen", of: axWindow) == true { continue }

                guard let position = AXHelpers.getPosition(of: axWindow),
                      let size = AXHelpers.getSize(of: axWindow) else { continue }

                guard size.width > 50 && size.height > 50 else { continue }
                guard let screenInfo = findScreen(for: position, in: profile) else { continue }

                // Normalize against full display bounds (Quartz coordinates)
                let xRatio = Double((position.x - screenInfo.x) / screenInfo.width)
                let yRatio = Double((position.y - screenInfo.y) / screenInfo.height)
                let wRatio = Double(size.width / screenInfo.width)
                let hRatio = Double(size.height / screenInfo.height)

                let windowId = AXHelpers.findCGWindowId(
                    pid: pid, position: position, size: size, in: cgWindows
                )

                entries.append(WindowEntry(
                    bundleId: bundleId,
                    windowId: windowId,
                    windowIndex: windowIndex,
                    screenIndex: screenInfo.index,
                    xRatio: xRatio,
                    yRatio: yRatio,
                    wRatio: wRatio,
                    hRatio: hRatio
                ))
            }
        }

        return entries
    }

    // MARK: - Private

    private func poll() {
        let entries = snapshot()
        guard entries != previousEntries else { return }
        previousEntries = entries
        onLayoutChanged?(entries)
    }

    private func findScreen(for point: CGPoint, in profile: DisplayProfile) -> DisplayProfile.ScreenInfo? {
        for screen in profile.screens {
            let rect = CGRect(x: screen.x, y: screen.y, width: screen.width, height: screen.height)
            if rect.contains(point) {
                return screen
            }
        }
        return profile.screens.min(by: { a, b in
            let aDist = pow(point.x - (a.x + a.width / 2), 2) + pow(point.y - (a.y + a.height / 2), 2)
            let bDist = pow(point.x - (b.x + b.width / 2), 2) + pow(point.y - (b.y + b.height / 2), 2)
            return aDist < bDist
        })
    }
}
