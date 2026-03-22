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

struct DisplayProfile: Equatable {
    let id: String
    let screens: [ScreenInfo]

    struct ScreenInfo: Equatable {
        let index: Int
        // Full display bounds (Quartz coordinates)
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
        // Usable area excluding menu bar and dock (Quartz coordinates)
        let usableX: CGFloat
        let usableY: CGFloat
        let usableWidth: CGFloat
        let usableHeight: CGFloat
    }
}
