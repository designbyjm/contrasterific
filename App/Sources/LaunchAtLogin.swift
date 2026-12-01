import ServiceManagement

enum LaunchAtLogin {
    struct Status {
        var isEnabled: Bool
        var note: String?
    }

    static var status: Status {
        switch SMAppService.mainApp.status {
        case .enabled:
            return Status(isEnabled: true, note: nil)
        case .notRegistered:
            return Status(isEnabled: false, note: nil)
        case .notFound:
            return Status(
                isEnabled: false,
                note: "Launch at login needs the Contrasterific app. Run it from Xcode or the built app, not from a loose binary."
            )
        case .requiresApproval:
            return Status(
                isEnabled: false,
                note: "Approve Contrasterific in System Settings, General, Login Items."
            )
        @unknown default:
            return Status(isEnabled: false, note: nil)
        }
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
