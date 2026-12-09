//
//  EdgeLimitsGrid.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import SwiftUI

/// Compact screen-shaped picker for edge-limit zones. The outer border
/// represents the screen's edges; tap any side or corner to toggle that zone.
/// The inner area is the "safe" region.
struct EdgeLimitsGrid: View {
    @Binding var limits: EdgeLimits

    @Environment(\.macroAccent) private var accent

    private let cornerSize: CGFloat = 18
    private let edgeThickness: CGFloat = 12
    private let totalSize = CGSize(width: 130, height: 86)

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                cell(for: .topLeft, label: "◤")
                    .frame(width: cornerSize, height: cornerSize)
                cell(for: .top, label: "▲")
                    .frame(maxWidth: .infinity)
                    .frame(height: cornerSize)
                cell(for: .topRight, label: "◥")
                    .frame(width: cornerSize, height: cornerSize)
            }
            HStack(spacing: 2) {
                cell(for: .left, label: "◀")
                    .frame(width: cornerSize)
                    .frame(maxHeight: .infinity)
                safeCenter()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                cell(for: .right, label: "▶")
                    .frame(width: cornerSize)
                    .frame(maxHeight: .infinity)
            }
            HStack(spacing: 2) {
                cell(for: .bottomLeft, label: "◣")
                    .frame(width: cornerSize, height: cornerSize)
                cell(for: .bottom, label: "▼")
                    .frame(maxWidth: .infinity)
                    .frame(height: cornerSize)
                cell(for: .bottomRight, label: "◢")
                    .frame(width: cornerSize, height: cornerSize)
            }
        }
        .frame(width: totalSize.width, height: totalSize.height)
    }

    private func cell(for zone: EdgeZone, label: String) -> some View {
        let enabled = limits.isZoneEnabled(zone)
        return Button(action: {
            limits.setZone(zone, enabled: !enabled)
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 3)
                    .fill(enabled ? accent.opacity(0.85) : Color.gray.opacity(0.18))
                Text(label)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(enabled ? .white : .secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("Edge Zone \(zone.rawValue)")
        .accessibilityLabel(
            enabled
                ? String(localized: "Enabled zone: \(zone.displayName)", comment: "Accessibility label for an enabled edge-limit zone.")
                : String(localized: "Disabled zone: \(zone.displayName)", comment: "Accessibility label for a disabled edge-limit zone.")
        )
        .help(
            enabled
                ? String(localized: "Stops macro when cursor reaches zone: \(zone.displayName)", comment: "Help text for an enabled edge-limit zone.")
                : String(localized: "Ignored edge-limit zone: \(zone.displayName)", comment: "Help text for a disabled edge-limit zone.")
        )
    }

    private func safeCenter() -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(Color.gray.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(Color.gray.opacity(0.18), lineWidth: 0.5)
            )
            .accessibilityHidden(true)
    }
}
