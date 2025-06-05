//
//  NotificationPopup.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct NotificationPopup: View {
    let title: String
    let subtitle: String?
    let cps: String?
    let keybindString: String?
    let imageName: String?
    let height: CGFloat?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let imageName = imageName {
                Image(systemName: imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .foregroundColor(.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }

                HStack {
                    if let keybindString = keybindString {
                        Text("Trigger: \(keybindString)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    if(cps != nil && keybindString != nil) { Text(" | ").foregroundStyle(.secondary) }
                    if let cps = cps {
                        Text("\(cps) CPS")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding(12)
//        .background(.ultraThinMaterial)
        .background(.thinMaterial)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.45), lineWidth: 2)
        )
        .frame(height: height ?? 90)
    }
}
