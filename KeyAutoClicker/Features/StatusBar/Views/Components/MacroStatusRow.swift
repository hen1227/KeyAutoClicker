import SwiftUI

struct MacroStatusRow: View {
    let macro: Macro
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Status Indicator
                Circle()
                    .fill(isActive ? Color.green : Color.secondary.opacity(0.3))
                    .frame(width: 8, height: 8)
                
                // Icon
                Image(systemName: macro.action.base.icon)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .frame(width: 20)
                
                // Name
                Text(macro.name)
                    .font(.body)
                    .foregroundColor(.primary)
                
                Spacer()
                
                // Active State Text
                if isActive {
                    Text("Running")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered in
            if isHovered {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}
