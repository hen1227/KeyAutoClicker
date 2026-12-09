//
//  DisabledSupportPurchaseService.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/13/26.
//

import Combine
import Foundation

@MainActor
final class DisabledSupportPurchaseService: ObservableObject, SupportPurchaseServiceProtocol {
    @Published private(set) var state = SupportPurchaseState(message: disabledMessage)

    var statePublisher: AnyPublisher<SupportPurchaseState, Never> {
        $state.eraseToAnyPublisher()
    }

    func start() {
        state = disabledState
    }

    func loadProducts() async {
        state = disabledState
    }

    func purchaseSupport() async {
        state = disabledState
    }

    func restorePurchases() async {
        state = disabledState
    }

    private var disabledState: SupportPurchaseState {
        SupportPurchaseState(message: Self.disabledMessage)
    }

    private static let disabledMessage = SupportPurchaseMessage(
        text: String(localized: "Support purchases are temporarily disabled for local testing.", comment: "Support purchase status when StoreKit support is disabled in local builds."),
        style: .info
    )
}
