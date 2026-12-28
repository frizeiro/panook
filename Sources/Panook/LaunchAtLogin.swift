//
//  LaunchAtLogin.swift
//  Panook
//
//  Created by Felipe Frizeiro on 28/12/26.
//

import AppKit
import ServiceManagement

/// Opens Panook at login through `SMAppService`, the user-visible Login Items list in System Settings.
@MainActor
enum LaunchAtLogin {

    // MARK: - Internal Variables

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    // MARK: - Internal Methods

    /// Registers or unregisters the app. If macOS asks for approval, opens the Login Items settings.
    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Panook: could not change Launch at Login: \(error.localizedDescription)")
        }

        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
