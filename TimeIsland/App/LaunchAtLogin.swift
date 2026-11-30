import Foundation
import ServiceManagement

/// Thin wrapper around SMAppService so the UI never sees ServiceManagement errors.
enum LaunchAtLogin {

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static var isRegistered: Bool {
        SMAppService.mainApp.status != .notRegistered
    }

    static var statusText: String {
        switch SMAppService.mainApp.status {
        case .enabled:          return "已开启"
        case .notRegistered:    return "未开启"
        case .requiresApproval: return "等待系统批准"
        case .notFound:         return "未找到应用"
        @unknown default:       return "未知状态"
        }
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        // Idempotent: calling register() when already registered throws.
        if (SMAppService.mainApp.status == .enabled) == enabled { return true }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            NSLog("[TI] launch-at-login %@ failed: %@",
                  enabled ? "register" : "unregister", error.localizedDescription)
            return false
        }
    }
}
