//
//  MockSupportPurchaseService.swift
//  KeyAutoClickerTests
//
//  Created by Codex on 5/12/26.
//

@testable import KeyAutoClicker
import Combine
import Foundation

@MainActor
final class MockSupportPurchaseService: SupportPurchaseServiceProtocol {
    let stateSubject = CurrentValueSubject<SupportPurchaseState, Never>(SupportPurchaseState())

    var state: SupportPurchaseState {
        get { stateSubject.value }
        set { stateSubject.send(newValue) }
    }

    var statePublisher: AnyPublisher<SupportPurchaseState, Never> {
        stateSubject.eraseToAnyPublisher()
    }

    var startCallCount = 0
    var loadProductsCallCount = 0
    var purchaseSupportCallCount = 0
    var restorePurchasesCallCount = 0

    func start() {
        startCallCount += 1
    }

    func loadProducts() async {
        loadProductsCallCount += 1
    }

    func purchaseSupport() async {
        purchaseSupportCallCount += 1
    }

    func restorePurchases() async {
        restorePurchasesCallCount += 1
    }

    func reset() {
        stateSubject.send(SupportPurchaseState())
        startCallCount = 0
        loadProductsCallCount = 0
        purchaseSupportCallCount = 0
        restorePurchasesCallCount = 0
    }
}
