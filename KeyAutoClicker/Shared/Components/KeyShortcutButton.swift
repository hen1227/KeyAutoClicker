//
//  KeyShortcutButton.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import SwiftUI
import AppKit

struct KeyShortcutButton: View {
    @Binding var shortcut: KeyShortcut
    
    @StateObject private var viewModel = KeyShortcutRecorderViewModel()

    var body: some View {
        Text(displayText)
            .padding(8)
            .frame(minWidth: 120)
            .background(RoundedRectangle(cornerRadius: 6).stroke(Color.accentColor))
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.startRecording { newShortcut in
                    self.shortcut = newShortcut
                }
            }
            .onDisappear {
                viewModel.stopRecording()
            }
    }
    
    private var displayText: String {
        if viewModel.isRecording {
            return "Press any key..."
        } else {
            return shortcut.displayString
        }
    }
}
