//
//  KeyPressSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct KeyPressEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel

    @StateObject private var recorder = KeyShortcutRecorderViewModel()

    private var action: KeyPressAction? {
        viewModel.keyPressAction
    }

    private var shortcut: KeyShortcut {
        action?.simulatedKey ?? .never
    }

    private var isUnbound: Bool {
        shortcut.isNever
    }

    var body: some View {
        MacroEditorSection("Key Press") {
            VStack(alignment: .leading, spacing: 10) {
                keyDisplay

                statusLine
            }
        }
    }

    // MARK: - Key display

    private var keyDisplay: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(fillColor)
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 1.5, dash: isUnbound ? [5, 4] : []))

                HStack(spacing: 10) {
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(accentForeground)

                    Text(displayText)
                        .font(.system(size: 22, weight: .semibold, design: .monospaced))
                        .foregroundStyle(textColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .contentShape(Rectangle())
            .onTapGesture {
                recorder.startRecording { newShortcut in
                    viewModel.updateKeyPressKey(newShortcut)
                }
            }
            .help(isUnbound
                  ? "Click to record the key this macro will press"
                  : "Click to record a different key")
//            .animation(.easeInOut(duration: 0.15), value: recorder.isRecording)
//            .animation(.easeInOut(duration: 0.15), value: isUnbound)

            if !isUnbound && !recorder.isRecording {
                Button {
                    viewModel.updateKeyPressKey(.never)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear key")
            }
        }
        .onDisappear { recorder.stopRecording() }
    }

    // MARK: - Status line

    @ViewBuilder
    private var statusLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: statusIcon)
                .font(.caption)
                .foregroundStyle(statusTint)
            Text(statusText)
                .font(.caption)
                .foregroundStyle(isUnbound ? Color.primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Derived UI state

    private var displayText: String {
        if recorder.isRecording { return "Press any key…" }
        if isUnbound { return "No Action" }
        return shortcut.displayString
    }

    private var iconName: String {
        if recorder.isRecording { return "record.circle" }
        if isUnbound { return "keyboard.badge.ellipsis" }
        return "keyboard.fill"
    }

    private var fillColor: Color {
        if recorder.isRecording { return Color.accentColor.opacity(0.18) }
        if isUnbound { return Color.orange.opacity(0.08) }
        return Color.accentColor.opacity(0.10)
    }

    private var strokeColor: Color {
        if recorder.isRecording { return Color.accentColor }
        if isUnbound { return Color.orange.opacity(0.65) }
        return Color.accentColor.opacity(0.55)
    }

    private var textColor: Color {
        if recorder.isRecording { return Color.accentColor }
        if isUnbound { return Color.orange }
        return Color.primary
    }

    private var accentForeground: Color {
        if recorder.isRecording { return Color.accentColor }
        if isUnbound { return Color.orange }
        return Color.accentColor
    }

    private var statusIcon: String {
        if recorder.isRecording { return "dot.radiowaves.left.and.right" }
        if isUnbound { return "exclamationmark.triangle.fill" }
        return "checkmark.circle.fill"
    }

    private var statusTint: Color {
        if recorder.isRecording { return Color.accentColor }
        if isUnbound { return Color.orange }
        return Color.green
    }

    private var statusText: String {
        if recorder.isRecording {
            return "Listening… press the key (with optional modifiers) you want this macro to press."
        }
        if isUnbound {
            return "No key selected — this macro will run but won't press anything. Tap above to choose a key."
        }
        return "Each repeat will press \(shortcut.displayString)."
    }
}
