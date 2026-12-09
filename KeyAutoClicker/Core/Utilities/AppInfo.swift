//
//  AppInfo.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/9/25.
//

import Foundation

struct AppInfo {
    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? String(localized: "Unknown", comment: "Fallback when the app version or build number is unavailable.")
    }
    
    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String
            ?? String(localized: "Unknown", comment: "Fallback when the app version or build number is unavailable.")
    }
    
    static var fullVersionString: String {
        "v\(appVersion) (\(buildNumber))"
    }
}
