//
//  SupportPurchaseService.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/12/26.
//

import Combine
import Foundation
import StoreKit

@MainActor
final class SupportPurchaseService: ObservableObject, SupportPurchaseServiceProtocol {
    @Published private(set) var state = SupportPurchaseState()

    var statePublisher: AnyPublisher<SupportPurchaseState, Never> {
        $state.eraseToAnyPublisher()
    }

    private let supportProductID: String
    private var productsByID: [String: Product] = [:]
    private var transactionUpdatesTask: Task<Void, Never>?
    private var hasStarted = false

    init(supportProductID: String = SupportProductIdentifiers.developerTip) {
        self.supportProductID = supportProductID
    }

    deinit {
        transactionUpdatesTask?.cancel()
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        transactionUpdatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(transactionUpdate: result)
            }
        }

        Task {
            await loadProducts()
        }
    }

    func loadProducts() async {
        if productsByID[supportProductID] != nil {
            await refreshEntitlements()
            return
        }

        state.isLoadingProduct = true
        state.message = nil

        do {
            let products = try await Product.products(for: [supportProductID])
            productsByID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })

            if let product = productsByID[supportProductID] {
                state.product = SupportProduct(product: product)
            } else {
                state.product = nil
                state.message = SupportPurchaseMessage(
                    text: String(localized: "Support purchases are not available yet.", comment: "Support purchase status message."),
                    style: .info
                )
            }
        } catch {
            state.product = nil
            state.message = SupportPurchaseMessage(
                text: String(localized: "Support purchases could not be loaded.", comment: "Support purchase error message."),
                style: .error
            )
        }

        state.isLoadingProduct = false
        await refreshEntitlements()
    }

    func purchaseSupport() async {
        if state.isSupporter {
            state.message = SupportPurchaseMessage(
                text: String(localized: "Thanks again. Supporter perks are already unlocked.", comment: "Support purchase status shown when already purchased."),
                style: .success
            )
            return
        }

        if productsByID[supportProductID] == nil {
            await loadProducts()
        }

        guard let product = productsByID[supportProductID] else {
            state.message = SupportPurchaseMessage(
                text: String(localized: "Support purchases are not available yet.", comment: "Support purchase status message."),
                style: .info
            )
            return
        }

        state.isPurchasing = true
        state.message = nil

        do {
            let result = try await product.purchase()

            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                state.message = SupportPurchaseMessage(
                    text: String(localized: "Thank you for supporting KeyAutoClicker.", comment: "Support purchase success message."),
                    style: .success
                )

            case .userCancelled:
                state.message = nil

            case .pending:
                state.message = SupportPurchaseMessage(
                    text: String(localized: "Purchase pending approval.", comment: "Support purchase pending message."),
                    style: .info
                )

            @unknown default:
                state.message = SupportPurchaseMessage(
                    text: String(localized: "The purchase did not complete.", comment: "Support purchase fallback error message."),
                    style: .error
                )
            }
        } catch {
            state.message = SupportPurchaseMessage(
                text: error.localizedDescription,
                style: .error
            )
        }

        state.isPurchasing = false
    }

    func restorePurchases() async {
        state.isRestoring = true
        state.message = nil

        do {
            try await AppStore.sync()
            await refreshEntitlements()

            state.message = SupportPurchaseMessage(
                text: state.isSupporter
                    ? String(localized: "Support purchase restored.", comment: "Restore purchases success message.")
                    : String(localized: "No support purchase was found.", comment: "Restore purchases status when no purchase exists."),
                style: state.isSupporter ? .success : .info
            )
        } catch {
            state.message = SupportPurchaseMessage(
                text: String(localized: "Purchases could not be restored.", comment: "Restore purchases error message."),
                style: .error
            )
        }

        state.isRestoring = false
    }

    private func refreshEntitlements() async {
        var isSupporter = false

        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            guard transaction.productID == supportProductID else { continue }
            guard transaction.revocationDate == nil else { continue }

            isSupporter = true
            break
        }

        state.isSupporter = isSupporter
    }

    private func handle(transactionUpdate result: VerificationResult<Transaction>) async {
        guard let transaction = try? checkVerified(result) else {
            state.message = SupportPurchaseMessage(
                text: String(localized: "A support purchase update could not be verified.", comment: "Support purchase transaction verification error message."),
                style: .error
            )
            return
        }

        await transaction.finish()
        await refreshEntitlements()
    }

    private nonisolated func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value):
            return value
        case .unverified:
            throw SupportPurchaseVerificationError()
        }
    }
}

private struct SupportPurchaseVerificationError: LocalizedError {
    var errorDescription: String? {
        String(localized: "The purchase could not be verified.", comment: "Support purchase verification error description.")
    }
}

private extension SupportProduct {
    init(product: Product) {
        self.init(
            id: product.id,
            displayName: product.displayName,
            displayDescription: product.description,
            displayPrice: product.displayPrice
        )
    }
}
