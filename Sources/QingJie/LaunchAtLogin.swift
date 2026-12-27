import Foundation
import ServiceManagement

enum LaunchAtLogin {
    static var status: SMAppService.Status {
        SMAppService.mainApp.status
    }

    static var isEnabled: Bool {
        status == .enabled
    }

    /// True when the login item is active, or registered and only waiting for
    /// the user's approval in System Settings.
    static var isOn: Bool {
        let current = status
        return current == .enabled || current == .requiresApproval
    }

    static var requiresApproval: Bool {
        status == .requiresApproval
    }

    /// Registers or unregisters the main app as a login item.
    /// The app must be a normal .app bundle signed with a stable identifier.
    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    static func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
