//
//  EdgeLimits.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import Foundation

enum EdgeLimitBounds {
    static let minThreshold: Double = 1
    static let maxThreshold: Double = 200
}

enum EdgeZone: String, Equatable, Codable, CaseIterable {
    case topLeft
    case top
    case topRight
    case left
    case right
    case bottomLeft
    case bottom
    case bottomRight

    var displayName: String {
        switch self {
        case .topLeft: return "top-left corner"
        case .top: return "top edge"
        case .topRight: return "top-right corner"
        case .left: return "left edge"
        case .right: return "right edge"
        case .bottomLeft: return "bottom-left corner"
        case .bottom: return "bottom edge"
        case .bottomRight: return "bottom-right corner"
        }
    }
}

struct EdgeLimits: Codable, Equatable, Hashable {
    var isEnabled: Bool = false
    var threshold: Double = 5.0

    var topLeft: Bool = true
    var top: Bool = true
    var topRight: Bool = true
    var left: Bool = true
    var right: Bool = true
    var bottomLeft: Bool = true
    var bottom: Bool = true
    var bottomRight: Bool = true

    static let `default` = EdgeLimits()

    init(
        isEnabled: Bool = false,
        threshold: Double = 5.0,
        topLeft: Bool = true,
        top: Bool = true,
        topRight: Bool = true,
        left: Bool = true,
        right: Bool = true,
        bottomLeft: Bool = true,
        bottom: Bool = true,
        bottomRight: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.threshold = threshold
        self.topLeft = topLeft
        self.top = top
        self.topRight = topRight
        self.left = left
        self.right = right
        self.bottomLeft = bottomLeft
        self.bottom = bottom
        self.bottomRight = bottomRight
    }

    enum CodingKeys: String, CodingKey {
        case isEnabled, threshold
        case topLeft, top, topRight
        case left, right
        case bottomLeft, bottom, bottomRight
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        threshold = try container.decodeIfPresent(Double.self, forKey: .threshold) ?? 5.0
        topLeft = try container.decodeIfPresent(Bool.self, forKey: .topLeft) ?? true
        top = try container.decodeIfPresent(Bool.self, forKey: .top) ?? true
        topRight = try container.decodeIfPresent(Bool.self, forKey: .topRight) ?? true
        left = try container.decodeIfPresent(Bool.self, forKey: .left) ?? true
        right = try container.decodeIfPresent(Bool.self, forKey: .right) ?? true
        bottomLeft = try container.decodeIfPresent(Bool.self, forKey: .bottomLeft) ?? true
        bottom = try container.decodeIfPresent(Bool.self, forKey: .bottom) ?? true
        bottomRight = try container.decodeIfPresent(Bool.self, forKey: .bottomRight) ?? true
    }

    func isZoneEnabled(_ zone: EdgeZone) -> Bool {
        switch zone {
        case .topLeft: return topLeft
        case .top: return top
        case .topRight: return topRight
        case .left: return left
        case .right: return right
        case .bottomLeft: return bottomLeft
        case .bottom: return bottom
        case .bottomRight: return bottomRight
        }
    }

    mutating func setZone(_ zone: EdgeZone, enabled: Bool) {
        switch zone {
        case .topLeft: topLeft = enabled
        case .top: top = enabled
        case .topRight: topRight = enabled
        case .left: left = enabled
        case .right: right = enabled
        case .bottomLeft: bottomLeft = enabled
        case .bottom: bottom = enabled
        case .bottomRight: bottomRight = enabled
        }
    }
}
