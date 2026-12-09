//
//  MacroListViewModelTests.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

import XCTest
@testable import KeyAutoClicker
import Combine

@MainActor
final class MacroListViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: MacroListViewModel!
    var mockMacroService: MockMacroService!
    var mockStorageService: MockStorageService!
    var mockExecutorService: MockMacroExecutorService!
    var mockPermissionService: MockPermissionService!
    var mockNotificationService: MockNotificationService!
    var mockSoundService: MockSoundService!
    var mockSupportPurchaseService: MockSupportPurchaseService!
    var mockInputListener: MockInputListener!
    var mockCoordinator: MockAppCoordinator!
    var mockSettingsService: MockSettingsService!
    var mockSequenceRecorder: MockKeySequenceRecorderService!
    var cancellables: Set<AnyCancellable>!
    
    // Custom error for testing
    let testError = NSError(domain: "TestError", code: 123, userInfo: [NSLocalizedDescriptionKey: "Test error"])
    
    // MARK: - Setup/Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        
        // Initialize mocks
        mockMacroService = MockMacroService()
        mockStorageService = MockStorageService()
        mockExecutorService = MockMacroExecutorService()
        mockPermissionService = MockPermissionService()
        mockNotificationService = MockNotificationService()
        mockSoundService = MockSoundService()
        mockSupportPurchaseService = MockSupportPurchaseService()
        mockInputListener = MockInputListener()
        mockInputListener = MockInputListener()
        mockCoordinator = MockAppCoordinator()
        mockSettingsService = MockSettingsService()
        mockSequenceRecorder = MockKeySequenceRecorderService()
        cancellables = Set<AnyCancellable>()
    }
    
    override func tearDown() async throws {
            cancellables = nil
            
            sut = nil
            
            mockMacroService?.reset()
            mockStorageService = nil
            mockExecutorService?.reset()
            mockPermissionService?.reset()
            mockNotificationService?.reset()
            mockSoundService?.reset()
            mockSupportPurchaseService?.reset()
            mockInputListener?.reset()
            mockInputListener?.reset()
            mockCoordinator?.reset()
            mockSettingsService = nil
            mockSequenceRecorder = nil
            mockSupportPurchaseService = nil
            
            try await super.tearDown()
        }
    
    // Helper to create a fresh SUT
    private func createSUT() {
        sut = MacroListViewModel(
            macroService: mockMacroService,
            settingsService: mockSettingsService,
            storageService: mockStorageService,
            executorService: mockExecutorService,
            permissionService: mockPermissionService,
            notificationService: mockNotificationService,
            soundService: mockSoundService,
            supportPurchaseService: mockSupportPurchaseService,
            inputListener: mockInputListener,
            keySequenceRecorderService: mockSequenceRecorder,
            coordinator: mockCoordinator
        )
    }

    private func createRowViewModel(for macro: Macro) -> MacroRowViewModel {
        MacroRowViewModel(
            macro: macro,
            macroService: mockMacroService,
            executorService: mockExecutorService,
            keySequenceRecorderService: mockSequenceRecorder,
            notificationService: mockNotificationService,
            soundService: mockSoundService
        )
    }
    
    // MARK: - Initialization Tests
    
    func testInitialization_SetsCorrectDefaults() {
        // Given
        createSUT()
        
        // Then
        XCTAssertTrue(sut.macros.isEmpty)
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
        XCTAssertNil(sut.selectedMacroID)
        XCTAssertTrue(sut.activeExecutions.isEmpty)
        XCTAssertFalse(sut.hasAccessibilityPermission)
        XCTAssertEqual(mockSupportPurchaseService.startCallCount, 1)
        
        // Init bindings fire immediately, calling setupShortcuts once
        XCTAssertEqual(mockInputListener.clearCallCount, 0)
        XCTAssertEqual(mockInputListener.startCallCount, 0)
    }
    
    func testInitialization_SubscribesToMacroService() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Macros updated")
        
        sut.$macros
            .dropFirst()
            .sink { macros in
                if !macros.isEmpty {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        // When
        let testMacro = Macro(name: "Test", action: AnyMacroAction(MouseClickAction()))
        mockMacroService.macrosSubject.send([testMacro])
        
        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(sut.macros.count, 1)
    }
    
    func testInitialization_SubscribesToExecutorService() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Active executions updated")
        
        sut.$activeExecutions
            .dropFirst()
            .sink { _ in
                expectation.fulfill()
            }
            .store(in: &cancellables)
        
        // When
        let testId = UUID()
        mockExecutorService.activeExecutionsSubject.send([testId: true])
        
        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(sut.activeExecutions[testId], true)
    }
    
    func testInitialization_SubscribesToPermissionService() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Permission updated")
        
        sut.$hasAccessibilityPermission
            .dropFirst()
            .sink { _ in
                expectation.fulfill()
            }
            .store(in: &cancellables)
        
        // When
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        
        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertTrue(sut.hasAccessibilityPermission)
    }

    func testSupportPurchaseState_SubscribesToSupportPurchaseService() {
        // Given
        createSUT()
        let product = SupportProduct(
            id: SupportProductIdentifiers.developerTip,
            displayName: "Support Development",
            displayDescription: "One-time tip",
            displayPrice: "$2.99"
        )
        let expectation = XCTestExpectation(description: "Support purchase state updated")

        sut.$supportPurchaseState
            .dropFirst()
            .sink { state in
                if state.product == product {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // When
        mockSupportPurchaseService.state = SupportPurchaseState(product: product)

        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(sut.supportPurchaseState.product, product)
    }

    func testSupportPurchaseActions_DelegateToSupportPurchaseService() async {
        // Given
        createSUT()

        // When
        await sut.loadSupportProducts()
        await sut.purchaseSupport()
        await sut.restoreSupportPurchases()

        // Then
        XCTAssertEqual(mockSupportPurchaseService.loadProductsCallCount, 1)
        XCTAssertEqual(mockSupportPurchaseService.purchaseSupportCallCount, 1)
        XCTAssertEqual(mockSupportPurchaseService.restorePurchasesCallCount, 1)
    }
    
    // MARK: - Shortcut Setup Tests
    
    func testSetupShortcuts_RegistersEnabledMacros() {
        // Given
        // Disable global stop for this test to isolate macro shortcuts
        mockSettingsService.settings.globalStopShortcut = .never
        
        let macro1 = Macro(
            name: "Macro 1", isEnabled: true,
            action: AnyMacroAction(MouseClickAction()),
            shortcut: KeyShortcut(key: "A", modifiers: [], keyCode: 0)
        )
        let macro2 = Macro(
            name: "Macro 2", isEnabled: false,
            action: AnyMacroAction(MouseClickAction()),
            shortcut: KeyShortcut(key: "B", modifiers: [], keyCode: 1)
        )
        
        let expectation = XCTestExpectation(description: "Shortcuts registered")
        
        // When
        createSUT() // This triggers call #1 (with `[]` macros)
        
        sut.$macros.dropFirst().sink { _ in
            expectation.fulfill()
        }.store(in: &cancellables)
        
        mockMacroService.macrosSubject.send([macro1, macro2]) // This triggers call #2
        
        // Then
        wait(for: [expectation], timeout: 1.0)
        
        // Assertions
        XCTAssertEqual(mockInputListener.registerCallCount, 1) // Only enabled macro
        XCTAssertEqual(mockInputListener.clearCallCount, 3)  // Twice from init (macros+settings), once from .send()
        XCTAssertEqual(mockInputListener.startCallCount, 3)  // Twice from init (macros+settings), once from .send()
    }

    func testSetupShortcuts_SkipsInvalidMacros() {
        // Given
        mockSettingsService.settings.globalStopShortcut = .never
        createSUT()
        mockInputListener.reset()

        let invalidMacro = Macro(
            name: "Unconfigured Key",
            isEnabled: true,
            action: AnyMacroAction(KeyPressAction()),
            shortcut: KeyShortcut(key: "A", modifiers: [], keyCode: 0)
        )

        // When
        mockMacroService.macrosSubject.send([invalidMacro])

        // Then
        XCTAssertEqual(mockInputListener.registerCallCount, 0)
        XCTAssertTrue(mockInputListener.registeredShortcuts.isEmpty)
    }

    func testSetupShortcuts_GlobalStopShortcutWinsOverMacroConflict() {
        // Given
        let shortcut = KeyShortcut(key: "A", modifiers: [.command], keyCode: 0)
        mockSettingsService.settings.globalStopShortcut = shortcut
        createSUT()
        mockInputListener.reset()
        let expectation = XCTestExpectation(description: "Macros updated")

        let macro = Macro(
            name: "Conflicting Macro",
            isEnabled: true,
            action: AnyMacroAction(MouseClickAction()),
            shortcut: shortcut
        )

        sut.$macros.dropFirst().sink { macros in
            if macros.count == 1 {
                expectation.fulfill()
            }
        }.store(in: &cancellables)

        // When
        mockMacroService.macrosSubject.send([macro])
        wait(for: [expectation], timeout: 1.0)

        // Then
        XCTAssertEqual(mockInputListener.registeredShortcuts.count, 1)
        XCTAssertEqual(mockInputListener.registeredShortcuts.first?.shortcut, shortcut)
    }

    func testSetupShortcuts_DuplicateMacroShortcutsAllRegister() {
        // Given
        mockSettingsService.settings.globalStopShortcut = .never
        createSUT()
        mockInputListener.reset()
        let expectation = XCTestExpectation(description: "Macros updated")

        let shortcut = KeyShortcut(key: "A", modifiers: [], keyCode: 0)
        let macro1 = Macro(name: "First", action: AnyMacroAction(MouseClickAction()), shortcut: shortcut)
        let macro2 = Macro(name: "Second", action: AnyMacroAction(MouseClickAction()), shortcut: shortcut)

        sut.$macros.dropFirst().sink { macros in
            if macros.count == 2 {
                expectation.fulfill()
            }
        }.store(in: &cancellables)

        // When
        mockMacroService.macrosSubject.send([macro1, macro2])
        wait(for: [expectation], timeout: 1.0)

        // Then
        XCTAssertEqual(mockInputListener.registerCallCount, 2)
        XCTAssertEqual(mockInputListener.registeredShortcuts.count, 2)
        XCTAssertTrue(mockInputListener.registeredShortcuts.allSatisfy { $0.shortcut == shortcut })
    }
    
    // MARK: - Macro Operations Tests
    
    func testAddMacro_CallsServiceAndSetsSelection() async {
        // Given
        createSUT()
        let newMacro = Macro(name: "New", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.addMacro(newMacro)
        
        // Then
        XCTAssertEqual(mockMacroService.addMacroCallCount, 1)
        XCTAssertEqual(mockMacroService.lastAddedMacro?.name, "New")
        XCTAssertEqual(sut.selectedMacroID, newMacro.id)
    }
    
    func testUpdateMacro_CallsService() async {
        // Given
        createSUT()
        let macro = Macro(name: "Updated", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.updateMacro(macro)
        
        // Then
        XCTAssertEqual(mockMacroService.updateMacroCallCount, 1)
        XCTAssertEqual(mockMacroService.lastUpdatedMacro?.name, "Updated")
    }
    
    func testDuplicateMacro_CallsService() async {
        // Given
        createSUT()
        let macro = Macro(name: "Original", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.duplicateMacro(macro)
        
        // Then
        XCTAssertEqual(mockMacroService.duplicateMacroCallCount, 1)
    }
    
    func testToggleMacroEnabled_UpdatesMacro() async {
        // Given
        createSUT()
        let macro = Macro(name: "Toggle Me", isEnabled: true, action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.toggleMacroEnabled(macro)
        
        // Then
        XCTAssertEqual(mockMacroService.updateMacroCallCount, 1)
        XCTAssertFalse(mockMacroService.lastUpdatedMacro?.isEnabled ?? true)
    }

    func testSetMacroEnabled_WhenStateAlreadyMatches_DoesNotUpdateMacro() async {
        // Given
        createSUT()
        let macro = Macro(name: "Already Enabled", isEnabled: true, action: AnyMacroAction(MouseClickAction()))

        // When
        await sut.setMacro(macro, enabled: true)

        // Then
        XCTAssertEqual(mockMacroService.updateMacroCallCount, 0)
    }

    func testSetMacroEnabled_WhenDisablingActiveMacro_StopsBeforeUpdating() async {
        // Given
        createSUT()
        let macro = Macro(name: "Running", isEnabled: true, action: AnyMacroAction(MouseClickAction()))
        mockExecutorService.activeExecutionsSubject.send([macro.id: true])

        // When
        await sut.setMacro(macro, enabled: false)

        // Then
        XCTAssertEqual(mockExecutorService.stopMacroCallCount, 1)
        XCTAssertEqual(mockExecutorService.lastStoppedMacro?.id, macro.id)
        XCTAssertEqual(mockMacroService.updateMacroCallCount, 1)
        XCTAssertFalse(mockMacroService.lastUpdatedMacro?.isEnabled ?? true)
    }
    
    // MARK: - UI State Management Tests
    
    func testOpenEditSheet_SetsEditingState() {
        // Given
        createSUT()
        let macro = Macro(name: "Edit Me", action: AnyMacroAction(MouseClickAction()))
        
        // When
        sut.openEditSheet(for: macro)
        
        // Then
        XCTAssertEqual(sut.editingMacro?.id, macro.id)
        XCTAssertTrue(sut.showingEditor)
    }
    
    func testCloseEditSheet_ClearsEditingState() {
        // Given
        createSUT()
        sut.editingMacro = Macro(name: "Test", action: AnyMacroAction(MouseClickAction()))
        sut.showingEditor = true
        
        // When
        sut.closeEditSheet()
        
        // Then
        XCTAssertNil(sut.editingMacro)
        XCTAssertFalse(sut.showingEditor)
    }
    
    func testDismissErrorAlert_ClearsError() {
        // Given
        createSUT()
        sut.errorMessage = "Test error"
        
        // When
        sut.dismissErrorAlert()
        
        // Then
        XCTAssertNil(sut.errorMessage)
        XCTAssertFalse(sut.showErrorAlert)
    }
    
    func testCreateQuickMacro_AutoClicker() {
        // Given
        createSUT()
        
        // When
        sut.createQuickMacro(type: .autoClicker)
        
        // Then
        XCTAssertNotNil(sut.editingMacro)
        XCTAssertEqual(sut.editingMacro?.name, String(localized: "Auto Clicker"))
        XCTAssertTrue(sut.editingMacro?.action.base is MouseClickAction)
        XCTAssertTrue(sut.showingEditor)
    }
    
    func testCreateQuickMacro_AutoKeyPress() {
        // Given
        createSUT()
        
        // When
        sut.createQuickMacro(type: .autoKeyPress)
        
        // Then
        XCTAssertNotNil(sut.editingMacro)
        XCTAssertEqual(sut.editingMacro?.name, String(localized: "Auto Key Press"))
        XCTAssertTrue(sut.editingMacro?.action.base is KeyPressAction)
        XCTAssertTrue(sut.showingEditor)
    }

    func testCreateQuickMacro_KeySequenceStartsAsSingleRun() {
        createSUT()

        sut.createQuickMacro(type: .keySequence)

        XCTAssertEqual(sut.editingMacro?.name, String(localized: "Key Sequence"))
        XCTAssertTrue(sut.editingMacro?.action.base is SequenceAction)
        XCTAssertEqual(sut.editingMacro?.repeatCount, 1)
        XCTAssertTrue(sut.showingEditor)
    }
    
    // MARK: - Execution Tests
    
    func testExecuteMacro_WithPermission_ExecutesMacro() async {
        // Given
        createSUT()
        
        let expectation = XCTestExpectation(description: "Wait for permission to update")
        sut.$hasAccessibilityPermission.dropFirst().sink { hasPermission in
            if hasPermission { expectation.fulfill() }
        }.store(in: &cancellables)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        await fulfillment(of: [expectation], timeout: 1.0)
        
        let macro = Macro(name: "Execute Me", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.executeMacro(macro)
        
        // Then
        XCTAssertEqual(mockExecutorService.executeMacroCallCount, 1)
        XCTAssertEqual(mockExecutorService.lastExecutedMacro?.id, macro.id)
    }

    func testExecuteMacro_WhenExecutionBlocked_DoesNotExecuteOrRequestPermission() async {
        // Given
        createSUT()
        mockExecutorService.setExecutionBlocked(true)
        mockPermissionService.reset()
        let macro = Macro(name: "Blocked", action: AnyMacroAction(MouseClickAction()))

        // When
        await sut.executeMacro(macro)

        // Then
        XCTAssertEqual(mockExecutorService.executeMacroCallCount, 0)
        XCTAssertEqual(mockPermissionService.requestPermissionCallCount, 0)
        XCTAssertEqual(mockPermissionService.refreshPermissionStatusCallCount, 0)
    }
    
    func testExecuteMacro_WithoutPermission_RequestsPermission() async {
        // Given
        createSUT() // hasAccessibilityPermission is false by default
        mockPermissionService.mockRequestPermissionResult = false
        let macro = Macro(name: "No Permission", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.executeMacro(macro)
        
        // Then
        XCTAssertEqual(mockPermissionService.requestPermissionCallCount, 1)
        XCTAssertEqual(mockExecutorService.executeMacroCallCount, 0)
    }
    
    func testExecuteMacro_StalePermission_RefreshesAndExecutes() async {
        // Given
        createSUT()
        mockPermissionService.mockShouldRefresh = true
        
        let expectation = XCTestExpectation(description: "Wait for permission to update")
        sut.$hasAccessibilityPermission.dropFirst().sink { hasPermission in
            if hasPermission { expectation.fulfill() }
        }.store(in: &cancellables)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        await fulfillment(of: [expectation], timeout: 1.0)
        
        let macro = Macro(name: "Stale Permission", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.executeMacro(macro)
        
        // Then
        // 1 from init, 1 from refresh check.
        XCTAssertEqual(mockPermissionService.refreshPermissionStatusCallCount, 1)
        XCTAssertEqual(mockExecutorService.executeMacroCallCount, 1)
    }
    
    func testStopMacro_CallsExecutorService() {
        // Given
        createSUT()
        let macro = Macro(name: "Stop Me", action: AnyMacroAction(MouseClickAction()))
        
        // When
        sut.stopMacro(macro)
        
        // Then
        XCTAssertEqual(mockExecutorService.stopMacroCallCount, 1)
        XCTAssertEqual(mockExecutorService.lastStoppedMacro?.id, macro.id)
    }
    
    func testStopAllMacros_CallsExecutorService() {
        // Given
        createSUT()
        
        // When
        sut.stopAllMacros()
        
        // Then
        XCTAssertEqual(mockExecutorService.stopAllMacrosCallCount, 1)
    }

    func testSupportModalPresentationStopsAndBlocksExecutionUntilDismissed() {
        // Given
        createSUT()

        // When
        sut.prepareSupportModalPresentation()

        // Then
        XCTAssertTrue(mockExecutorService.isExecutionBlocked)
        XCTAssertEqual(mockExecutorService.stopAllMacrosCallCount, 1)

        // When
        sut.finishSupportModalPresentation()

        // Then
        XCTAssertFalse(mockExecutorService.isExecutionBlocked)
    }
    
    // MARK: - Import/Export Tests
    
    func testImportMacros_CallsCoordinatorAndService() async {
        // Given
        createSUT()
        let testURL = URL(fileURLWithPath: "/test/import.json")
        mockCoordinator.mockImportURLs = [testURL]
        
        // When
        await sut.importMacros()
        
        // Then
        XCTAssertEqual(mockCoordinator.presentImportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.importFromURLCallCount, 1)
    }
    
    func testImportMacros_NoURLs_DoesNothing() async {
        // Given
        createSUT()
        mockCoordinator.mockImportURLs = nil
        
        // When
        await sut.importMacros()
        
        // Then
        XCTAssertEqual(mockCoordinator.presentImportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.importFromURLCallCount, 0)
    }
    
    func testImportMacros_Failure_SetsError() async {
        // Given
        createSUT()
        let testURL = URL(fileURLWithPath: "/test/import.json")
        mockCoordinator.mockImportURLs = [testURL]
        mockMacroService.importFromURLError = testError
        
        // When
        await sut.importMacros()
        
        // Then
        XCTAssertEqual(mockCoordinator.presentImportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.importFromURLCallCount, 1)
        
        // Check successful error setting
        // wait for MainActor helper or just check
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertTrue(sut.errorMessage?.contains("Test error") ?? false)
    }
    
    func testExportMacro_Success() async {
        // Given
        createSUT()
        let macro = Macro(name: "Export Me", action: AnyMacroAction(MouseClickAction()))
        let testURL = URL(fileURLWithPath: "/test/export.json")
        mockCoordinator.mockExportURL = testURL
        
        // When
        await sut.exportMacro(macro)
        
        // Then
        XCTAssertEqual(mockCoordinator.presentExportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.exportMacroCallCount, 1)
        XCTAssertNil(sut.errorMessage)
    }
    
    func testExportMacro_Failure_SetsError() async {
        // Given
        createSUT()
        let macro = Macro(name: "Export Error", action: AnyMacroAction(MouseClickAction()))
        let testURL = URL(fileURLWithPath: "/test/export.json")
        mockCoordinator.mockExportURL = testURL
        mockMacroService.exportMacroError = testError
        
        // When
        await sut.exportMacro(macro)
        
        // Then
        XCTAssertEqual(mockCoordinator.presentExportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.exportMacroCallCount, 1)
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertEqual(
            sut.errorMessage,
            String(localized: "Failed to export: \(testError.localizedDescription)")
        )
    }
    
    func testExportAllMacros_Success() async {
        // Given
        createSUT()
        let testURL = URL(fileURLWithPath: "/test/export-all.json")
        mockCoordinator.mockExportURL = testURL
        
        // When
        await sut.exportAllMacros()
        
        // Then
        XCTAssertEqual(mockCoordinator.presentExportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.exportAllMacrosCallCount, 1)
        XCTAssertNil(sut.errorMessage)
    }
    
    func testExportAllMacros_Failure_SetsError() async {
        // Given
        createSUT()
        let testURL = URL(fileURLWithPath: "/test/export-all.json")
        mockCoordinator.mockExportURL = testURL
        mockMacroService.exportAllMacrosError = testError
        
        // When
        await sut.exportAllMacros()
        
        // Then
        XCTAssertEqual(mockCoordinator.presentExportDialogCallCount, 1)
        XCTAssertEqual(mockMacroService.exportAllMacrosCallCount, 1)
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertEqual(
            sut.errorMessage,
            String(localized: "Failed to export: \(testError.localizedDescription)")
        )
    }
    
    func testExportMacroToTempFile_Success() {
        // Given
        createSUT()
        let macro = Macro(name: "Temp Export", action: AnyMacroAction(MouseClickAction()))
        
        // When
        let url = sut.exportMacroToTempFile(macro)
        
        // Then
        XCTAssertNotNil(url)
        XCTAssertTrue(url?.path.contains("Temp Export.json") ?? false)
        XCTAssertNil(sut.errorMessage)
        
        // Cleanup
        if let url = url {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    // MARK: - Row View Model Timing Tests

    func testRowTimingText_ForClickMacro_UsesCPS() {
        // Given
        let macro = Macro(
            name: "Click",
            action: AnyMacroAction(MouseClickAction()),
            delay: 100
        )
        let rowViewModel = createRowViewModel(for: macro)

        // Then
        XCTAssertEqual(rowViewModel.timingText, "10 CPS")
    }

    func testRowTimingText_ForTextInputMacro_UsesCharactersPerSecond() {
        // Given
        let macro = Macro(
            name: "Type",
            action: AnyMacroAction(TextInputAction(text: "hello", perCharacterDelay: 0.005))
        )
        let rowViewModel = createRowViewModel(for: macro)

        // Then
        let compactValue = LocalizedFormat.decimal(200, maxFractionDigits: 2)
        XCTAssertEqual(rowViewModel.timingText, String(localized: "\(compactValue) chars/sec"))
    }

    func testRowTimingText_ForTextInputMacroWithZeroDelay_ShowsNoDelay() {
        // Given
        let macro = Macro(
            name: "Type",
            action: AnyMacroAction(TextInputAction(text: "hello", perCharacterDelay: 0))
        )
        let rowViewModel = createRowViewModel(for: macro)

        // Then
        XCTAssertEqual(rowViewModel.timingText, String(localized: "No delay"))
    }

    func testRowTimingText_ForKeySequenceUsesTimelineDuration() {
        let sequence = SequenceAction(steps: [
            SequenceStep(
                startOffsetMilliseconds: 25,
                holdDurationMilliseconds: 75,
                payload: .keyChord(KeyShortcut(key: "a", modifiers: [], keyCode: 0))
            )
        ])
        let macro = Macro(name: "Sequence", action: AnyMacroAction(sequence))

        XCTAssertEqual(createRowViewModel(for: macro).timingText, String(localized: "100 ms"))
    }

    func testRowKeySequenceCannotRunUntilItHasAValidTimeline() {
        let empty = Macro(name: "Sequence", action: AnyMacroAction(SequenceAction()))
        XCTAssertFalse(createRowViewModel(for: empty).canRun)

        let configured = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [
                SequenceStep(
                    startOffsetMilliseconds: 0,
                    holdDurationMilliseconds: 50,
                    payload: .keyChord(KeyShortcut(key: "a", modifiers: [], keyCode: 0))
                )
            ]))
        )
        XCTAssertTrue(createRowViewModel(for: configured).canRun)
    }

    // MARK: - Computed Properties Tests
    
    func testMacroCount() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Macros updated")
        sut.$macros.dropFirst().sink { _ in expectation.fulfill() }.store(in: &cancellables)
        
        // When
        mockMacroService.macrosSubject.send([
            Macro(name: "1", action: AnyMacroAction(MouseClickAction())),
            Macro(name: "2", action: AnyMacroAction(MouseClickAction()))
        ])
        wait(for: [expectation], timeout: 1.0)
        
        // Then
        XCTAssertEqual(sut.macroCount, 2)
    }
    
    func testHasActiveMacros() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Active executions updated")
        sut.$activeExecutions.dropFirst().sink { _ in expectation.fulfill() }.store(in: &cancellables)
        
        // When
        XCTAssertFalse(sut.hasActiveMacros)
        mockExecutorService.activeExecutionsSubject.send([UUID(): true])
        wait(for: [expectation], timeout: 1.0)
        
        // Then
        XCTAssertTrue(sut.hasActiveMacros)
    }
    
    func testActiveMacroCount() {
        // Given
        createSUT()
        let expectation = XCTestExpectation(description: "Active executions updated")
        sut.$activeExecutions.dropFirst().sink { _ in expectation.fulfill() }.store(in: &cancellables)
        
        // When
        mockExecutorService.activeExecutionsSubject.send([
            UUID(): true,
            UUID(): false,
            UUID(): true
        ])
        wait(for: [expectation], timeout: 1.0)
        
        // Then
        XCTAssertEqual(sut.activeMacroCount, 2)
    }
    
    func testErrorAlertMessage() {
        // Given
        createSUT()
        
        // Then
        XCTAssertEqual(sut.errorAlertMessage, String(localized: "An error occurred"))
        
        // When
        sut.errorMessage = "Custom error"
        
        // Then
        XCTAssertEqual(sut.errorAlertMessage, "Custom error")
    }
    
    // MARK: - Settings Tests
    
    func testOpenSettings_CallsCoordinator() {
        // Given
        createSUT()
        
        // When
        sut.openSettings()
        
        // Then
        XCTAssertEqual(mockCoordinator.openSettingsCallCount, 1)
    }
    
    func testRequestAccessibilityPermission_CallsService() async {
        // Given
        createSUT()
        
        // When
        await sut.requestAccessibilityPermission()
        
        // Then
        XCTAssertEqual(mockPermissionService.requestPermissionCallCount, 1)
    }

    func testRefreshAccessibilityPermission_CallsService() async {
        // Given
        createSUT()

        // When
        await sut.refreshAccessibilityPermission()

        // Then
        XCTAssertEqual(mockPermissionService.refreshPermissionStatusCallCount, 1)
    }
}
