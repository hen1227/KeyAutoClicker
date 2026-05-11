//
//  EdgeLimitsPreviewOverlay.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/3/26.
//

import SwiftUI

/// Full-screen overlay that visualizes which edges and corners will trigger
/// the failsafe. Drawn in the local coordinate space of a borderless window
/// covering an entire screen. The threshold is interpreted as a strip width
/// (in points) along each enabled edge / corner.
struct EdgeLimitsPreviewOverlay: View {
    let limits: EdgeLimits

    private let fillColor = Color.red.opacity(0.22)
    private let strokeColor = Color.red.opacity(0.75)

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let t = max(0, min(limits.threshold, min(size.width, size.height) / 2))

            ZStack {
                // Edge strips — exclude the corner regions to avoid overdraw
                if limits.top {
                    zone(rect: CGRect(x: t, y: 0, width: max(0, size.width - 2 * t), height: t))
                }
                if limits.bottom {
                    zone(rect: CGRect(x: t, y: size.height - t, width: max(0, size.width - 2 * t), height: t))
                }
                if limits.left {
                    zone(rect: CGRect(x: 0, y: t, width: t, height: max(0, size.height - 2 * t)))
                }
                if limits.right {
                    zone(rect: CGRect(x: size.width - t, y: t, width: t, height: max(0, size.height - 2 * t)))
                }

                // Corner squares
                if limits.topLeft {
                    zone(rect: CGRect(x: 0, y: 0, width: t, height: t))
                }
                if limits.topRight {
                    zone(rect: CGRect(x: size.width - t, y: 0, width: t, height: t))
                }
                if limits.bottomLeft {
                    zone(rect: CGRect(x: 0, y: size.height - t, width: t, height: t))
                }
                if limits.bottomRight {
                    zone(rect: CGRect(x: size.width - t, y: size.height - t, width: t, height: t))
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func zone(rect: CGRect) -> some View {
        Rectangle()
            .fill(fillColor)
            .overlay(
                Rectangle()
                    .stroke(strokeColor, lineWidth: 1)
            )
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }
}
