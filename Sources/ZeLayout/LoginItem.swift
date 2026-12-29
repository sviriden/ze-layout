import AppKit
import ServiceManagement

/// Launch at login: the app's own entry in System Settings → General → Login Items.
enum LoginItem {
    private static var service: SMAppService { .mainApp }

    static var isOn: Bool { service.status == .enabled }

    /// Turns the entry on or off. When the user has forbidden it in System Settings, only the
    /// user can allow it again, so that page opens instead of an error.
    static func set(_ on: Bool) throws {
        guard on else { return try service.unregister() }
        do {
            try service.register()
        } catch where service.status == .requiresApproval {}
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    /// Whether the system started the app at login rather than the user. The answer is in the
    /// event that opened the app, so it is only there in `applicationDidFinishLaunching`.
    static var startedApp: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent else { return false }
        return event.eventID == kAEOpenApplication
            && event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
