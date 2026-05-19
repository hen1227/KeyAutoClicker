//
//  MacroAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/22/25.
//

import Foundation

protocol MacroAction: Identifiable, Codable {
    var id: UUID { get }
    var name: String { get set }
    var type: MacroActionType { get }
    
    var icon: String { get }
    var description: String { get }
}

enum MacroActionType: String, Codable {
    case mouseClick
    case keyPress
    case textInput

    // MARK: Additional Actions for future versions
//    case sequence
//    case mouseMove
//    case mouseDrag
//    case scroll
//    case modifierFlags
}

extension MacroAction {
    var icon: String {
        switch type {
        case .mouseClick:
            return "cursorarrow.click"
        case .keyPress:
            return "keyboard"
        case .textInput:
            return "text.cursor"

    // MARK: Additional Actions for future versions
//        case .sequence:
//            return "repeat"
//        case .mouseMove:
//            return "cursorarrow"
//        case .mouseDrag:
//            return "hand.draw"
//        case .scroll:
//            return "scroll"
//        case .modifierFlags:
//            return "command"  // or "option.bubble" or "shift"
        }
    }
}

enum ClickType: Int, Codable, CaseIterable, Identifiable {
    case left = 0
    case right = 1
    case middle = 2  // Added middle mouse button support
    
    var id: Int { rawValue }
    
    var description: String {
        switch self {
        case .left: return "Left Click"
        case .right: return "Right Click"
        case .middle: return "Middle Click"
        }
    }
}
