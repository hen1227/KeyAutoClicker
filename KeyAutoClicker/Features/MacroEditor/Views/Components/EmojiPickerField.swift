//
//  EmojiPickerField.swift
//  KeyAutoClicker
//

import SwiftUI
import AppKit

/// Compact emoji-picker tile. Clicking it focuses a hidden text field and opens
/// the macOS Character Viewer so the user can pick an emoji. The binding always
/// holds at most one grapheme cluster; deleting clears it.
struct EmojiPickerField: View {
    @Binding var emoji: String
    var size: CGFloat = 48
    var fallbackSystemImage: String = "face.smiling"

    @FocusState private var focused: Bool
    @Environment(\.macroAccent) private var accent

    private var singleGraphemeBinding: Binding<String> {
        Binding(
            get: { emoji },
            set: { newValue in
                emoji = newValue.last.map(String.init) ?? ""
            }
        )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(emoji.isEmpty
                      ? Color.gray.opacity(0.10)
                      : accent.opacity(0.12))
                .frame(width: size, height: size)

            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    focused ? accent.opacity(0.7) :
                        emoji.isEmpty ? Color.gray.opacity(0.25) : accent.opacity(0.35),
                    style: StrokeStyle(lineWidth: 1, dash: emoji.isEmpty ? [4, 3] : [])
                )
                .frame(width: size, height: size)

            if emoji.isEmpty {
                Image(systemName: fallbackSystemImage)
                    .font(.system(size: size * 0.42, weight: .medium))
                    .foregroundColor(.secondary)
            } else {
                Text(emoji)
                    .font(.system(size: size * 0.6))
            }

            // Invisible text field captures the emoji insertion from the
            // Character Viewer. Kept at 1×1 so it's effectively non-visible
            // but still focusable.
            TextField("", text: singleGraphemeBinding)
                .focused($focused)
                .textFieldStyle(.plain)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            focused = true
            DispatchQueue.main.async {
                NSApp.orderFrontCharacterPalette(nil)
            }
        }
        .contextMenu {
            if !emoji.isEmpty {
                Button(role: .destructive) {
                    emoji = ""
                } label: {
                    Label("Clear Emoji", systemImage: "xmark.circle")
                }
            }
            Button {
                focused = true
                DispatchQueue.main.async {
                    NSApp.orderFrontCharacterPalette(nil)
                }
            } label: {
                Label("Choose Emoji…", systemImage: "face.smiling")
            }
        }
        .help(emoji.isEmpty
              ? String(localized: "Click to choose an emoji icon", comment: "Help text for empty macro emoji picker.")
              : String(localized: "Click to change emoji · Right-click to clear", comment: "Help text for macro emoji picker with an emoji selected."))
        .accessibilityIdentifier("Macro Emoji Field")
        .accessibilityLabel(
            emoji.isEmpty
                ? String(localized: "Choose macro emoji", comment: "Accessibility label for empty macro emoji picker.")
                : String(localized: "Macro emoji \(emoji)", comment: "Accessibility label for macro emoji picker with selected emoji.")
        )
        .animation(.easeOut(duration: 0.15), value: emoji.isEmpty)
        .animation(.easeOut(duration: 0.15), value: focused)
    }
}
