//
//  NotificationPlacement.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation
import AppKit

enum NotificationPlacement: String, CaseIterable, Codable {
    case topLeft = "topLeft"
    case topRight = "topRight"
    case bottomLeft = "bottomLeft"
    case bottomRight = "bottomRight"
    case center = "Center"
    
    var displayName: String {
        switch self {
        case .topLeft:
            return String(localized: "Top Left", comment: "Notification placement option.")
        case .topRight:
            return String(localized: "Top Right", comment: "Notification placement option.")
        case .bottomLeft:
            return String(localized: "Bottom Left", comment: "Notification placement option.")
        case .bottomRight:
            return String(localized: "Bottom Right", comment: "Notification placement option.")
        case .center:
            return String(localized: "Center", comment: "Notification placement option.")
        }
    }
    
    func calculatePosition(
        in screenFrame: NSRect,
        index: Int,
        windowSize: NSSize,
        spacing: CGFloat = 8
    ) -> NSPoint {
        let offset: CGFloat = 20
        
        // Calculate grid position
        let availableHeight = screenFrame.height - (2 * offset)
        let itemHeight = windowSize.height + spacing
        let maxRows = max(1, Int(availableHeight / itemHeight))
        
        let column = index / maxRows
        let row = index % maxRows
        
        let xOffset = offset + (CGFloat(column) * (windowSize.width + spacing))
        let yOffset = offset + (CGFloat(row) * (windowSize.height + spacing))
        
        switch self {
        case .topLeft:
            return NSPoint(
                x: screenFrame.minX + xOffset,
                y: screenFrame.maxY - windowSize.height - yOffset
            )
        case .topRight:
            return NSPoint(
                x: screenFrame.maxX - windowSize.width - xOffset,
                y: screenFrame.maxY - windowSize.height - yOffset
            )
        case .bottomLeft:
            return NSPoint(
                x: screenFrame.minX + xOffset,
                y: screenFrame.minY + yOffset
            )
        case .bottomRight:
            return NSPoint(
                x: screenFrame.maxX - windowSize.width - xOffset,
                y: screenFrame.minY + yOffset
            )
        case .center:
            // Keep center as vertical stack for now, but centered
            let totalStackHeight = CGFloat(min(index + 1, maxRows)) * itemHeight
            let startY = (screenFrame.height + totalStackHeight) / 2 + screenFrame.minY
            let currentY = startY - CGFloat(index) * itemHeight - windowSize.height
            
            return NSPoint(
                x: (screenFrame.width - windowSize.width) / 2 + screenFrame.minX,
                y: currentY
            )
        }
    }
}
