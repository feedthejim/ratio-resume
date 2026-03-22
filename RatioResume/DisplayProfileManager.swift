import Foundation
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
        pointer = Unmanaged.passUnretained(self).toOpaque()
        CGDisplayRegisterReconfigurationCallback(displayReconfigurationCallback, pointer)
    }

    func stop() {
        CGDisplayRemoveReconfigurationCallback(displayReconfigurationCallback, pointer)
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }

    private func checkProfileChange() {
        let newProfile = Self.detectProfile()
        let oldProfile = currentProfile

        guard newProfile.id != oldProfile?.id else { return }

        currentProfile = newProfile
        onProfileChanged?(newProfile, oldProfile)
    }

    static func detectProfile() -> DisplayProfile {
        var displayCount: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displayCount)

        var displays = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        CGGetActiveDisplayList(displayCount, &displays, &displayCount)

        var screenInfos: [(width: Int, height: Int, x: CGFloat, y: CGFloat)] = []
        for display in displays {
            let bounds = CGDisplayBounds(display)
            screenInfos.append((
                width: Int(bounds.width),
                height: Int(bounds.height),
                x: bounds.origin.x,
                y: bounds.origin.y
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
                height: CGFloat(info.height)
            )
        }

        return DisplayProfile(id: profileId, screens: screens)
    }
}
