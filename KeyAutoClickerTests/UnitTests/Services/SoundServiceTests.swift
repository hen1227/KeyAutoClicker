//
//  SoundServiceTests.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


import XCTest
import AVFoundation
import AppKit
@testable import KeyAutoClicker

@MainActor
class SoundServiceTests: XCTestCase {
    
    // MARK: - Mocks & SUT
    var sut: SoundService!
    var mockSettingsService: MockSettingsService!
    var mockSoundFactory: MockSoundFactory! // <-- Added
    
    // MARK: - Setup & Teardown
    
    override func setUp() {
        super.setUp()
        // Initialize mocks
        mockSettingsService = MockSettingsService()
        mockSoundFactory = MockSoundFactory()
    }
    
    override func tearDown() {
        // Nil out everything
        sut?.stopAllSounds()
        sut = nil
        mockSettingsService = nil
        mockSoundFactory = nil
        super.tearDown()
    }
    
    // 3. Helper to create a fresh SUT
    private func createSUT() -> SoundService {
        return SoundService(
            settingsService: mockSettingsService,
            soundFactory: mockSoundFactory
        )
    }
    
    // MARK: - Initialization Tests
    
    func testInitializationPreloadsCommonSounds() async {
        // Given
        // Tell the factory what players to return for the common sounds
        mockSoundFactory.players["Pop"] = MockSoundPlayer()
        mockSoundFactory.players["Ping"] = MockSoundPlayer()
        mockSoundFactory.players["Tink"] = MockSoundPlayer()
        
        // When
        sut = createSUT()
        
        // Give the async preload Task a moment to run
        try? await Task.sleep(nanoseconds: 10_000_000) // 10ms
        
        // Then
        // The count is now correctly 3, not 6
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 3)
    }
    
    func testAvailableSoundsIncludesExpectedOptions() {
        // Given
        sut = createSUT()
        
        // When
        let available = sut.availableSounds
        
        // Then
        XCTAssertTrue(available.contains("No Sound"))
        XCTAssertTrue(available.contains("Pop"))
    }
    
    // MARK: - Play Sound Tests
    
    func testPlaySoundWithValidSystemSound() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 0.5
        let mockPlayer = MockSoundPlayer()
        mockSoundFactory.players["Pop"] = mockPlayer
        
        // When
        await sut.playSound(named: "Pop")
        
        // Then
        // The count is now 1, not 4
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
        XCTAssertEqual(mockPlayer.playCallCount, 1) // <-- We can assert this now
        XCTAssertEqual(mockPlayer.volume, 0.5)      // <-- And this!
    }
    
    func testPlaySoundWithNoSound() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 1.0
        
        // When
        await sut.playSound(named: "No Sound")
        
        // Then
        // The service should not have even tried to make a player
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 0)
    }
    
    func testPlaySoundWhenVolumeIsZero() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 0.0
        
        // When
        await sut.playSound(named: "Pop")
        
        // Then
        // Service should guard-exit before hitting the factory
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 0)
    }
    
    func testPlaySoundWithCustomVolume() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 1.0 // Global is high
        let mockPlayer = MockSoundPlayer()
        mockSoundFactory.players["Ping"] = mockPlayer
        
        // When
        await sut.playSound(named: "Ping", volume: 0.3)
        
        // Then
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
        XCTAssertEqual(mockPlayer.playCallCount, 1)
        XCTAssertEqual(mockPlayer.volume, 0.3) // <-- Used custom, not global
    }
    
    func testPlayInvalidSoundName() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 1.0
        // Factory will return nil for this sound
        
        // When
        await sut.playSound(named: "NonExistentSound123")
        
        // Then
        // It tried to make the sound, but no crash
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
    }
    
    func testPlaySoundInterruptsCurrentSound() async {
        // Given
        sut = createSUT()
        
        mockSettingsService.settings.soundVolume = 1.0
        
        let longPlayer = MockSoundPlayer()
        let popPlayer = MockSoundPlayer()
        mockSoundFactory.players = ["Submarine": longPlayer, "Pop": popPlayer]
        
        // When
        await sut.playSound(named: "Submarine")
        await sut.playSound(named: "Pop")
        
        // Then
        XCTAssertEqual(longPlayer.playCallCount, 1)
        XCTAssertEqual(longPlayer.stopCallCount, 1) // <-- The first sound was stopped
        XCTAssertEqual(popPlayer.playCallCount, 1)
        XCTAssertEqual(popPlayer.stopCallCount, 0)
    }
    
    // MARK: - Stop Sounds Tests
    
    func testStopAllSounds() async {
        // Given
        sut = createSUT()
        
        let longPlayer = MockSoundPlayer()
        mockSoundFactory.players["Submarine"] = longPlayer
        
        await sut.playSound(named: "Submarine") // Start the sound
        XCTAssertEqual(longPlayer.playCallCount, 1)
        
        // When
        sut.stopAllSounds()
        
        // Then
        XCTAssertEqual(longPlayer.stopCallCount, 1) // <-- We verify stop was called
    }
    
    // MARK: - Preload Tests
    
    func testPreloadValidSound() async {
        // Given
        sut = createSUT()
        
        let glassPlayer = MockSoundPlayer()
        mockSoundFactory.players["Glass"] = glassPlayer
        
        // When
        await sut.preloadSound(named: "Glass")
        
        // Then
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
        
        // Now play it
        await sut.playSound(named: "Glass")
        
        // Factory was not called again (used cache)
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
        XCTAssertEqual(glassPlayer.playCallCount, 1)
    }
    
    func testPreloadNoSound() async {
        // When
        sut = createSUT()
        
        await sut.preloadSound(named: "No Sound")
        
        // Then
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 0)
    }
    
    func testPreloadInvalidSound() async {
        // When
        sut = createSUT()
        
        await sut.preloadSound(named: "InvalidSound999")
        
        // Then
        XCTAssertEqual(mockSoundFactory.makePlayerCallCount, 1)
        // (No crash)
    }
    
    // MARK: - Convenience Methods Tests
    
    func testPlaySuccessSound() async {
        // Given
        sut = createSUT()
        
        let glassPlayer = MockSoundPlayer()
        mockSoundFactory.players["Glass"] = glassPlayer
        
        // When
        await sut.playSuccessSound()
        
        // Then
        XCTAssertEqual(mockSoundFactory.lastSoundNameAttempted, "Glass")
        XCTAssertEqual(glassPlayer.playCallCount, 1)
    }
    
    func testPlayErrorSound() async {
        // Given
        sut = createSUT()
        
        let bassoPlayer = MockSoundPlayer()
        mockSoundFactory.players["Basso"] = bassoPlayer
        
        // When
        await sut.playErrorSound()
        
        // Then
        XCTAssertEqual(mockSoundFactory.lastSoundNameAttempted, "Basso")
        XCTAssertEqual(bassoPlayer.playCallCount, 1)
    }
    
    func testPlayNotificationSound() async {
        // Given
        sut = createSUT()
        
        let pingPlayer = MockSoundPlayer()
        mockSoundFactory.players["Ping"] = pingPlayer
        
        // When
        await sut.playNotificationSound()
        
        // Then
        XCTAssertEqual(mockSoundFactory.lastSoundNameAttempted, "Ping")
        XCTAssertEqual(pingPlayer.playCallCount, 1)
    }
    
    // MARK: - Integration Tests
    
    func testSoundServiceRespectsSettingsVolume() async {
        // Given
        sut = createSUT()
        
        let popPlayer = MockSoundPlayer()
        mockSoundFactory.players["Pop"] = popPlayer
        let volumes: [Float] = [0.0, 0.25, 0.5, 1.0]
        
        for volume in volumes {
            // When
            mockSettingsService.settings.soundVolume = Double(volume)
            await sut.playSound(named: "Pop")
            
            // Then
            if volume == 0.0 {
                // Should not have played
                XCTAssertEqual(popPlayer.playCallCount, 0, "Sound played when volume was 0")
            } else {
                // Should have played with the correct volume
                XCTAssertEqual(popPlayer.volume, volume, "Volume mismatch for \(volume)")
                XCTAssertEqual(popPlayer.playCallCount, 1, "Sound did not play for volume \(volume)")
            }
            
            // Reset for next loop
            popPlayer.playCallCount = 0
        }
    }
    
    // MARK: - Helper Methods
    
    private func createTestMacro(
        soundOnStart: String = "Start",
        soundOnClick: String = "Click"
    ) -> Macro {
        return Macro(
            id: UUID(),
            name: "Test Macro",
            isEnabled: true,
            action: AnyMacroAction(MouseClickAction()),
            shortcut: .init(key: "T", modifiers: [.command, .option], keyCode: 0),
            delay: 100,
            randomDelay: false,
            randomDelayRange: 0.8...1.2,
            repeatCount: 20,
            notificationPersistence: .none,
            soundOnClick: soundOnClick,
            soundOnStart: soundOnStart
        )
    }
}
