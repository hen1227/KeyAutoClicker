import Foundation

//
//  AnyMacroAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/22/25.
//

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
            try container.encode(try cast(MouseClickAction.self), forKey: .data)
        case .keyPress:
            try container.encode("keyPress", forKey: .type)
            try container.encode(try cast(KeyPressAction.self), forKey: .data)
        case .textInput:
            try container.encode("textInput", forKey: .type)
            try container.encode(try cast(TextInputAction.self), forKey: .data)
        case .keySequence:
            try container.encode("keySequence", forKey: .type)
            try container.encode(try cast(SequenceAction.self), forKey: .data)
//        case .sequence:
//            try container.encode("sequence", forKey: .type)
//            try container.encode(base as! SequenceAction, forKey: .data)
//        case .mouseMove:
//            try container.encode("mouseMove", forKey: .type)
//            try container.encode(base as! MouseMoveAction, forKey: .data)
//        case .mouseDrag:
//            try container.encode("mouseDrag", forKey: .type)
//            try container.encode(base as! MouseDragAction, forKey: .data)
//        case .scroll:
//            try container.encode("scroll", forKey: .type)
//            try container.encode(base as! ScrollAction, forKey: .data)
//        case .modifierFlags:
//            try container.encode("modifierFlags", forKey: .type)
//            try container.encode(base as! ModifierFlagsAction, forKey: .data)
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
        case "textInput":
            base = try container.decode(TextInputAction.self, forKey: .data)
        case "keySequence":
            base = try container.decode(SequenceAction.self, forKey: .data)
//        case "sequence":
//            base = try container.decode(SequenceAction.self, forKey: .data)
//        case "mouseMove":
//            base = try container.decode(MouseMoveAction.self, forKey: .data)
//        case "mouseDrag":
//            base = try container.decode(MouseDragAction.self, forKey: .data)
//        case "scroll":
//            base = try container.decode(ScrollAction.self, forKey: .data)
//        case "modifierFlags":
//            base = try container.decode(ModifierFlagsAction.self, forKey: .data)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unknown MacroAction type: \(type)")
        }
    }
    
    var description: String {
        base.description
    }

    private func cast<T: MacroAction>(_ type: T.Type) throws -> T {
        guard let typedAction = base as? T else {
            throw EncodingError.invalidValue(
                base,
                EncodingError.Context(
                    codingPath: [],
                    debugDescription: "Action type \(base.type.rawValue) did not match \(T.self)."
                )
            )
        }
        return typedAction
    }
}

extension AnyMacroAction: Equatable {
    static func == (lhs: AnyMacroAction, rhs: AnyMacroAction) -> Bool {
        guard lhs.base.type == rhs.base.type else { return false }
        switch lhs.base.type {
        case .mouseClick:
            guard let l = lhs.base as? MouseClickAction, let r = rhs.base as? MouseClickAction else { return false }
            return l == r
        case .keyPress:
            guard let l = lhs.base as? KeyPressAction, let r = rhs.base as? KeyPressAction else { return false }
            return l == r
        case .textInput:
            guard let l = lhs.base as? TextInputAction, let r = rhs.base as? TextInputAction else { return false }
            return l == r
        case .keySequence:
            guard let l = lhs.base as? SequenceAction, let r = rhs.base as? SequenceAction else { return false }
            return l == r
        }
    }
}
