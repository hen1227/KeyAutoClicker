//
//  MockAlertPresenter.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


@testable import KeyAutoClicker
import AppKit

/// A mock for testing logic that presents alerts.
@MainActor
final class MockAlertPresenter: AlertPresentation {
    
    // Controllable properties
    var modalResponse: NSApplication.ModalResponse = .alertFirstButtonReturn
    
    // Inspection properties
    var shownTitle: String?
    var shownMessage: String?
    var shownStyle: NSAlert.Style?
    var shownButtons: [String]?
    var showAlertCallCount = 0
    
    func showAlert(title: String, message: String, style: NSAlert.Style, buttons: [String]) -> NSApplication.ModalResponse {
        shownTitle = title
        shownMessage = message
        shownStyle = style
        shownButtons = buttons
        showAlertCallCount += 1
        
        return modalResponse
    }
}