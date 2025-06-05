//
//  PopupNotificationSetting.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import Foundation
import SwiftUI

enum NotificationPlacement {
    case topLeft, topRight, bottomLeft, bottomRight

    var originAnchor: UnitPoint {
        switch self {
        case .topLeft: return .topLeading
        case .topRight: return .topTrailing
        case .bottomLeft: return .bottomLeading
        case .bottomRight: return .bottomTrailing
        }
    }

    func startingPoint(screen: NSScreen, index: Int, spacing: CGFloat = 0, height: CGFloat = 90) -> CGPoint {
        let baseX = screen.visibleFrame.origin.x
        let baseY = screen.visibleFrame.origin.y
        let screenWidth = screen.visibleFrame.width
        let screenHeight = screen.visibleFrame.height

        let x: CGFloat
        let y: CGFloat

        switch self {
        case .topLeft:
            x = baseX + 20
            y = baseY + screenHeight - CGFloat(index + 1) * (height + spacing)
        case .topRight:
            x = baseX + screenWidth - 320
            y = baseY + screenHeight - CGFloat(index + 1) * (height + spacing)
        case .bottomLeft:
            x = baseX + 20
            y = baseY + CGFloat(index) * (height + spacing) + 20
        case .bottomRight:
            x = baseX + screenWidth - 320
            y = baseY + CGFloat(index) * (height + spacing) + 20
        }

        return CGPoint(x: x, y: y)
    }
}

enum NotificationPersistence: String, Codable, CaseIterable, Identifiable {
    case none = "No Popups"
    case startAndEnd = "On Start and End"
    case whileRunning = "While Running"
    
    var id : String {
        self.rawValue
    }
}
