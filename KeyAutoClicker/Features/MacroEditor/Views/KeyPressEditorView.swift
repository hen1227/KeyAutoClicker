//
//  KeyPressSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct KeyPressEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel
    
    private var action: KeyPressAction? {
        viewModel.keyPressAction
    }
    
    var body: some View {
        MacroEditorSection("Key Press Settings") {
            VStack(spacing: 12) {
                // Key to Press
                EditMacroRow("Key to Press") {
                    KeyShortcutButton(shortcut: keyShortcutBinding)
                }
            }
        }
    }
    
    // MARK: - Bindings
    
    private var keyShortcutBinding: Binding<KeyShortcut> {
        Binding(
            get: { action?.simulatedKey ?? .never },
            set: { viewModel.updateKeyPressKey($0) }
        )
    }
    

}
