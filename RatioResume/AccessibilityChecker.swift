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

        promptForAccess()
        startPolling()
    }

    private func promptForAccess() {
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Required"
        alert.informativeText = "RatioResume needs Accessibility permission to read and move windows. Click \"Open Settings\" to grant access, then re-enable RatioResume in the list."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Quit")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        } else {
            NSApplication.shared.terminate(nil)
        }
    }

    private func startPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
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
