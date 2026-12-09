//
//  QuickStartButton.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import SwiftUI

struct QuickStartButton: View {
    let icon: String
    let title: LocalizedStringKey
    let description: LocalizedStringKey
    let accessibilityID: String
    let color: Color
    let action: () -> Void

    init(
        icon: String,
        title: LocalizedStringKey,
        description: LocalizedStringKey,
        accessibilityID: String,
        color: Color,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.title = title
        self.description = description
        self.accessibilityID = accessibilityID
        self.color = color
        self.action = action
    }

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.95), color.opacity(0.65)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                        .shadow(color: color.opacity(0.35), radius: 6, x: 0, y: 3)

                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                HStack(spacing: 4) {
                    Text("Get started")
                        .font(.caption.weight(.semibold))
                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                        .offset(x: isHovered ? 3 : 0)
                }
                .foregroundColor(color)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isHovered ? color.opacity(0.55) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: isHovered ? color.opacity(0.22) : Color.black.opacity(0.05),
                radius: isHovered ? 10 : 4,
                x: 0,
                y: isHovered ? 5 : 2
            )
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityIdentifier(accessibilityID)
    }
}
