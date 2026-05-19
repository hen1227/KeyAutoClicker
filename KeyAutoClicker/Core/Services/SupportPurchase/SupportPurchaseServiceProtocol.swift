//
//  SupportPurchaseServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/12/26.
//

import Combine
import Foundation

struct SupportProduct: Equatable, Identifiable {
    let id: String
    let displayName: String
    let displayDescription: String
    let displayPrice: String
}

enum SupportPurchaseMessageStyle: Equatable {
    case info
    case success
    case error
}

struct SupportPurchaseMessage: Equatable {
    let text: String
    let style: SupportPurchaseMessageStyle
}

struct SupportPurchaseState: Equatable {
    var product: SupportProduct?
    var isSupporter = false
    var isLoadingProduct = false
    var isPurchasing = false
    var isRestoring = false
    var message: SupportPurchaseMessage?

    var isBusy: Bool {
        isLoadingProduct || isPurchasing || isRestoring
    }
}

enum SupportProductIdentifiers {
    static let developerTip = "com.henhen1227.KeyAutoClicker.support"
}

@MainActor
protocol SupportPurchaseServiceProtocol: AnyObject {
    var state: SupportPurchaseState { get }
    var statePublisher: AnyPublisher<SupportPurchaseState, Never> { get }

    func start()
    func loadProducts() async
    func purchaseSupport() async
    func restorePurchases() async
}
