//
//  NotificationServiceTests.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import XCTest
import Combine
@testable import KeyAutoClicker

@MainActor
class NotificationServiceTests: XCTestCase {
    
    // MARK: - Properties
    
    var mockKeyValueStore: MockKeyValueStore!
    var mockTimerScheduler: MockTimerScheduler!
    var mockScreenInfo: MockScreenInfo!
    var mockWindowFactory: MockNotificationWindowFactory!
    var mockAnimationRunner: MockAnimationRunner!
    var cancellables: Set<AnyCancellable>!
    
    // MARK: - Setup & Teardown
    
    override func setUp() {
        super.setUp()
        
        mockKeyValueStore = MockKeyValueStore()
        mockTimerScheduler = MockTimerScheduler()
        mockScreenInfo = MockScreenInfo()
        mockWindowFactory = MockNotificationWindowFactory()
        mockAnimationRunner = MockAnimationRunner()
        cancellables = []
        
        // Set up a mock screen for layout tests
        mockScreenInfo.mainScreenResult = NSScreen.main // Or create a mock screen if needed
    }
    
    override func tearDown() {
        cancellables = nil
        super.tearDown()
    }
    
    // MARK: - Notification Creation Tests
    
    func testShowPopup_CreatesWindowAndNotification() {
        // Given
        let sut = createNotificationService()
        let notificationId = UUID()
        
        // When
        sut.showPopup(
            title: "Test Title",
            subtitle: "Test Subtitle",
            metadata: NotificationMetadata(icon: "test.icon"),
            duration: 3.0,
            id: notificationId
        )
        
        // Then
        XCTAssertEqual(mockWindowFactory.createWindowCallCount, 1)
        XCTAssertEqual(mockWindowFactory.lastNotification?.title, "Test Title")
        XCTAssertEqual(mockWindowFactory.lastNotification?.subtitle, "Test Subtitle")
        XCTAssertEqual(sut.activeNotifications[notificationId]?.title, "Test Title")
        XCTAssertEqual(mockWindowFactory.lastCreatedWindow?.orderFrontCallCount, 1)
    }
    
    func testShowPopup_WithDuration_SchedulesTimer() {
        // Given
        let sut = createNotificationService()
        
        // When
        sut.showPopup(title: "Timed", duration: 5.0)
        
        // Then
        XCTAssertEqual(mockTimerScheduler.scheduleCallCount, 1)
        XCTAssertEqual(mockTimerScheduler.scheduledInterval, 5.0)
        XCTAssertFalse(mockTimerScheduler.scheduledRepeats ?? true)
    }
    
    func testShowPopup_WithZeroDuration_DoesNotScheduleTimer() {
        // Given
        let sut = createNotificationService()
        
        // When
        sut.showPopup(title: "Persistent", duration: 0)
        
        // Then
        XCTAssertEqual(mockTimerScheduler.scheduleCallCount, 0)
    }
    
    func testShowPopup_WithNilDuration_SchedulesTimerWithDefaultDuration() {
        // Given
        let sut = createNotificationService()
        sut.setDefaultDuration(7.0) // Set a known default

        // When
        sut.showPopup(title: "Default", duration: nil)

        // Then
        XCTAssertEqual(mockTimerScheduler.scheduleCallCount, 1)
        XCTAssertEqual(mockTimerScheduler.scheduledInterval, 7.0)
    }
    
    // MARK: - Dismissal Tests
    
    func testDismissPopup_RemovesNotificationAndWindow() async {
        // Given
        let sut = createNotificationService()
        let notificationId = UUID()
        sut.showPopup(title: "To Dismiss", id: notificationId)
        
        // When
        await sut.dismissPopup(id: notificationId)
        
        // Then
        XCTAssertNil(sut.activeNotifications[notificationId])
        XCTAssertEqual(mockWindowFactory.lastCreatedWindow?.closeCallCount, 1)
        XCTAssertEqual(mockWindowFactory.lastCreatedWindow?.orderOutCallCount, 1)
    }
    
    func testDismissPopup_CancelsTimer() async {
        // Given
        let sut = createNotificationService()
        let notificationId = UUID()
        sut.showPopup(title: "Timed", duration: 10.0, id: notificationId)
        
        // When
        await sut.dismissPopup(id: notificationId)
        
        // Then
        XCTAssertEqual(mockTimerScheduler.lastTimer?.cancelCallCount, 1)
    }
    
