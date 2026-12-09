//
//  MacroEditorSection.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct MacroEditorSection<Content: View>: View {
    let title: LocalizedStringKey
    let enabled: Binding<Bool>?
    let content: Content

    init(_ title: LocalizedStringKey, enabled: Binding<Bool>? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.enabled = enabled
        self.content = content()
    }

    private var isEnabled: Bool { enabled?.wrappedValue ?? true }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundStyle(isEnabled ? Color.primary : Color.secondary)

                Spacer(minLength: 8)

                if let enabled {
                    Toggle("", isOn: enabled)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
            }

            content
                .disabled(!isEnabled)
                .opacity(isEnabled ? 1.0 : 0.4)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(NSColor.controlBackgroundColor).opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(Color.gray.opacity(isEnabled ? 0.22 : 0.14), lineWidth: 1)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
