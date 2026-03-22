import AppKit
import CoreGraphics

// C function used as the display reconfiguration callback.
// Must be a top-level function (not a closure) so the same pointer
// can be passed to both Register and Remove.
private func displayReconfigurationCallback(
    _ display: CGDirectDisplayID,
    _ flags: CGDisplayChangeSummaryFlags,
    _ userInfo: UnsafeMutableRawPointer?
) {
    guard flags.rawValue & CGDisplayChangeSummaryFlags.beginConfigurationFlag.rawValue == 0 else {
        return
    }
    guard let userInfo else { return }
    let manager = Unmanaged<DisplayProfileManager>.fromOpaque(userInfo).takeUnretainedValue()
    manager.handleDisplayChange()
}

@MainActor
final class DisplayProfileManager {
    private(set) var currentProfile: DisplayProfile?
    var onProfileChanged: ((DisplayProfile, DisplayProfile?) -> Void)?

    private var debounceWork: DispatchWorkItem?
    private var pointer: UnsafeMutableRawPointer?

    init() {
        currentProfile = Self.detectProfile()
    }

    func start() {
        pointer = Unmanaged.passRetained(self).toOpaque()
        CGDisplayRegisterReconfigurationCallback(displayReconfigurationCallback, pointer)
    }

    func stop() {
        CGDisplayRemoveReconfigurationCallback(displayReconfigurationCallback, pointer)
        if let pointer {
            Unmanaged<DisplayProfileManager>.fromOpaque(pointer).release()
        }
        pointer = nil
    }

    nonisolated func handleDisplayChange() {
        DispatchQueue.main.async { [weak self] in
            self?.debouncedProfileCheck()
        }
    }

    private func debouncedProfileCheck() {
        debounceWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.checkProfileChange()
        }
        debounceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    private func checkProfileChange() {
        let newProfile = Self.detectProfile()
        let oldProfile = currentProfile

        guard newProfile.id != oldProfile?.id else {
            log.debug("display reconfigured but profile unchanged (\(newProfile.id))")
            return
        }

        log.info("profile changed: '\(oldProfile?.id ?? "none")' -> '\(newProfile.id)'")
        currentProfile = newProfile
        onProfileChanged?(newProfile, oldProfile)
    }

    static func detectProfile() -> DisplayProfile {
        var displayCount: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displayCount)

        var displays = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        CGGetActiveDisplayList(displayCount, &displays, &displayCount)

        // Primary screen height for Cocoa → Quartz coordinate conversion
        let primaryHeight = CGDisplayBounds(CGMainDisplayID()).height

        struct RawScreenInfo {
            let width: Int
            let height: Int
            let x: CGFloat
            let y: CGFloat
            let usableX: CGFloat
            let usableY: CGFloat
            let usableWidth: CGFloat
            let usableHeight: CGFloat
        }

        var screenInfos: [RawScreenInfo] = []
        for display in displays {
            let bounds = CGDisplayBounds(display)

            // Find matching NSScreen by comparing origin (converted to Quartz)
            var usableRect = bounds // fallback to full bounds
            for nsScreen in NSScreen.screens {
                let cocoaFrame = nsScreen.frame
                let quartzScreenY = primaryHeight - cocoaFrame.maxY
                if abs(bounds.origin.x - cocoaFrame.origin.x) < 1 &&
                   abs(bounds.origin.y - quartzScreenY) < 1 {
                    // Convert visibleFrame (Cocoa) to Quartz coordinates
                    let vf = nsScreen.visibleFrame
                    usableRect = CGRect(
                        x: vf.origin.x,
                        y: primaryHeight - vf.maxY,
                        width: vf.width,
                        height: vf.height
                    )
                    break
                }
            }

            screenInfos.append(RawScreenInfo(
                width: Int(bounds.width),
                height: Int(bounds.height),
                x: bounds.origin.x,
                y: bounds.origin.y,
                usableX: usableRect.origin.x,
                usableY: usableRect.origin.y,
                usableWidth: usableRect.width,
                usableHeight: usableRect.height
            ))
        }

        let sorted = screenInfos.sorted { a, b in
            if a.width != b.width { return a.width < b.width }
            return a.height < b.height
        }

        let profileId = sorted.map { "\($0.width)x\($0.height)" }.joined(separator: "+")

        let sortedByPosition = screenInfos.sorted { $0.x < $1.x }
        let screens = sortedByPosition.enumerated().map { index, info in
            DisplayProfile.ScreenInfo(
                index: index,
                x: info.x,
                y: info.y,
                width: CGFloat(info.width),
                height: CGFloat(info.height),
                usableX: info.usableX,
                usableY: info.usableY,
                usableWidth: info.usableWidth,
                usableHeight: info.usableHeight
            )
        }

        log.info("detected profile '\(profileId)' with \(screens.count) screen(s)")
        return DisplayProfile(id: profileId, screens: screens)
    }
}
