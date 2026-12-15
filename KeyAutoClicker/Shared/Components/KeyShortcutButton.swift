//
//  KeyShortcutButton.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import SwiftUI
import AppKit

struct KeyShortcutButton: View {
    @Binding var shortcut: KeyShortcut
    var prominent: Bool = false
    var accessibilityIdentifier: String?

    @StateObject private var viewModel = KeyShortcutRecorderViewModel()

    var body: some View {
        // A Button rather than a tappable Text so the control carries the
        // button role: VoiceOver announces it as actionable and Full Keyboard
        // Access can focus it. .plain keeps the custom chrome below intact.
        Button {
            viewModel.startRecording { newShortcut in
                self.shortcut = newShortcut
            }
        } label: {
            Text(displayText)
                .font(prominent
                      ? .system(size: 18, weight: .semibold, design: .monospaced)
                      : .body)
                .foregroundColor(viewModel.isRecording ? Color.accentColor : .primary)
                .padding(.vertical, prominent ? 10 : 8)
                .padding(.horizontal, prominent ? 14 : 8)
                .frame(minWidth: prominent ? 160 : 120)
                .background(
                    RoundedRectangle(cornerRadius: prominent ? 8 : 6)
                        .fill(prominent
                              ? Color.accentColor.opacity(viewModel.isRecording ? 0.18 : 0.08)
                              : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: prominent ? 8 : 6)
                        .stroke(Color.accentColor, lineWidth: prominent ? 1.5 : 1)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(accessibilityIdentifier ?? "")
        .onDisappear {
            viewModel.stopRecording()
        }
    }

    private var displayText: String {
        if viewModel.isRecording {
            return String(localized: "Press any key…", comment: "Shortcut recorder prompt.")
        } else {
            return shortcut.displayString
        }
    }
}
