//
//  MacroListView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/19/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct MacroListView: View {
    @State private var isDropTargeted: Bool = false
    
    @StateObject private var viewModel: MacroListViewModel
    
    init(
        appCoordinator: AppCoordinatorProtocol,
        inputListener: InputListenerProtocol,
        macroService: MacroServiceProtocol,
        storageService: StorageServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        permissionService: PermissionServiceProtocol,
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol,
        settingsService: SettingsServiceProtocol
    ) {
        let vm = MacroListViewModel(
            macroService: macroService,
            settingsService: settingsService,
            storageService: storageService,
            executorService: executorService,
            permissionService: permissionService,
            notificationService: notificationService,
            soundService: soundService,
            inputListener: inputListener,
            coordinator: appCoordinator
        )
        
        // This is the required syntax to assign a @StateObject in an init
        _viewModel = StateObject(wrappedValue: vm)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            header
                        
            // Permission Warning if needed
            if !viewModel.hasAccessibilityPermission {
                permissionWarning
            }
            
            // Main Content
            if viewModel.isLoading {
                ProgressView("Loading macros...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.macros.isEmpty {
                emptyStateView
            } else {
                macroListView
            }
            
            // Bottom Bar
            if !viewModel.macros.isEmpty {
                Divider()
                bottomBar
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color(NSColor.windowBackgroundColor))
            }
        }
        .frame(minWidth: 400, idealWidth: 600, minHeight: 200)
        .ignoresSafeArea(edges: .top)
        .alert("Error", isPresented: $viewModel.showErrorAlert) {
            Button("OK") {
                viewModel.dismissErrorAlert()
            }
        } message: {
            Text(viewModel.errorAlertMessage)
        }
        .sheet(isPresented: $viewModel.showingEditor) {
            if let macroToEdit = viewModel.editingMacro {
                let isNew = !viewModel.macros.contains(where: { $0.id == macroToEdit.id })
                MacroEditorView(
                    macro: macroToEdit,
                    isNew: isNew,
                    onComplete: { editedMacro async in
                        if isNew {
                            await viewModel.addMacro(editedMacro)
                        } else {
                            await viewModel.updateMacro(editedMacro)
                        }
                        viewModel.closeEditSheet()
                    },
                    soundService: viewModel.soundService,
                    notificationService: viewModel.notificationService,
                    shortcutsUpdateHandler: { _ in }
                )
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
            Task {
                await viewModel.handleFileDrop(providers: providers)
            }
            return true
        }
        .background(isDropTargeted ? Color.accentColor.opacity(0.15) : Color.clear)
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack(spacing: 16) {
            Spacer()
                .frame(maxWidth: 50)
            if !viewModel.macros.isEmpty {
                Text("KeyAutoClicker")
                    .font(Font.title2.monospacedDigit())
                    .bold()
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 12) {
                if viewModel.macroCount > 0 {
                    addMacroMenu
                }
                
                Button(action: {
                    viewModel.openSettings()
                }) {
                    Image(systemName: "gearshape")
                        .font(.title3)
                }
                .buttonStyle(.borderless)
                .help("Settings")
            }
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 12)
        .background(Color(NSColor.windowBackgroundColor))
        .edgesIgnoringSafeArea(.vertical)
    }
    
    private var addMacroMenu: some View {
        Menu {
            Button(action: {
                viewModel.createQuickMacro(type: .autoClicker)
            }) {
                Label("Auto Clicker", systemImage: "cursorarrow.click")
            }
            
            Button(action: {
                viewModel.createQuickMacro(type: .autoKeyPress)
            }) {
                Label("Auto Key Presser", systemImage: "keyboard")
            }
            
            Divider()
            
            Button(action: {
                Task {
                    await viewModel.importMacros()
                }
            }) {
                Label("Import Macro...", systemImage: "square.and.arrow.down")
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "plus")
                Text("Add Macro")
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityIdentifier("Add Macro")
    }
    
    // MARK: - Permission Warning
    
    private var permissionWarning: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.yellow)
            Text("Accessibility permission required for macro automation")
                .font(.caption)
            Spacer()
            Button("Grant Permission") {
                Task {
                    await viewModel.requestAccessibilityPermission()
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color.yellow.opacity(0.1))
    }
    
    // MARK: - Main Content
    
    private var macroListView: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(viewModel.macros) { macro in
                    MacroRowView(macro: macro, parentViewModel: self.viewModel)
                        .padding(.horizontal, 16)
                        .id(macro.id)
                }
            }
            .padding(.vertical, 12)
        }
    }
    
    private var emptyStateView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Welcome Text
                
                VStack(spacing: 12) {
                    Image("Icon")
                        .resizable()
                        .frame(width: 128, height: 128)
                        .cornerRadius(8)
                    
                    Text("Welcome to KeyAutoClicker")
                        .font(.title2)
                        .fontWeight(.bold)
                
                }
                .padding(.top, 32)
                
                // Getting Started Cards
                VStack(spacing: 16) {
                    Text("Get Started")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    VStack(spacing: 12) {
                        QuickStartButton(
                            icon: "cursorarrow.click",
                            title: "Auto Clicker",
                            description: "Automate mouse clicks",
                            color: .blue
                        ) {
                            viewModel.createQuickMacro(type: .autoClicker)
                        }
                        
                        QuickStartButton(
                            icon: "keyboard",
                            title: "Auto Key Press",
                            description: "Press keys repeatedly",
                            color: .purple
                        ) {
                            viewModel.createQuickMacro(type: .autoKeyPress)
                        }
                        
                        QuickStartButton(
                            icon: "square.and.arrow.down",
                            title: "Import Macro",
                            description: "Load a saved macro",
                            color: .green
                        ) {
                            Task {
                                await viewModel.importMacros()
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                
                // Tips Section
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "lightbulb")
                            .foregroundColor(.orange)
                            .font(.caption)
                        Text("Tip:")
                            .fontWeight(.semibold)
                            .font(.caption)
                        Text("Drag and drop .json files here to import macros")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Bottom Bar
    
    private var bottomBar: some View {
        HStack {
            if viewModel.hasActiveMacros {
                HStack(spacing: 8) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.green)
                        .animation(.easeInOut(duration: 0.8).repeatForever(), value: viewModel.hasActiveMacros)
                    Text("\(viewModel.activeMacroCount) active")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "circle")
                        .font(.system(size: 8))
                        .foregroundColor(.gray)
                    Text("0 active")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            HStack(spacing: 8) {
                Text("E-Stop:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .frame(minWidth: 40)
                
                KeyShortcutButton(
                    shortcut: Binding(
                        get: { viewModel.globalStopShortcut },
                        set: { viewModel.globalStopShortcut = $0 }
                    )
                )
                .controlSize(.small)
            }
            .padding(.horizontal, 8)
            
            
            Button(action: {
                viewModel.stopAllMacros()
            }) {
                Label("Stop All", systemImage: "stop.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .disabled(!viewModel.hasActiveMacros)
                        
            
            
            Spacer()
            
            Button(action: {
                Task {
                    await viewModel.exportAllMacros()
                }
            }) {
                Label("Export All", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .disabled(viewModel.macros.isEmpty)
        }
    }
}
