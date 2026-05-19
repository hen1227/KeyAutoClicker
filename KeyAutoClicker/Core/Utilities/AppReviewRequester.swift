//
//  AppReviewRequester.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/12/26.
//

import AppKit
import StoreKit

@MainActor
enum AppReviewRequester {
    static func requestReview() {
        guard let viewController = NSApplication.shared.keyWindow?.contentViewController
            ?? NSApplication.shared.windows.first(where: { $0.isVisible })?.contentViewController else {
            return
        }

        AppStore.requestReview(in: viewController)
    }
}
