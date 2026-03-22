import SwiftUI
import ServiceManagement

@main
struct RatioResumeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(appDelegate: appDelegate)
        } label: {
            Image(systemName: "rectangle.on.rectangle")
        }
    }
}

struct MenuBarView: View {
    @ObservedObject var appDelegate: AppDelegate
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        if !appDelegate.isTracking {
            Label("Accessibility Not Granted", systemImage: "exclamationmark.triangle")

            Button("Open Accessibility Settings...") {
                AccessibilityChecker.openAccessibilitySettings()
            }

            Button("Relaunch") {
                AccessibilityChecker.relaunch()
            }

            Divider()
        }

        Text(appDelegate.currentProfileLabel)
            .disabled(true)

        Divider()

        Button("Restore Layout") {
            appDelegate.restoreCurrentLayout()
        }
        .disabled(!appDelegate.isTracking)

        Divider()

        Toggle("Start at Login", isOn: $launchAtLogin)
            .onChange(of: launchAtLogin) { _, newValue in
                do {
                    if newValue {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                } catch {
                    print("RatioResume: Failed to update login item: \(error)")
                    launchAtLogin = !newValue
                }
            }

        Button("Quit RatioResume") {
            NSApplication.shared.terminate(nil)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var currentProfileLabel = "No display detected"
    @Published var isTracking = false

    private let accessibilityChecker = AccessibilityChecker()
    private let displayProfileManager = DisplayProfileManager()
    private let windowTracker = WindowTracker()
    private let windowMover = WindowMover()

    // The last snapshot before a display change, used to adapt to the new screen
    private var lastSnapshot: [WindowEntry] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppLog.write("app launched, AX trusted: \(AXIsProcessTrusted())")
        updateProfileLabel()

        accessibilityChecker.onAccessGranted = { [weak self] in
            AppLog.write("accessibility granted, starting tracking")
            self?.startTracking()
        }
        accessibilityChecker.checkAndPrompt()
    }

    func applicationWillTerminate(_ notification: Notification) {
        windowTracker.stop()
        displayProfileManager.stop()
    }

    func restoreCurrentLayout() {
        guard let profile = displayProfileManager.currentProfile, !lastSnapshot.isEmpty else { return }
        windowMover.restore(entries: lastSnapshot, to: profile)
    }

    // MARK: - Private

    private func startTracking() {
        isTracking = true
        AppLog.write("tracking started, profile: \(displayProfileManager.currentProfile?.id ?? "none")")

        // Keep a running snapshot of current window positions as ratios
        windowTracker.displayProfile = displayProfileManager.currentProfile
        windowTracker.onLayoutChanged = { [weak self] entries in
            self?.lastSnapshot = entries
        }
        windowTracker.start()

        // On display change: take the last known ratios and apply them to the new screen
        displayProfileManager.onProfileChanged = { [weak self] newProfile, _ in
            guard let self else { return }

            let snapshot = self.lastSnapshot
            AppLog.write("PROFILE CHANGED -> '\(newProfile.id)', adapting \(snapshot.count) windows")

            self.windowTracker.displayProfile = newProfile
            self.updateProfileLabel()

            if !snapshot.isEmpty {
                self.windowMover.restore(entries: snapshot, to: newProfile)
                AppLog.write("restore complete")
            }
        }
        displayProfileManager.start()
    }

    private func updateProfileLabel() {
        guard let profile = displayProfileManager.currentProfile else {
            currentProfileLabel = "No display detected"
            return
        }
        let resolutions = profile.screens.map { "\(Int($0.width))x\(Int($0.height))" }
        currentProfileLabel = resolutions.joined(separator: " + ")
    }
}
