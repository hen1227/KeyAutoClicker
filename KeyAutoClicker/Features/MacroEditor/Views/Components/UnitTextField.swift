//
//  UnitTextField.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct UnitTextField: View {
    @Binding var text: String
    let unit: String?
    let width: CGFloat
    let onCommit: () -> Void
    
    init(text: Binding<String>, unit: String? = nil, width: CGFloat = 100, onCommit: @escaping () -> Void = {}) {
        self._text = text
        self.unit = unit
        self.width = width
        self.onCommit = onCommit
    }

    
    var body: some View {
        HStack(spacing: 4) {
            TextField("", text: $text)
                .textFieldStyle(.roundedBorder)
                .frame(width: width)
                .multilineTextAlignment(.trailing)
                .onSubmit(onCommit)
            
            if let unit = unit {
                Text(unit)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
