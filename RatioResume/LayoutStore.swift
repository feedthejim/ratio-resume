import Foundation

final class LayoutStore: @unchecked Sendable {
    private let fileURL: URL
    private let queue = DispatchQueue(label: "com.ratioresume.layoutstore")
    private var layouts: [String: StoredLayout] = [:]

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("RatioResume")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("layouts.json")
        loadSync()
    }

    func layout(for profileId: String) -> StoredLayout? {
        layouts[profileId]
    }

    func save(entries: [WindowEntry], profileId: String) {
        let layout = StoredLayout(
            profileId: profileId,
            timestamp: Date(),
            windows: entries
        )

        // Skip write if nothing changed
        if let existing = layouts[profileId], existing.windows == entries {
            return
        }

        layouts[profileId] = layout
        persistAsync()
    }

    // MARK: - Persistence

    private func loadSync() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let stored = try decoder.decode([String: StoredLayout].self, from: data)
            self.layouts = stored
        } catch {
            print("RatioResume: Failed to load layouts: \(error)")
        }
    }

    private func persistAsync() {
        let layouts = self.layouts
        let url = self.fileURL
        queue.async {
            do {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                encoder.outputFormatting = .prettyPrinted
                let data = try encoder.encode(layouts)
                try data.write(to: url, options: .atomic)
            } catch {
                print("RatioResume: Failed to save layouts: \(error)")
            }
        }
    }
}
