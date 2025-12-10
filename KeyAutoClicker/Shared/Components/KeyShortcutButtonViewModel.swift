//
//  KeyShortcutButtonViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import Combine
import AppKit

class KeyShortcutRecorderViewModel: ObservableObject {
    @Published var isRecording = false
    
    // Dependencies
    private var eventMonitor: EventMonitorProtocol
    
    init(eventMonitor: EventMonitorProtocol = SystemEventMonitor(mask: [.keyDown, .keyUp])) {
        self.eventMonitor = eventMonitor
    }
    
    // We pass the 'completion' closure here, so the VM pushes data OUT,
    // but never stores it internally.
    func startRecording(completion: @escaping (KeyShortcut) -> Void) {
        isRecording = true
        
        eventMonitor.start { [weak self] event in
            guard let self = self, self.isRecording else { return event }
            
            if event.type == .keyUp {
                let newShortcut = KeyShortcut.from(event: event)
                
                // Stop recording first
                self.stopRecording()
                
                // Send the data back to the View
                completion(newShortcut)
                return nil
            }
            
            // Consume keyDown so we don't type letters while recording
            if event.type == .keyDown { return nil }
            
            return event
        }
    }
    
    func stopRecording() {
        isRecording = false
        eventMonitor.stop()
    }
}
