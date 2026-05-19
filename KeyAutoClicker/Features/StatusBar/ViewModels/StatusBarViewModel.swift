import SwiftUI
import Combine

@MainActor
final class StatusBarViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var macros: [Macro] = []
    @Published private(set) var activeExecutions: [UUID: Bool] = [:]
    
    // MARK: - Services
    
    private let macroExecutorService: MacroExecutorServiceProtocol
    private let macroService: MacroServiceProtocol
    private let appCoordinator: AppCoordinatorProtocol
    
    // MARK: - Callbacks (REMOVED)
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    init(
        macroExecutorService: MacroExecutorServiceProtocol,
        macroService: MacroServiceProtocol,
        appCoordinator: AppCoordinatorProtocol
    ) {
        self.macroExecutorService = macroExecutorService
        self.macroService = macroService
        self.appCoordinator = appCoordinator
        
        setupBindings()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Monitor active executions
        macroExecutorService.activeExecutionsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] activeExecutions in
                self?.activeExecutions = activeExecutions
            }
            .store(in: &cancellables)
            
        // Monitor macro list from the single source of truth
        macroService.macrosPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] macros in
                self?.macros = macros
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func executeMacro(_ macro: Macro) {
        Task {
            await macroExecutorService.executeMacro(macro)
        }
    }
    
    func stopAllActivities() {
        macroExecutorService.stopAllMacros()
    }
    
    func showWindow() {
        appCoordinator.showMainWindow()
    }
    
    func quit() {
        appCoordinator.quitApp()
    }
    
    func isActive(_ macro: Macro) -> Bool {
        return activeExecutions[macro.id] == true
    }
}
