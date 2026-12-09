//
//  SettingsSectionHeader.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import SwiftUI

struct SettingsSectionHeader: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.headline)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 4)
            .padding(.bottom, 0)
    }
}
