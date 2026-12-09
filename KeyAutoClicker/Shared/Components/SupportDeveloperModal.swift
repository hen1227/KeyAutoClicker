//
//  SupportDeveloperModal.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/12/26.
//

import SwiftUI

enum SupportDeveloperStyle {
    static let accentGradient = LinearGradient(
        colors: [
            Color(red: 0.77, green: 0.10, blue: 0.98),
            Color(red: 1.00, green: 0.20, blue: 0.54),
            Color(red: 1.00, green: 0.35, blue: 0.28)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )
}

struct SupportDeveloperOption: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let price: String
    let systemImage: String

    init(
        id: String,
        title: String,
        subtitle: String,
        price: String,
        systemImage: String
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.price = price
        self.systemImage = systemImage
    }

    static let defaultOption = SupportDeveloperOption(
        id: SupportProductIdentifiers.developerTip,
        title: String(localized: "Support KeyAutoClicker", comment: "Fallback StoreKit product title for supporting the developer."),
        subtitle: String(localized: "One-time tip", comment: "Fallback StoreKit product subtitle for a one-time support purchase."),
        price: "",
        systemImage: "heart.fill"
    )

    init(product: SupportProduct) {
        self.init(
            id: product.id,
            title: product.displayName.isEmpty ? Self.defaultOption.title : product.displayName,
            subtitle: product.displayDescription.isEmpty ? Self.defaultOption.subtitle : product.displayDescription,
            price: product.displayPrice,
            systemImage: Self.defaultOption.systemImage
        )
    }
}

struct SupportDeveloperBenefit: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let color: Color

    static let defaults: [SupportDeveloperBenefit] = [
        SupportDeveloperBenefit(
            id: "badge",
            title: String(localized: "Supporter Badge", comment: "Support purchase benefit title."),
            subtitle: String(localized: "A tiny thank-you for being one of the real ones", comment: "Support purchase benefit subtitle."),
            systemImage: "heart.circle.fill",
            color: .pink
        ),
        SupportDeveloperBenefit(
            id: "developer",
            title: String(localized: "Happy Developer", comment: "Support purchase benefit title."),
            subtitle: String(localized: "Seriously, this makes my day", comment: "Support purchase benefit subtitle."),
            systemImage: "face.smiling",
            color: .yellow
        ),
        SupportDeveloperBenefit(
            id: "polish",
            title: String(localized: "New features", comment: "Support purchase benefit title."),
            subtitle: String(localized: "Funds bug fixes and new macros and settings", comment: "Support purchase benefit subtitle."),
            systemImage: "sparkles",
            color: .purple
        )
    ]
}

struct SupportDeveloperModal: View {
    let appName: String
    let state: SupportPurchaseState
    let benefits: [SupportDeveloperBenefit]
    let onPurchaseSupport: () -> Void
    let onRestorePurchases: () -> Void
    let onLeaveReview: () -> Void
    let onDismiss: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var backgroundColor: Color {
        Color(nsColor: .windowBackgroundColor)
    }

    private var panelColor: Color {
        Color(nsColor: .controlBackgroundColor)
    }

    private var borderColor: Color {
        Color(nsColor: .separatorColor)
    }

