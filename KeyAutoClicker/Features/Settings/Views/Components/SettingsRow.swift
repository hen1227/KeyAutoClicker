//
//  SettingsRow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import SwiftUI

struct SettingsRow<Content: View>: View {
    let title: String
    let subtitle: String?
    let icon: String?
    let content: Content
    
    init(title: String, subtitle: String? = nil, icon: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.content = content()
    }
    
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon)
                    .frame(width: 24, height: 24)
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            content
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 12)
    }
}
