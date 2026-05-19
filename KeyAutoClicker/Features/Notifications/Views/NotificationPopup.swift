//
//  NotificationPopupView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct NotificationPopupView: View {
    let data: NotificationData
    var isCompact: Bool = false
    @State private var isVisible = false
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Icon — user-chosen emoji takes precedence over the action's SF Symbol
            if let emoji = data.metadata?.emoji, !emoji.isEmpty {
                Text(emoji)
                    .font(.system(size: isCompact ? 20 : 28))
                    .frame(width: isCompact ? 24 : 32, height: isCompact ? 24 : 32)
            } else if let icon = data.metadata?.icon {
                Image(systemName: icon)
                    .font(.system(size: isCompact ? 16 : 24))
                    .frame(width: isCompact ? 20 : 32, height: isCompact ? 20 : 32)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(data.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                if !isCompact {
                    if let subtitle = data.subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    
                    // Metadata row
                    if hasMetadata {
                        HStack(spacing: 8) {
                            if let keybind = data.metadata?.keybind {
                                Text(keybind)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            
                            if let stopKey = data.metadata?.stopKeybind {
                                Text("Stop: \(stopKey)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            
                            if let cps = data.metadata?.cps {
                                Text("\(cps) CPS")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            
            Spacer(minLength: 0)
        }
        .padding(isCompact ? 10 : 14)
        .background(backgroundView)
        .cornerRadius(12)
        .overlay(borderOverlay)
        .scaleEffect(isVisible ? 1 : 0.8)
        .opacity(isVisible ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isVisible = true
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var hasMetadata: Bool {
        data.metadata?.keybind != nil || data.metadata?.cps != nil
    }
    
    @ViewBuilder
    private var backgroundView: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
            
            // Tint overlay
            backgroundColor
                .opacity(0.15)
        }
    }
    
    private var backgroundColor: Color {
        switch data.style {
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        case .standard: return .clear
        }
    }
    
    private var borderOverlay: some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(borderColor, lineWidth: 1)
    }
    
    private var borderColor: Color {
        switch data.style {
        case .success: return .green.opacity(0.3)
        case .warning: return .orange.opacity(0.3)
        case .error: return .red.opacity(0.3)
        case .standard: return Color.primary.opacity(0.1)
        }
    }
}
