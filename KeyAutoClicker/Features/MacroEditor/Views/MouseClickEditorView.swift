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
        MacroEditorSection("Mouse Click Settings") {
            VStack(spacing: 12) {
                // Click Type Picker
                EditMacroRow("Click Type") {
                    Picker("", selection: clickTypeBinding) {
                        ForEach(ClickType.allCases) { type in
                            Text(type.description).tag(type)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                }
                

                Divider()
                    .padding(.vertical, 4)
                
                // Random Movement Toggle
                EditMacroRow("Random Move") {
                    Toggle("", isOn: randomMovementBinding)
                        .toggleStyle(.switch)
                }
                
                // Random Movement Settings
                if action?.moveMouse == true {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Range: ±\(Int(action?.moveRange.upperBound ?? 0)) px")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        
                        Slider(
                            value: moveRangeBinding,
                            in: 1...20,
                            step: 1
                        )
                        
                        EditMacroRow("Flip Y-Axis") {
                            Toggle("", isOn: flipYBinding)
                                .toggleStyle(.switch)
                        }
                    }
                    .padding(.leading, 16)
                    .padding(.top, 4)
                }
            }
        }
    }
    
    // MARK: - Bindings
    
    private var clickTypeBinding: Binding<ClickType> {
        Binding(
            get: { action?.clickType ?? .left },
            set: { viewModel.updateMouseClickType($0) }
        )
    }
    

    private var randomMovementBinding: Binding<Bool> {
        Binding(
            get: { action?.moveMouse ?? false },
            set: { viewModel.updateMouseRandomMovement($0) }
        )
    }
    
    private var moveRangeBinding: Binding<Double> {
        Binding(
            get: { action?.moveRange.upperBound ?? 0 },
            set: { viewModel.updateMouseMoveRange($0) }
        )
    }
    
    private var flipYBinding: Binding<Bool> {
        Binding(
            get: { action?.flipY ?? false },
            set: { viewModel.updateMouseFlipY($0) }
        )
    }
}
