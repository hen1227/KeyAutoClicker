//
//  HeroTimingPanel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/5/26.
//

import SwiftUI

/// Prominent Delay + CPS panel rendered at the top of the macro editor.
/// Large monospaced numeric fields make timing the visual hero of the form.
struct HeroTimingPanel: View {
    @Binding var delayText: String
    @Binding var cpsText: String
    let onCommit: () -> Void

    @Environment(\.macroAccent) private var accent

    var body: some View {
        HStack(spacing: 0) {
            field(
                label: "Delay",
                unit: "ms",
                text: $delayText,
                accessibilityIdentifier: "Delay Field"
            )

            Divider()
                .frame(height: 56)
                .padding(.horizontal, 24)

            field(
                label: "CPS",
                unit: "max 30",
                text: $cpsText,
                accessibilityIdentifier: nil
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(accent.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(accent.opacity(0.45), lineWidth: 1)
        )
    }

    private func field(
        label: LocalizedStringKey,
        unit: LocalizedStringKey,
        text: Binding<String>,
        accessibilityIdentifier: String?
    ) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundStyle(accent)

            TextField("", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 30, weight: .semibold, design: .monospaced))
                .multilineTextAlignment(.center)
                .frame(width: 120)
                .onSubmit(onCommit)
                .accessibilityIdentifier(accessibilityIdentifier ?? "")

            Rectangle()
                .fill(accent.opacity(0.5))
                .frame(width: 100, height: 1)

            Text(unit)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