    func testDismissAllPopups_RemovesAllNotifications() async {
        // Given
        let sut = createNotificationService()
        let id1 = UUID()
        let id2 = UUID()
        sut.showPopup(title: "First", id: id1)
        sut.showPopup(title: "Second", id: id2)
        
        // When
        await sut.dismissAllPopups()
        
        // Then
        XCTAssertTrue(sut.activeNotifications.isEmpty)
        XCTAssertEqual(mockWindowFactory.createWindowCallCount, 2)
    }
    
    func testDismissAllPopups_RemovesAllNotificationsAndTimers() async {
        // Given
        let sut = createNotificationService()
        sut.showPopup(title: "First", duration: 10, id: UUID())
        sut.showPopup(title: "Second", duration: 10, id: UUID())

        let timer1 = mockTimerScheduler.timers[0]
        let timer2 = mockTimerScheduler.timers[1]

        // When
        await sut.dismissAllPopups()

        // Then
        XCTAssertTrue(sut.activeNotifications.isEmpty)
        XCTAssertEqual(mockWindowFactory.createWindowCallCount, 2)
        XCTAssertEqual(timer1.cancelCallCount, 1) // Check timers
        XCTAssertEqual(timer2.cancelCallCount, 1) // Check timers
    }
    
    // MARK: - Update Tests
    
    func testShowPopup_WithExistingId_UpdatesContent() {
        // Given
        let sut = createNotificationService()
        let notificationId = UUID()
        sut.showPopup(title: "Original", id: notificationId)
        let originalWindow = mockWindowFactory.lastCreatedWindow
        
        // When
        sut.showPopup(title: "Updated", subtitle: "New subtitle", id: notificationId)
        
        // Then
        XCTAssertEqual(mockWindowFactory.createWindowCallCount, 1) // No new window created
        XCTAssertEqual(originalWindow?.updateContentCallCount, 1)
        XCTAssertEqual(originalWindow?.lastUpdatedNotification?.title, "Updated")
        XCTAssertEqual(sut.activeNotifications[notificationId]?.subtitle, "New subtitle")
    }
    
    // MARK: - Settings Tests
    
    func testSetPlacement_SavesSetting() {
        // Given
        let sut = createNotificationService()
        
        // When
        sut.setPlacement(.bottomLeft)
        
        // Then
        XCTAssertEqual(sut.placement, .bottomLeft)
        XCTAssertEqual(mockKeyValueStore.store["notificationPlacement"] as? String, "bottomLeft")
    }
    
    func testSetDefaultDuration_SavesSetting() {
        // Given
        let sut = createNotificationService()
        
        // When
        sut.setDefaultDuration(5.0)
        
        // Then
        XCTAssertEqual(mockKeyValueStore.store["notificationDuration"] as? TimeInterval, 5.0)
    }
    
    func testSetDefaultDuration_ClampsMinimumValue() {
        // Given
        let sut = createNotificationService()

        // When
        sut.setDefaultDuration(0.1) // Pass a value below the minimum

        // Then
        // Check the value saved to the store
        XCTAssertEqual(mockKeyValueStore.store["notificationDuration"] as? TimeInterval, 0.5)
    }
    
    func testLoadSettings_RestoresFromStorage() {
        // Given
        mockKeyValueStore.set("topLeft", forKey: "notificationPlacement")
        mockKeyValueStore.set(10.0, forKey: "notificationDuration")
        
        // When
        let sut = createNotificationService()
        
        // Then
        XCTAssertEqual(sut.placement, .topLeft)
    }
    
    // MARK: - Publisher Tests
    
    func testActiveNotificationsPublisher_PublishesChanges() {
        // Given
        let sut = createNotificationService()
        var publishedValues: [[UUID: NotificationData]] = []
        
        sut.activeNotificationsPublisher
            .sink { publishedValues.append($0) }
            .store(in: &cancellables)
        
        // When
        let id = UUID()
        sut.showPopup(title: "Test", id: id)
        
        // Then
        XCTAssertEqual(publishedValues.count, 2) // Initial empty + one notification
        XCTAssertTrue(publishedValues[0].isEmpty)
        XCTAssertEqual(publishedValues[1][id]?.title, "Test")
    }
    
    // MARK: - Helper Methods
    
    private func createNotificationService() -> NotificationService {
        return NotificationService(
            keyValueStore: mockKeyValueStore,
            timerScheduler: mockTimerScheduler,
            screenInfo: mockScreenInfo,
            windowFactory: mockWindowFactory,
            animationRunner: mockAnimationRunner
        )
    }
}
