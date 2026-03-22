import AppKit
import ApplicationServices

@MainActor
final class AccessibilityChecker {
    private var pollTimer: Timer?
    var onAccessGranted: (() -> Void)?

    var isAccessibilityGranted: Bool {
        AXIsProcessTrusted()
    }

    func checkAndPrompt() {
        if isAccessibilityGranted {
            onAccessGranted?()
            return
        }

        // Just start polling, the menu bar shows the status
        startPolling()
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func relaunch() {
        let url = Bundle.main.bundleURL
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-n", url.path]
        try? task.run()
        NSApplication.shared.terminate(nil)
    }

    private func startPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if AXIsProcessTrusted() {
                    self?.pollTimer?.invalidate()
                    self?.pollTimer = nil
                    self?.onAccessGranted?()
                }
            }
        }
    }

    func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }
}
