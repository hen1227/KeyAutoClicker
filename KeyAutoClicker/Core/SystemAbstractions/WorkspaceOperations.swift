//
//  WorkspaceOperations.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


import AppKit

/// A protocol that abstracts opening URLs (e.g., in System Settings or a browser).
protocol WorkspaceOperations {
    func open(_ url: URL) -> Bool
}

/// Production implementation: We just conform NSWorkspace to our protocol.
/// We will inject `NSWorkspace.shared` as the concrete instance.
extension NSWorkspace: WorkspaceOperations {}
