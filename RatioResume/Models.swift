import Foundation
import CoreGraphics

struct WindowEntry: Codable, Equatable {
    let bundleId: String
    let windowId: UInt32 // CGWindowID
    let windowIndex: Int // Fallback identity
    let screenIndex: Int
    let xRatio: Double
    let yRatio: Double
    let wRatio: Double
    let hRatio: Double
}

struct StoredLayout: Codable {
    let profileId: String
    let timestamp: Date
    let windows: [WindowEntry]
}

struct DisplayProfile: Equatable {
    let id: String
    let screens: [ScreenInfo]

    struct ScreenInfo: Equatable {
        let index: Int
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
    }
}
