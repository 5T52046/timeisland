import AppKit

/// Screen/notch measurements. Everything is derived at runtime; nothing is
/// hard-coded to one Mac model.
enum NotchMetrics {

    /// Prefer a display that actually has a camera housing (safe area on top).
    static func targetScreen() -> NSScreen {
        if let notch = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notch
        }
        return NSScreen.main ?? NSScreen.screens.first!
    }

    /// Physical notch width = full width minus the two menu-bar "ears".
    static func notchWidth(for screen: NSScreen) -> CGFloat {
        if let left = screen.auxiliaryTopLeftArea,
           let right = screen.auxiliaryTopRightArea,
           left.width > 0, right.width > 0 {
            return max(120, screen.frame.width - left.width - right.width)
        }
        return 185
    }

    /// Height of the menu bar / notch band.
    static func bandHeight(for screen: NSScreen) -> CGFloat {
        let safe = screen.safeAreaInsets.top
        return safe > 0 ? safe : max(24, screen.visibleFrame.maxY == screen.frame.maxY ? 24 : screen.frame.maxY - screen.visibleFrame.maxY)
    }

    static func hasNotch(_ screen: NSScreen) -> Bool {
        screen.safeAreaInsets.top > 0
    }
}
