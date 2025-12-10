//
//  EditMacroRow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct EditMacroRow<Content: View>: View {
    let label: String
    let content: Content
    let labelWidth: CGFloat
    
    init(_ label: String, width: CGFloat = 100, @ViewBuilder content: () -> Content) {
        self.label = label
        self.labelWidth = width
        self.content = content()
    }
    
    var body: some View {
        HStack {
            Text(label)
                .frame(width: labelWidth, alignment: .leading)
            
            content
            
            Spacer()
        }
    }
}
