import AppKit
import ApplicationServices
import CoreGraphics

enum AXHelpers {

    static func getPosition(of element: AXUIElement) -> CGPoint? {
        var ref: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &ref)
        guard result == .success, let value = ref,
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        // swiftlint:disable:next force_cast
        guard AXValueGetValue(value as! AXValue, .cgPoint, &point) else { return nil }
        return point
    }

    static func getSize(of element: AXUIElement) -> CGSize? {
        var ref: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &ref)
        guard result == .success, let value = ref,
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        // swiftlint:disable:next force_cast
        guard AXValueGetValue(value as! AXValue, .cgSize, &size) else { return nil }
        return size
    }

    static func setPosition(of element: AXUIElement, to point: CGPoint) {
        var point = point
        guard let value = AXValueCreate(.cgPoint, &point) else { return }
        AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
    }

    static func setSize(of element: AXUIElement, to size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
    }

    static func getBool(_ attribute: String, of element: AXUIElement) -> Bool? {
        var ref: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &ref)
        guard result == .success, let value = ref else { return nil }
        return (value as? NSNumber)?.boolValue
    }

    static func getWindows(of app: AXUIElement) -> [AXUIElement]? {
        var ref: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &ref)
        guard result == .success, let windows = ref as? [AXUIElement] else { return nil }
        return windows
    }

    /// Get on-screen window info from CoreGraphics for stable window ID matching.
    static func cgWindowList(for pid: pid_t? = nil) -> [[String: Any]] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        if let pid {
            return list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid }
        }
        return list
    }

    /// Match an AX window to a CGWindowID by comparing PID + bounds.
    static func findCGWindowId(
        pid: pid_t,
        position: CGPoint,
        size: CGSize,
        in cgWindows: [[String: Any]]
    ) -> UInt32 {
        for cgWindow in cgWindows {
            guard let ownerPid = cgWindow[kCGWindowOwnerPID as String] as? Int32,
                  ownerPid == pid,
                  let boundsDict = cgWindow[kCGWindowBounds as String] as? [String: Any],
                  let cgRect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  let windowNumber = cgWindow[kCGWindowNumber as String] as? UInt32 else {
                continue
            }
            // 2px tolerance for rounding differences between AX and CG
            if abs(cgRect.origin.x - position.x) < 2 &&
               abs(cgRect.origin.y - position.y) < 2 &&
               abs(cgRect.width - size.width) < 2 &&
               abs(cgRect.height - size.height) < 2 {
                return windowNumber
            }
        }
        return 0
    }
}
