//
//  SequenceAction.swift
//  KeyAutoClicker
//

import Foundation

/// The concrete content scheduled at a point on a sequence timeline.
/// Additional payload cases can be added later without changing the timing model.
enum SequenceStepPayload: Codable, Equatable {
    case keyChord(KeyShortcut)

    private enum CodingKeys: String, CodingKey {
        case type
        case data
    }

    private enum PayloadType: String, Codable {
        case keyChord
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .keyChord(let shortcut):
            try container.encode(PayloadType.keyChord, forKey: .type)
            try container.encode(shortcut, forKey: .data)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(PayloadType.self, forKey: .type) {
        case .keyChord:
            self = .keyChord(try container.decode(KeyShortcut.self, forKey: .data))
        }
    }

    var keyShortcut: KeyShortcut? {
        if case .keyChord(let shortcut) = self {
            return shortcut
        }
        return nil
    }
}

struct SequenceStep: Identifiable, Codable, Equatable {
    var id: UUID
    var startOffsetMilliseconds: Double
    var holdDurationMilliseconds: Double
    var payload: SequenceStepPayload

    init(
        id: UUID = UUID(),
        startOffsetMilliseconds: Double,
        holdDurationMilliseconds: Double,
        payload: SequenceStepPayload
    ) {
        self.id = id
        self.startOffsetMilliseconds = startOffsetMilliseconds
        self.holdDurationMilliseconds = holdDurationMilliseconds
        self.payload = payload
    }

    var endOffsetMilliseconds: Double {
        startOffsetMilliseconds + holdDurationMilliseconds
    }

    var shortcut: KeyShortcut? {
        payload.keyShortcut
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case startOffsetMilliseconds
        case holdDurationMilliseconds
        case payload
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        startOffsetMilliseconds = try container.decodeIfPresent(
            Double.self,
            forKey: .startOffsetMilliseconds
        ) ?? 0
        holdDurationMilliseconds = try container.decodeIfPresent(
            Double.self,
            forKey: .holdDurationMilliseconds
        ) ?? SequenceAction.defaultHoldDurationMilliseconds
        payload = try container.decodeIfPresent(
            SequenceStepPayload.self,
            forKey: .payload
        ) ?? .keyChord(.never)
    }
}

struct SequenceAction: MacroAction, Equatable {
    static let defaultRepeatPauseMilliseconds = 100.0
    static let defaultHoldDurationMilliseconds = 50.0
    static let defaultAppendGapMilliseconds = 100.0

    var id: UUID
    var name: String
    var steps: [SequenceStep]
    var repeatPauseMilliseconds: Double

    var type: MacroActionType { .keySequence }
    var icon: String { "keyboard.badge.ellipsis" }

    var description: String {
        let count = steps.count
        let duration = totalDurationMilliseconds
        if count == 1 {
            return String(
                localized: "1 key over \(LocalizedFormat.decimal(duration, maxFractionDigits: 0)) ms",
                comment: "Description of a one-key sequence."
            )
        }
        return String(
            localized: "\(count) keys over \(LocalizedFormat.decimal(duration, maxFractionDigits: 0)) ms",
            comment: "Description of a key sequence."
        )
    }

    init(
        id: UUID = UUID(),
        name: String = "Key Sequence",
        steps: [SequenceStep] = [],
        repeatPauseMilliseconds: Double = SequenceAction.defaultRepeatPauseMilliseconds
    ) {
        self.id = id
        self.name = name
        self.steps = steps
        self.repeatPauseMilliseconds = repeatPauseMilliseconds
    }

    var totalDurationMilliseconds: Double {
        steps.map(\.endOffsetMilliseconds).max() ?? 0
    }

    /// Stable chronological ordering. Array order is the tie-breaker and is
    /// therefore preserved by Codable and by the editor's reorder operation.
    var chronologicallyOrderedSteps: [SequenceStep] {
        steps.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.startOffsetMilliseconds == rhs.element.startOffsetMilliseconds {
                    return lhs.offset < rhs.offset
                }
                return lhs.element.startOffsetMilliseconds < rhs.element.startOffsetMilliseconds
            }
            .map(\.element)
    }

    var isValid: Bool {
        guard !steps.isEmpty,
              repeatPauseMilliseconds.isFinite,
              repeatPauseMilliseconds >= 0 else {
            return false
        }

        var intervalsByKeyCode: [UInt16: [(start: Double, end: Double)]] = [:]

        for step in steps {
            guard step.startOffsetMilliseconds.isFinite,
                  step.startOffsetMilliseconds >= 0,
                  step.holdDurationMilliseconds.isFinite,
                  step.holdDurationMilliseconds >= 1,
                  step.endOffsetMilliseconds.isFinite,
                  let shortcut = step.shortcut,
                  !shortcut.isNever,
                  !shortcut.key.isEmpty else {
                return false
            }
            intervalsByKeyCode[shortcut.keyCode, default: []].append(
                (step.startOffsetMilliseconds, step.endOffsetMilliseconds)
            )
        }

        for intervals in intervalsByKeyCode.values {
            let ordered = intervals.sorted { lhs, rhs in
                lhs.start == rhs.start ? lhs.end < rhs.end : lhs.start < rhs.start
            }
            for index in 1..<ordered.count where ordered[index].start < ordered[index - 1].end {
                return false
            }
        }

        return true
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case steps
        case repeatPauseMilliseconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Key Sequence"
        steps = try container.decodeIfPresent([SequenceStep].self, forKey: .steps) ?? []
        repeatPauseMilliseconds = try container.decodeIfPresent(
            Double.self,
            forKey: .repeatPauseMilliseconds
        ) ?? Self.defaultRepeatPauseMilliseconds
    }
}
