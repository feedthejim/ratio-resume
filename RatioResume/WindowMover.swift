import AppKit
import ApplicationServices
import CoreGraphics

@MainActor
final class WindowMover {

    func restore(entries: [WindowEntry], to profile: DisplayProfile) {
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated
        }

        for entry in entries {
            guard let app = apps.first(where: { $0.bundleIdentifier == entry.bundleId }) else {
                continue
            }

            let screenIndex = entry.screenIndex < profile.screens.count ? entry.screenIndex : 0
            let screen = profile.screens[screenIndex]

            // Restore using full display bounds (Quartz coordinates)
            var w = CGFloat(entry.wRatio) * screen.width
            var h = CGFloat(entry.hRatio) * screen.height
            var x = screen.x + CGFloat(entry.xRatio) * screen.width
            var y = screen.y + CGFloat(entry.yRatio) * screen.height

            // Clamp to usable area (excludes menu bar and dock)
            w = min(w, screen.usableWidth)
            h = min(h, screen.usableHeight)
            x = max(screen.usableX, min(x, screen.usableX + screen.usableWidth - w))
            y = max(screen.usableY, min(y, screen.usableY + screen.usableHeight - h))

            guard let axWindow = findWindow(
                app: app, windowId: entry.windowId, windowIndex: entry.windowIndex
            ) else { continue }

            log.info("restoring \(entry.bundleId) to (\(Int(x)), \(Int(y)), \(Int(w))x\(Int(h)))")
            AXHelpers.setPosition(of: axWindow, to: CGPoint(x: x, y: y))
            AXHelpers.setSize(of: axWindow, to: CGSize(width: w, height: h))
        }
    }

    // MARK: - Private

    private func findWindow(app: NSRunningApplication, windowId: UInt32, windowIndex: Int) -> AXUIElement? {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        guard let axWindows = AXHelpers.getWindows(of: axApp) else { return nil }

        if windowId != 0 {
            let cgWindows = AXHelpers.cgWindowList(for: app.processIdentifier)
            for axWindow in axWindows {
                guard let position = AXHelpers.getPosition(of: axWindow),
                      let size = AXHelpers.getSize(of: axWindow) else { continue }

                let matchedId = AXHelpers.findCGWindowId(
                    pid: app.processIdentifier, position: position, size: size, in: cgWindows
                )
                if matchedId == windowId {
                    return axWindow
                }
            }
        }

        guard windowIndex < axWindows.count else { return nil }
        return axWindows[windowIndex]
    }
}
