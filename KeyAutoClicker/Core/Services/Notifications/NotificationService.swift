//
//  NotificationService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI
import Combine

@MainActor
final class NotificationService: ObservableObject, NotificationServiceProtocol {
    
    // MARK: - Published State
    
    @Published private(set) var activeNotifications: [UUID: NotificationData] = [:]
    @Published private(set) var placement: NotificationPlacement = .topRight {
        didSet {
            keyValueStore.set(placement.rawValue, forKey: "notificationPlacement")
            Task {
                await layoutPopups(animated: true)
            }
        }
    }
    
    @Published private(set) var isCompact: Bool = false {
        didSet {
            keyValueStore.set(isCompact, forKey: "useCompactNotifications")
            
            // Update all existing windows
            for window in windows.values {
                window.setCompactMode(isCompact)
            }
            
            Task {
                 await layoutPopups(animated: true)
            }
        }
    }
    
    // MARK: - Public Properties
    
    var activeNotificationsPublisher: AnyPublisher<[UUID: NotificationData], Never> {
        $activeNotifications.eraseToAnyPublisher()
    }
    
    // MARK: - Dependencies
    
    private let keyValueStore: KeyValueStore
    private let timerScheduler: TimerScheduling
    private let screenInfo: ScreenInfo
    private let windowFactory: NotificationWindowFactory
    private let animationRunner: AnimationRunner
    
    // MARK: - Private Properties
    
    private var windows: [UUID: NotificationWindowProtocol] = [:]
    private var displayOrder: [UUID] = []
    private var defaultDuration: TimeInterval = 2.0
    private var dismissTimers: [UUID: TimerCancellable] = [:]
    
    // Window configuration
    // Window configuration
    private let windowWidth: CGFloat = 320
    private var windowHeight: CGFloat {
        isCompact ? 45 : 90
    }
    private let spacing: CGFloat = 8
    
    // MARK: - Initialization
    
    init(
        keyValueStore: KeyValueStore = UserDefaults.standard,
        timerScheduler: TimerScheduling = SystemTimerScheduler(),
        screenInfo: ScreenInfo = SystemScreenInfo(),
        windowFactory: NotificationWindowFactory? = nil,
        animationRunner: AnimationRunner = SystemAnimationRunner()
    ) {
        self.keyValueStore = keyValueStore
        self.timerScheduler = timerScheduler
        self.screenInfo = screenInfo
        self.windowFactory = windowFactory ?? SystemNotificationWindowFactory()
        self.animationRunner = animationRunner
        
        loadSettings()
    }
    
    // MARK: - Public Methods
    
    func showPopup(
        title: String,
        subtitle: String? = nil,
        metadata: NotificationMetadata? = nil,
        style: NotificationStyle = .standard,
        duration: TimeInterval? = nil,
        id: UUID = UUID()
    ) {
        // Cancel existing timer if updating
        dismissTimers[id]?.invalidate()
        dismissTimers.removeValue(forKey: id)
        
        // Create or update notification data
        let notification = NotificationData(
            id: id,
            title: title,
            subtitle: subtitle,
            metadata: metadata,
            style: style,
            duration: duration
        )
        
        activeNotifications[id] = notification
        
        // Create or update window
        if let existingWindow = windows[id] {
            // Update existing window
            existingWindow.updateContent(with: notification)
        } else {
            // Create new window
            createWindow(for: notification)
            displayOrder.append(id)
        }
        
        // Layout all popups
        Task {
            await layoutPopups(animated: true)
        }
        
        // Schedule dismissal if duration is positive
        let resolvedDuration = duration ?? defaultDuration
        if resolvedDuration > 0 {
            let timer = timerScheduler.schedule(
                interval: resolvedDuration,
                repeats: false
            ) { [weak self] in
                Task { @MainActor in
                    await self?.dismissPopup(id: id)
                }
            }
            dismissTimers[id] = timer
        }
    }
    
    func dismissPopup(id: UUID) async {
        // Cancel timer
        dismissTimers[id]?.invalidate()
        dismissTimers.removeValue(forKey: id)
        
        // Remove immediately
        if let window = windows[id] {
            window.orderOut(nil)
            window.close()
            
            windows.removeValue(forKey: id)
            activeNotifications.removeValue(forKey: id)
            displayOrder.removeAll { $0 == id }
            await layoutPopups(animated: false)
        }
    }
    
    func dismissAllPopups() async {
        // Cancel all timers
        dismissTimers.values.forEach { $0.invalidate() }
        dismissTimers.removeAll()
        
        // Dismiss all windows
        let allIDs = Array(windows.keys)
        
        await withTaskGroup(of: Void.self) { group in
            for id in allIDs {
                group.addTask {
                    await self.dismissPopup(id: id)
                }
            }
        }
    }
    
    func setPlacement(_ newPlacement: NotificationPlacement) {
        placement = newPlacement
    }
    
    func setCompactMode(_ enabled: Bool) {
        isCompact = enabled
    }
    
    func setDefaultDuration(_ duration: TimeInterval) {
        self.defaultDuration = max(0.5, duration)
        keyValueStore.set(defaultDuration, forKey: "notificationDuration")
    }
    
    // MARK: - Private Methods
    
    private func loadSettings() {
        if let savedPlacement = keyValueStore.string(forKey: "notificationPlacement"),
           let placement = NotificationPlacement(rawValue: savedPlacement) {
            self.placement = placement
        }
        
        // Default to false if not found
        isCompact = keyValueStore.bool(forKey: "useCompactNotifications")
        
        let savedDuration = keyValueStore.double(forKey: "notificationDuration")
        
        if savedDuration > 0 {
            defaultDuration = savedDuration
        }
    }
    
    private func createWindow(for notification: NotificationData) {
        let window = windowFactory.createWindow(
            contentRect: NSRect(x: 0, y: 0, width: windowWidth, height: windowHeight),
            notification: notification
        )
        
        window.setCompactMode(isCompact)
        
        windows[notification.id] = window
        window.orderFrontRegardless()
    }
    
    private func layoutPopups(animated: Bool) async {
        guard let screen = screenInfo.mainScreen() else { return }
        
        for (index, id) in displayOrder.enumerated() {
            guard let window = windows[id] else { continue }
            
            let targetOrigin = placement.calculatePosition(
                in: screen.visibleFrame,
                index: index,
                windowSize: NSSize(width: windowWidth, height: windowHeight),
                spacing: spacing
            )
            
            // Update frame (position and size)
            let newFrame = NSRect(origin: targetOrigin, size: NSSize(width: windowWidth, height: windowHeight))
            window.setFrame(newFrame, display: true)
        }
    }
}
