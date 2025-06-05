//
//  MouseClickSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import SwiftUI

struct MouseClickSettingsView: View {
    @Binding var action: MouseClickAction

    var body: some View {
        VStack {
            Picker("Click Type", selection: $action.clickType) {
                ForEach(ClickType.allCases) { type in
                    Text(type.description).tag(type)
                }
            }
            
//            ("Click Type", selection: $action.clickType) {
//                ForEach(ClickType.allCases) { type in
//                    Text(type.description).tag(type)
//                }
//            }
            
            HStack {
                Text("Hold Duration (ms)")
                Spacer()
                TextField("", value: $action.holdDuration, formatter: NumberFormatter.decimal)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
            }
            
            Toggle("Random Movement", isOn: $action.moveMouse)
            
            if action.moveMouse {
                HStack {
                    Text("Movement Range: ±\(Int(action.moveRange.upperBound)) pixels")
                    Spacer()
                }
                
                Slider(
                    value: Binding(
                        get: { action.moveRange.upperBound },
                        set: { action.moveRange = -$0...$0 }
                    ),
                    in: 1...20,
                    step: 1
                )
                
                Toggle("Flip Y Coordinates", isOn: $action.flipY)
                    .font(.caption)
            }
        }
    }
}
