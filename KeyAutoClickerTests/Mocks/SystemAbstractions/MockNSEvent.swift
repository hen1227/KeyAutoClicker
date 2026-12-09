//
//  MockNSEvent.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import AppKit

class MockNSEvent: NSEvent {
    private let mockType: NSEvent.EventType
    private let mockKeyCode: UInt16
    private let mockCharacters: String?
    private let mockModifierFlags: NSEvent.ModifierFlags
    private let mockIsARepeat: Bool
    
    init(type: NSEvent.EventType,
         keyCode: UInt16,
         charactersIgnoringModifiers: String?,
         modifierFlags: NSEvent.ModifierFlags,
         isARepeat: Bool = false) {
        self.mockType = type
        self.mockKeyCode = keyCode
        self.mockCharacters = charactersIgnoringModifiers
        self.mockModifierFlags = modifierFlags
        self.mockIsARepeat = isARepeat
        super.init()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override var type: NSEvent.EventType {
        return mockType
    }
    
    override var keyCode: UInt16 {
        return mockKeyCode
    }
    
    override var charactersIgnoringModifiers: String? {
        return mockCharacters
    }
    
    override var modifierFlags: NSEvent.ModifierFlags {
        return mockModifierFlags
    }

    override var isARepeat: Bool {
        mockIsARepeat
    }
}
