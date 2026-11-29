import AppKit
import SwiftUI

/// Poise brand colour tokens. HEX values are fixed by the brand guide; do not change them.
enum Theme {
    static let ink      = dynamic(light: 0xF6F5F9, dark: 0x0C0B10) // main background
    static let graphite = dynamic(light: 0xFFFFFF, dark: 0x18161E) // surfaces and panels
    static let smoke    = dynamic(light: 0xE6E3EE, dark: 0x2A2733) // borders and separators
    static let violet   = dynamic(light: 0x7C5CFA, dark: 0x8B6BFF) // primary accent
    static let lilac    = dynamic(light: 0x7C5CFA, dark: 0xC4A8FF) // highlights and symbols
    static let pink     = dynamic(light: 0xD6409F, dark: 0xFF8AD0) // secondary accent, "poor" state
    static let paper    = Color(nsColor: rgb(0xF6F5F9))            // light surfaces

    static var pinkNSColor: NSColor { nsDynamic(light: 0xD6409F, dark: 0xFF8AD0) }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: nsDynamic(light: light, dark: dark))
    }

    private static func nsDynamic(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? rgb(dark) : rgb(light)
        }
    }

    private static func rgb(_ hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
