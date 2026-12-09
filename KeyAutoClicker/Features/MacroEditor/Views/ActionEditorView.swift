//
//  ActionSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct ActionEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel

    var body: some View {
        Group {
            switch viewModel.macro.action.base.type {
            case .mouseClick:
                MouseClickEditorView(viewModel: viewModel)

            case .keyPress:
                KeyPressEditorView(viewModel: viewModel)

            case .textInput:
                TextInputEditorView(viewModel: viewModel)

            case .keySequence:
                KeySequenceEditorView(viewModel: viewModel)

                // MARK: Other potential actions for future updates
//            case .sequence:
//                Text("Sequence settings not yet implemented")
//                    .editorSectionStyle()
//                    
//            case .mouseMove:
//                Text("Mouse move settings not yet implemented")
//                    .editorSectionStyle()
//                    
//            case .scroll:
//                Text("Scroll settings not yet implemented")
//                    .editorSectionStyle()
//                    
//            case .mouseDrag:
//                Text("Mouse Drag settings not yet implemented")
//                    .editorSectionStyle()
//                    
//            case .modifierFlags:
//                Text("Modifier Flags settings not yet implemented")
//                    .editorSectionStyle()
            }
        }
    }
}
