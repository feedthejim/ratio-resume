import os.log
import Foundation

let log = Logger(subsystem: "com.ratioresume.app", category: "general")

enum AppLog {
    private static let logURL: URL? = {
        #if DEBUG
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("RatioResume")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("debug.log")
        #else
        return nil
        #endif
    }()

    static func write(_ message: String) {
        log.info("\(message)")
        #if DEBUG
        guard let logURL else { return }
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
        if let data = line.data(using: .utf8) {
            if let handle = try? FileHandle(forWritingTo: logURL) {
                handle.seekToEndOfFile()
                handle.write(data)
                handle.closeFile()
            } else {
                try? data.write(to: logURL)
            }
        }
        #endif
    }
}
