//
//  AlertPresentation.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import AppKit

/// A protocol that abstracts showing a modal alert.
protocol AlertPresentation {
    @MainActor
    func showAlert(title: String, message: String, style: NSAlert.Style, buttons: [String]) -> NSApplication.ModalResponse
}

/// Production implementation: A presenter that creates and runs a real NSAlert.
struct SystemAlertPresenter: AlertPresentation {
    @MainActor
    func showAlert(title: String, message: String, style: NSAlert.Style, buttons: [String]) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = style
        
        for buttonTitle in buttons {
            alert.addButton(withTitle: buttonTitle)
        }
        
        return alert.runModal()
    }
}