    private var subtleFillColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)
    }

    private var subtleBorderColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private var accentShadowColor: Color {
        colorScheme == .dark ? Color.pink.opacity(0.28) : Color.pink.opacity(0.18)
    }

    init(
        appName: String = "KeyAutoClicker",
        state: SupportPurchaseState,
        benefits: [SupportDeveloperBenefit] = SupportDeveloperBenefit.defaults,
        onPurchaseSupport: @escaping () -> Void,
        onRestorePurchases: @escaping () -> Void,
        onLeaveReview: @escaping () -> Void = {},
        onDismiss: @escaping () -> Void = {}
    ) {
        self.appName = appName
        self.state = state
        self.benefits = benefits
        self.onPurchaseSupport = onPurchaseSupport
        self.onRestorePurchases = onRestorePurchases
        self.onLeaveReview = onLeaveReview
        self.onDismiss = onDismiss
    }

    var body: some View {
        Group {
            if state.isSupporter {
                supporterBody
            } else {
                purchaseBody
            }
        }
        .padding(24)
        .frame(width: 410)
        .background(backgroundColor)
    }

    private var purchaseBody: some View {
        VStack(spacing: 20) {
            topBar
            hero
            benefitsSection
            purchaseSection
            otherWaysSection
        }
    }

    private var supporterBody: some View {
        VStack(spacing: 22) {
            topBar

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(SupportDeveloperStyle.accentGradient)
                        .frame(width: 86, height: 86)
                        .shadow(color: accentShadowColor, radius: 20, x: 0, y: 10)

                    SupportHeartIcon(size: 34)
                }

                VStack(spacing: 9) {
                    SupporterBadge()

                    Text("Thanks for supporting\n\(appName)")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Your badge is unlocked. Thanks for helping keep \(appName) free, useful, and made by an actual human.")
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 330)
                }
            }

            supporterUnlockedPanel
            supporterActions
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()

            Button {
                dismiss()
                onDismiss()
            } label: {
                Text("Done")
                    .font(.callout.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(subtleFillColor)
                    )
                    .overlay(
                        Capsule()
                            .stroke(subtleBorderColor, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.cancelAction)
        }
    }

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(SupportDeveloperStyle.accentGradient)
                    .frame(width: 76, height: 76)
                    .shadow(color: accentShadowColor, radius: 18, x: 0, y: 8)

                SupportHeartIcon(size: 30)
            }

            VStack(spacing: 7) {
                Text("Support \(appName)")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.primary)

                if state.isSupporter {
                    SupporterBadge()
                }

                Text("\(appName) stays free. This is just a one-time tip if you've appreciated the app.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 330)
            }
        }
    }

    private var benefitsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("What You Get")
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)

            VStack(spacing: 8) {
                ForEach(benefits) { benefit in
                    benefitRow(benefit)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func benefitRow(_ benefit: SupportDeveloperBenefit) -> some View {
        HStack(spacing: 12) {
            Image(systemName: benefit.systemImage)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(benefit.color)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(benefit.color.opacity(0.14))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(benefit.title)
                    .font(.callout.weight(.semibold))
                    .foregroundColor(.primary)

                Text(benefit.subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(panelColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: 1)
        )
    }

    private var purchaseSection: some View {
        VStack(spacing: 10) {
            if state.isLoadingProduct && state.product == nil {
                loadingProductStatus
            } else if let product = state.product {
                purchaseButton(for: SupportDeveloperOption(product: product))
            } else {
                unavailablePurchaseStatus
            }

            restoreButton

            if let message = state.message {
                purchaseMessage(message)
            }
        }
    }

    private var supporterUnlockedPanel: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 23, weight: .bold))
                .foregroundColor(.green)

            VStack(alignment: .leading, spacing: 3) {
                Text("Supporter Badge Unlocked")
                    .font(.headline.weight(.semibold))
                    .foregroundColor(.primary)

                Text("It appears in the main window and Settings whenever support is active.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(panelColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: 1)
        )
    }

    private var supporterActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
                .overlay(borderColor)

            Text("Spread the Word")
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)

            Text("A quick rating or review is another free way to say thanks and boost my ego a little.")
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                onLeaveReview()
            } label: {
                Label("Rate on the App Store", systemImage: "star.fill")
                    .font(.callout.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(panelColor)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(borderColor, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var loadingProductStatus: some View {
        HStack(spacing: 10) {
            ProgressView()
                .controlSize(.small)

            Text("Loading support option…")
                .font(.callout.weight(.medium))
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(panelColor)
        )
    }

    private var unavailablePurchaseStatus: some View {
        HStack(spacing: 12) {
            Image(systemName: "cart.badge.questionmark")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 3) {
                Text("Support Option Unavailable")
                    .font(.headline.weight(.semibold))
                    .foregroundColor(.primary)

                Text("The App Store purchase is not available on this device yet.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(panelColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: 1)
        )
    }

    private func purchaseButton(for supportOption: SupportDeveloperOption) -> some View {
        Button {
            onPurchaseSupport()
        } label: {
            HStack(spacing: 12) {
                if state.isPurchasing {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    if state.isPurchasing {
                        Text("Purchasing…")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                    } else {
                        Text(supportOption.title)
                            .font(.headline.weight(.bold))
                            .foregroundColor(.white)
                    }

                    if !supportOption.subtitle.isEmpty {
                        Text(supportOption.subtitle)
                            .font(.caption.weight(.medium))
                            .foregroundColor(.white.opacity(0.78))
                    }
                }

                Spacer()

                if !supportOption.price.isEmpty {
                    Text(supportOption.price)
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(SupportDeveloperStyle.accentGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: accentShadowColor, radius: 16, x: 0, y: 8)
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(state.isBusy)
    }

    private var restoreButton: some View {
        Button {
            onRestorePurchases()
        } label: {
            Text(state.isRestoring ? String(localized: "Restoring…", comment: "Restore purchases in-progress button title.") : String(localized: "Restore Purchases", comment: "Restore purchases button title."))
        }
        .buttonStyle(.link)
        .font(.caption.weight(.semibold))
        .foregroundColor(.accentColor)
        .disabled(state.isBusy)
    }

    private func purchaseMessage(_ message: SupportPurchaseMessage) -> some View {
        Label(message.text, systemImage: messageIcon(for: message.style))
            .font(.caption)
            .foregroundColor(messageColor(for: message.style))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func messageIcon(for style: SupportPurchaseMessageStyle) -> String {
        switch style {
        case .info:
            return "info.circle"
        case .success:
            return "checkmark.circle.fill"
        case .error:
            return "exclamationmark.triangle.fill"
        }
    }

    private func messageColor(for style: SupportPurchaseMessageStyle) -> Color {
        switch style {
        case .info:
            return .secondary
        case .success:
            return .green
        case .error:
            return .red
        }
    }

    private var otherWaysSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
                .overlay(borderColor)

            Text("More Ways to Say Thanks")
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)

            VStack(alignment: .leading, spacing: 12) {
                Text("You can also boost my ego for free by leaving a quick rating or review.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    onLeaveReview()
                } label: {
                    Label("Rate on the App Store", systemImage: "star.fill")
                        .font(.callout.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(panelColor)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(borderColor, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .foregroundColor(.primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SupporterBadge: View {
    let compact: Bool

    init(compact: Bool = false) {
        self.compact = compact
    }

    var body: some View {
        Label {
            Text("Supporter")
                .font(compact ? .caption2.weight(.bold) : .caption.weight(.bold))
                .foregroundColor(.white)
        } icon: {
            SupportHeartIcon(size: compact ? 9 : 10)
        }
        .padding(.horizontal, compact ? 7 : 9)
        .padding(.vertical, compact ? 3 : 4)
        .background(
            Capsule()
                .fill(SupportDeveloperStyle.accentGradient)
        )
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: Color.pink.opacity(compact ? 0.12 : 0.18), radius: compact ? 4 : 6, x: 0, y: 2)
        .fixedSize()
        .accessibilityLabel(String(localized: "Supporter badge", comment: "Accessibility label for the supporter badge."))
    }
}

struct SupportHeartButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SupportHeartIcon(size: 13)
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(SupportDeveloperStyle.accentGradient)
                )
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
                .shadow(color: Color.pink.opacity(0.22), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .help(String(localized: "Support KeyAutoClicker", comment: "Help text for opening the support modal."))
        .accessibilityLabel(String(localized: "Support KeyAutoClicker", comment: "Accessibility label for opening the support modal."))
    }
}

private struct SupportHeartIcon: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: size, weight: .bold))
            .foregroundColor(.white)
    }
}
