//
//  TextInputAction.swift
//  KeyAutoClicker
//

import Foundation

struct TextInputAction: MacroAction, Equatable {
    var id = UUID()
    var name: String = "Type Text"
    var text: String = ""
    var perCharacterDelay: TimeInterval = 0.005

    var type: MacroActionType { .textInput }
    var icon: String { "text.cursor" }

    var description: String {
        if text.isEmpty {
            return String(localized: "Type (empty)", comment: "Macro action description when no text has been entered.")
        }
        let preview = text.prefix(30).replacingOccurrences(of: "\n", with: "⏎")
        let suffix = text.count > 30 ? "…" : ""
        return String(localized: "Type \"\(preview)\(suffix)\"", comment: "Macro action description showing a preview of the text to type.")
    }

    init() {}

    init(text: String, perCharacterDelay: TimeInterval = 0.005) {
        self.text = text
        self.perCharacterDelay = perCharacterDelay
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id, name, text, perCharacterDelay
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Type Text"
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? ""
        perCharacterDelay = try container.decodeIfPresent(TimeInterval.self, forKey: .perCharacterDelay) ?? 0.005
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(text, forKey: .text)
        try container.encode(perCharacterDelay, forKey: .perCharacterDelay)
    }
}
