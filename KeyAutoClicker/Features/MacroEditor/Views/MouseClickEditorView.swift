//
//  MouseClickSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct MouseClickEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel

    private var action: MouseClickAction? {
        viewModel.mouseClickAction
    }

    var body: some View {
        MacroEditorSection("Mouse Click") {
            Picker("", selection: clickTypeBinding) {
                ForEach(ClickType.allCases) { type in
                    Text(type.description).tag(type)
                }
            }
            .frame(maxWidth: .infinity)
            .pickerStyle(.segmented)
//                .background(.red)
            .labelsHidden()
        }
    }

    // MARK: - Bindings

    private var clickTypeBinding: Binding<ClickType> {
        Binding(
            get: { action?.clickType ?? .left },
            set: { viewModel.updateMouseClickType($0) }
        )
    }
}
