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
    private let layoutStore = LayoutStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        updateProfileLabel()

        accessibilityChecker.onAccessGranted = { [weak self] in
            self?.startTracking()
        }
        accessibilityChecker.checkAndPrompt()
    }

    func applicationWillTerminate(_ notification: Notification) {
        windowTracker.stop()
        displayProfileManager.stop()
    }

    func restoreCurrentLayout() {
        guard let profile = displayProfileManager.currentProfile,
              let stored = layoutStore.layout(for: profile.id) else { return }
        windowMover.restore(entries: stored.windows, to: profile)
    }

    // MARK: - Private

    private func startTracking() {
        isTracking = true

        // Set up window tracker
        windowTracker.displayProfile = displayProfileManager.currentProfile
        windowTracker.onLayoutChanged = { [weak self] entries in
            guard let self, let profileId = self.displayProfileManager.currentProfile?.id else { return }
            self.layoutStore.save(entries: entries, profileId: profileId)
        }
        windowTracker.start()

        // Set up display profile change handler
        displayProfileManager.onProfileChanged = { [weak self] newProfile, oldProfile in
            guard let self else { return }

            // Save current layout under old profile before switching
            if let oldProfile {
                let currentEntries = self.windowTracker.snapshot()
                self.layoutStore.save(entries: currentEntries, profileId: oldProfile.id)
            }

            // Update tracker's display profile
            self.windowTracker.displayProfile = newProfile
            self.updateProfileLabel()

            // Restore layout for new profile
            if let stored = self.layoutStore.layout(for: newProfile.id) {
                // Delay slightly to let macOS finish its own rearrangement
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.windowMover.restore(entries: stored.windows, to: newProfile)
                }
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
