//
//  MacroEmptyStateView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import SwiftUI

// Layout tiers, chosen by available height below the header.
// Each tier's content is sized to fit within the tier's lower bound.
//
// tight   (<310 pt): content ~252 pt  — inline hero, no label
// compact (310–530): content ~295 pt  — inline hero + tagline, label
// regular (≥530 pt): content ~507 pt  — vertical hero, label, tip
private enum Tier {
    case tight, compact, regular

    init(height: CGFloat) {
        if height < 310 { self = .tight }
        else if height < 530 { self = .compact }
        else { self = .regular }
    }

    var topPadding:       CGFloat { switch self { case .tight: 8;  case .compact: 10; case .regular: 20 } }
    var sectionSpacing:   CGFloat { switch self { case .tight: 8;  case .compact: 10; case .regular: 16 } }
    var horizontalPadding:CGFloat { self == .tight ? 14 : 20 }
    var rowSpacing:       CGFloat { self == .tight ? 6  : 8 }
    var showsSectionLabel:Bool    { self != .tight }
    var showsTip:         Bool    { self == .regular }
    var isInlineHero:     Bool    { self != .regular }
    var showsTagline:     Bool    { self != .tight }

    // Hero icon
    var iconSize: CGFloat { switch self { case .tight: 40; case .compact: 50; case .regular: 72 } }
    var iconCornerRadius: CGFloat { switch self { case .tight: 9; case .compact: 11; case .regular: 16 } }
    var glowMultiplier: CGFloat { self == .regular ? 1.5 : 1.4 }
    var glowSize: CGFloat { iconSize * glowMultiplier }

    // Text sizes
    var titleSize: CGFloat { switch self { case .tight: 17; case .compact: 17; case .regular: 22 } }
    var taglineFont: Font { self == .regular ? .callout : .caption }
}

struct MacroEmptyStateView: View {
    let onCreateAutoClicker: () -> Void
    let onCreateAutoKeyPress: () -> Void
    let onCreateTextInput: () -> Void
    let onCreateKeySequence: () -> Void
    let onImport: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let tier = Tier(height: proxy.size.height)

            ScrollView {
                content(for: tier)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: proxy.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [
                        Color(NSColor.windowBackgroundColor),
                        Color.accentColor.opacity(0.05)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
        }
    }

    // MARK: - Content

    private func content(for tier: Tier) -> some View {
        VStack(spacing: tier.sectionSpacing) {
            hero(for: tier)
                .padding(.top, tier.topPadding)

            actionSection(for: tier)
                .padding(.horizontal, tier.horizontalPadding)

            if tier.showsTip {
                tipFooter
                    .padding(.horizontal, tier.horizontalPadding)
                    .padding(.bottom, 12)
            }
        }
    }

    // MARK: - Hero

    @ViewBuilder
    private func hero(for tier: Tier) -> some View {
        if tier.isInlineHero {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.accentColor.opacity(0.4), Color.accentColor.opacity(0)],
                                center: .center,
                                startRadius: 0,
                                endRadius: tier.glowSize / 2
                            )
                        )
                        .frame(width: tier.glowSize, height: tier.glowSize)
                        .blur(radius: 5)

                    Image("Icon")
                        .resizable()
                        .frame(width: tier.iconSize, height: tier.iconSize)
                        .clipShape(RoundedRectangle(cornerRadius: tier.iconCornerRadius, style: .continuous))
                        .shadow(color: Color.black.opacity(0.14), radius: 5, x: 0, y: 2)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Welcome to KeyAutoClicker")
                        .font(.system(size: tier.titleSize, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    if tier.showsTagline {
                        Text("Automate clicks and keystrokes.")
                            .font(tier.taglineFont)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, tier.horizontalPadding)
        } else {
            // Vertical hero for regular tier
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.accentColor.opacity(0.32), Color.accentColor.opacity(0)],
                                center: .center,
                                startRadius: 0,
                                endRadius: tier.glowSize / 2
                            )
                        )
                        .frame(width: tier.glowSize, height: tier.glowSize)
                        .blur(radius: 10)

                    Image("Icon")
                        .resizable()
                        .frame(width: tier.iconSize, height: tier.iconSize)
                        .clipShape(RoundedRectangle(cornerRadius: tier.iconCornerRadius, style: .continuous))
                        .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
                }

                VStack(spacing: 5) {
                    Text("Welcome to KeyAutoClicker")
                        .font(.system(size: tier.titleSize, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)

                    Text("Automate clicks and keystrokes with a single shortcut.")
                        .font(tier.taglineFont)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Action section

    @ViewBuilder
    private func actionSection(for tier: Tier) -> some View {
        if tier.showsSectionLabel {
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel
                buttonStack(rowSpacing: tier.rowSpacing)
            }
        } else {
            buttonStack(rowSpacing: tier.rowSpacing)
        }
    }

    private func buttonStack(rowSpacing: CGFloat) -> some View {
        VStack(spacing: rowSpacing) {
            QuickStartRow(
                icon: "cursorarrow.click",
                title: "Auto Clicker",
                subtitle: "Automate mouse clicks",
                accessibilityID: "Create Auto Clicker",
                color: .blue,
                action: onCreateAutoClicker
            )
            QuickStartRow(
                icon: "keyboard",
                title: "Auto Key Press",
                subtitle: "Press keys repeatedly",
                accessibilityID: "Create Auto Key Press",
                color: .purple,
                action: onCreateAutoKeyPress
            )
            QuickStartRow(
                icon: "text.cursor",
                title: "Type Text",
                subtitle: "Type a block of text on trigger",
                accessibilityID: "Create Type Text",
                color: .orange,
                action: onCreateTextInput
            )
            QuickStartRow(
                icon: "keyboard.badge.ellipsis",
                title: "Key Sequence",
                subtitle: "Record a timed keyboard timeline",
                accessibilityID: "Create Key Sequence",
                color: .indigo,
                action: onCreateKeySequence
            )
            QuickStartRow(
                icon: "square.and.arrow.down",
                title: "Import Macro",
                subtitle: "Load a saved .json macro",
                accessibilityID: "Import Macro",
                color: .green,
                action: onImport
            )
        }
    }

    // MARK: - Section label

    private var sectionLabel: some View {
        Text("Get Started")
            .font(.caption.weight(.semibold))
            .foregroundColor(.secondary)
            .textCase(.uppercase)
            .tracking(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Tip footer

    private var tipFooter: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(
                    LinearGradient(
                        colors: [.orange, .yellow],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text("Pro Tip")
                    .font(.caption.weight(.bold))
                Text("Drop a .json macro file anywhere on this window to import it instantly.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(0.09))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.18), lineWidth: 1)
        )
    }
}

// MARK: - Row button

private struct QuickStartRow: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let accessibilityID: String
    let color: Color
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.95), color.opacity(0.65)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: color.opacity(0.3), radius: 4, x: 0, y: 2)

                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(isHovered ? color : .secondary)
                    .offset(x: isHovered ? 2 : 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isHovered ? color.opacity(0.5) : Color.primary.opacity(0.08),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: isHovered ? color.opacity(0.18) : Color.black.opacity(0.03),
                radius: isHovered ? 6 : 2,
                x: 0,
                y: isHovered ? 3 : 1
            )
            .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityIdentifier(accessibilityID)
    }
}
