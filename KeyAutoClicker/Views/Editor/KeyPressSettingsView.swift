//
//  KeyPressSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct KeyPressSettingsView: View {
    @Binding var action: KeyPressAction
    
    var body: some View {
        VStack {
            HStack {
                Text("Key to Press")
                Spacer()
                KeyShortcutButton(shortcut: Binding(
                    get: { action.simulatedKey.asKeyShortcut },
                    set: {
                        action.simulatedKey = KeyShortcutCodableWrapper.from($0)
                        print(action)
                    }
                ))
            }
            
            HStack {
                Text("Hold Duration (ms)")
                Spacer()
                TextField("", value: $action.holdDuration, formatter: NumberFormatter.decimal)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
            }
        }
    }
}
