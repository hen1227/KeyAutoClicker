//
//  SettingsBridge.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import SwiftUI

struct SettingsBridge: View {
    @Environment(\.openSettings) private var openSettings
    let coordinator: AppCoordinatorProtocol

    var body: some View {
        EmptyView()
            .allowsHitTesting(false)
            .onAppear {
                coordinator.openSettingsHandler = { openSettings() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .openSettingsRequested)) { _ in
                openSettings()
            }
    }
}
