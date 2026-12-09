//
//  MacroAccentEnvironment.swift
//  KeyAutoClicker
//

import SwiftUI

extension Color {
    static func accent(for type: MacroActionType) -> Color {
        switch type {
        case .mouseClick: return .blue
        case .keyPress:   return .purple
        case .textInput:  return .teal
        case .keySequence:return .indigo
        }
    }
}

private struct MacroAccentKey: EnvironmentKey {
    static let defaultValue: Color = .accentColor
}

extension EnvironmentValues {
    var macroAccent: Color {
        get { self[MacroAccentKey.self] }
        set { self[MacroAccentKey.self] = newValue }
    }
}
