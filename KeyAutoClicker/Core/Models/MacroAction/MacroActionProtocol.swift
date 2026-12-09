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
    case keySequence

    // MARK: Additional Actions for future versions
//    case sequence
//    case mouseMove
//    case mouseDrag
//    case scroll
//    case modifierFlags
}

extension MacroActionType {
    var displayName: String {
        switch self {
        case .mouseClick:
            return String(localized: "Mouse Click", comment: "Macro action type name.")
        case .keyPress:
            return String(localized: "Key Press", comment: "Macro action type name.")
        case .textInput:
            return String(localized: "Type Text", comment: "Macro action type name for typing a text block.")
        case .keySequence:
            return String(localized: "Key Sequence", comment: "Macro action type name for a timed sequence of keyboard chords.")
        }
    }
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
        case .keySequence:
            return "keyboard.badge.ellipsis"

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
    
    var displayName: String {
        switch self {
        case .left:
            return String(localized: "Left Click", comment: "Mouse button option.")
        case .right:
            return String(localized: "Right Click", comment: "Mouse button option.")
        case .middle:
            return String(localized: "Middle Click", comment: "Mouse button option.")
        }
    }

    var description: String {
        displayName
    }
}
