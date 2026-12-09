//
//  LaunchAtLoginManager.swift
//  KeyAutoClicker
//

import ServiceManagement

protocol LaunchAtLoginManaging {
    func setEnabled(_ enabled: Bool) throws
}

struct SystemLaunchAtLoginManager: LaunchAtLoginManaging {
    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
