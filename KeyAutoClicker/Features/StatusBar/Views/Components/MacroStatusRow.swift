import SwiftUI

struct MacroStatusRow: View {
    let macro: Macro
    let isActive: Bool
    let canRun: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Status Indicator
                Circle()
                    .fill(isActive ? Color.green : Color.secondary.opacity(0.3))
                    .frame(width: 8, height: 8)

                // Icon — user-chosen emoji takes precedence over the default SF Symbol
                Group {
                    if !macro.emoji.isEmpty {
                        Text(macro.emoji)
                            .font(.system(size: 14))
                    } else {
                        Image(systemName: macro.action.base.icon)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(width: 20)

                // Name
                Text(macro.name)
                    .font(.body)
                    .foregroundColor(.primary)

                Spacer()

                // Active State Text
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .opacity(statusText.isEmpty ? 0 : 1)
                }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canRun && !isActive)
        .onHover { isHovered in
            if isHovered {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }

    private var statusText: String {
        if isActive {
            return String(localized: "Running", comment: "Status bar macro state.")
        }
        if !macro.isEnabled {
            return String(localized: "Disabled", comment: "Status bar macro state.")
        }
        if !canRun {
            return String(localized: "Incomplete", comment: "Status bar macro state when a macro cannot run yet.")
        }
        return ""
    }
}
