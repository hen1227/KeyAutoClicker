//
//  EditorSectionView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

extension View {
    func editorSectionStyle() -> some View {
        self.modifier(EditorSectionStyle())
    }
}


struct EditorSectionStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(8)
//            .border(Color.gray.opacity(0.25))
            .cornerRadius(16) // More rounded
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.25), lineWidth: 1)
            )
            .frame(maxWidth: .infinity)
    }
}
