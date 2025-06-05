//
//  MacroAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import Foundation


protocol MacroAction: Identifiable, Codable {
    var id: UUID { get }
    var name: String { get set }
    var type: MacroActionType { get }
    
    var icon: String { get }
    var description: String { get }
}

struct AnyMacroAction: Codable {
    let base: any MacroAction
    
    init(_ base: some MacroAction) {
        self.base = base
    }
    
    enum CodingKeys: String, CodingKey {
        case type
        case data
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch base.type {
        case .mouseClick:
            try container.encode("mouseClick", forKey: .type)
            try container.encode(base as! MouseClickAction, forKey: .data)
        case .keyPress:
            try container.encode("keyPress", forKey: .type)
            try container.encode(base as! KeyPressAction, forKey: .data)
        case .sequence:
            try container.encode("sequence", forKey: .type)
            try container.encode(base as! SequenceAction, forKey: .data)
        case .mouseMove:
            try container.encode("mouseMove", forKey: .type)
            try container.encode(base as! MouseMoveAction, forKey: .data)
        case .scroll:
            try container.encode("scroll", forKey: .type)
            try container.encode(base as! ScrollAction, forKey: .data)

        }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        
        switch type {
        case "mouseClick":
            base = try container.decode(MouseClickAction.self, forKey: .data)
        case "keyPress":
            base = try container.decode(KeyPressAction.self, forKey: .data)
        case "sequence":
            base = try container.decode(SequenceAction.self, forKey: .data)
        case "mouseMove":
            base = try container.decode(MouseMoveAction.self, forKey: .data)
        case "scroll":
            base = try container.decode(ScrollAction.self, forKey: .data)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unknown MacroAction type: \(type)")
        }
    }
    
    
    var description: String {
        base.description
    }
}


enum MacroActionType: String, Codable {
    case mouseClick
    case keyPress
    case sequence
    case mouseMove
    case scroll

    
}

extension MacroAction {
    var icon: String {
        switch type {
        case .mouseClick:
            return "cursorarrow.click"       // or "hand.tap"
        case .keyPress:
            return "keyboard"
        case .sequence:
            return "repeat"
        case .mouseMove:
            return "cursorarrow"
        case .scroll:
            return "scroll"
        }
    }
}



struct MouseClickAction: MacroAction {
    var id = UUID()
    var name: String = "Mouse Click"
    var description: String {
        clickType.description
    }
    var type: MacroActionType { .mouseClick }

    var clickType: ClickType = .left
    var holdDuration: Double = 10 // Number of miliseconds; 0 = tap
    var moveMouse: Bool = false
    var moveRange: ClosedRange<Double> = -2...2
    var flipY: Bool = false
}


enum ClickType: Int, Codable, CaseIterable, Identifiable {
    case left = 0
    case right = 1
    
    var id: Int { rawValue }
    
    var description: String {
        switch self {
        case .left: return "Left Click"
        case .right: return "Right Click"
        }
    }
}


struct KeyPressAction: MacroAction {
    var id = UUID()
    var name: String = "Key Press"
    var description: String {
        "Press \(simulatedKey.asKeyShortcut.stringValue())"
    }
    
    var type: MacroActionType { .keyPress }

    var keyShortcut: KeyShortcutCodableWrapper = .neverShortcut()

    var simulatedKey: KeyShortcutCodableWrapper = .neverShortcut()
    var holdDuration: Double = 10 // millisections; 0 = tap
}


struct SequenceAction: MacroAction {
    var id = UUID()
    var name: String = "Sequence"
    var description: String {
        "Play Sequence"
    }
    var type: MacroActionType { .sequence }

    var actions: [TimedInputAction] = []
    var loopCount: Int = 1
    var playbackSpeed: Double = 1.0
}


struct TimedInputAction: Identifiable, Codable {
    var id = UUID()
    var timestamp: TimeInterval
    var action: AnyMacroAction
}

struct MouseMoveAction: MacroAction {
    var id = UUID()
    var name: String = "Mouse Move"
    var type: MacroActionType { .mouseMove }
    var description: String { "Move Mouse To (\(x), \(y))" }

    var x: Double
    var y: Double
}

struct ScrollAction: MacroAction {
    var id = UUID()
    var name: String = "Scroll"
    var type: MacroActionType { .scroll }
    var description: String { "Scroll dx:\(dx), dy:\(dy)" }

    var dx: Double
    var dy: Double
}
