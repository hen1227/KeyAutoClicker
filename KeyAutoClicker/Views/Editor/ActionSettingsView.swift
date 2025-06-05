//
//  ActionSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct ActionSettingsView: View {
    @Binding var macro: Macro

    var body: some View {
        Group {
            switch macro.action.base.type {
            case .mouseClick:
                let binding = Binding<MouseClickAction>(
                    get: { macro.action.base as! MouseClickAction },
                    set: { macro.action = AnyMacroAction($0) }
                )
                MouseClickSettingsView(action: binding)
                    .editorSectionStyle()
                
            case .keyPress:
                let binding = Binding<KeyPressAction>(
                    get: { macro.action.base as! KeyPressAction },
                    set: { macro.action = AnyMacroAction($0) }
                )
                KeyPressSettingsView(action: binding)
                    .editorSectionStyle()
            case .sequence:
                Text("Sequence settings not yet implemented")
            case .mouseMove:
                Text("Mouse move settings not yet implemented")
            case .scroll:
                Text("Scroll settings not yet implemented")
            }
        }
    }
}
