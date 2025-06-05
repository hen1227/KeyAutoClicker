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
    var onChanged: () -> Void = {}

    @State private var isRecording = false
    @State private var keyMonitor: Any?

    var body: some View {
        Text(isRecording ? "Press any key..." : shortcut.stringValue())
            .padding(8)
            .frame(minWidth: 120)
            .background(RoundedRectangle(cornerRadius: 6).stroke(Color.accentColor))
            .contentShape(Rectangle())
            .onTapGesture {
                beginRecording()
            }
            .onDisappear {
                stopMonitoring()
            }
    }

    private func beginRecording() {
        isRecording = true
        stopMonitoring()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { event in
            guard self.isRecording else { return event }
            if event.type == .keyUp {
                shortcut = KeyShortcut.from(event: event)
                isRecording = false
                onChanged()
                stopMonitoring()
                return nil
            }
            return nil
        }
    }

    private func stopMonitoring() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }
}
