//
//  MacroListView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/19/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct MacroListView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var isDropTargeted: Bool = false
    @State private var isShowingSupportModal = false

    @StateObject private var viewModel: MacroListViewModel

    init(
        appCoordinator: AppCoordinatorProtocol,
        inputListener: InputListenerProtocol,
        keySequenceRecorderService: KeySequenceRecorderServiceProtocol,
        macroService: MacroServiceProtocol,
        storageService: StorageServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        permissionService: PermissionServiceProtocol,
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol,
        settingsService: SettingsServiceProtocol,
        supportPurchaseService: SupportPurchaseServiceProtocol
    ) {
        let vm = MacroListViewModel(
            macroService: macroService,
            settingsService: settingsService,
            storageService: storageService,
            executorService: executorService,
            permissionService: permissionService,
            notificationService: notificationService,
            soundService: soundService,
            supportPurchaseService: supportPurchaseService,
            inputListener: inputListener,
            keySequenceRecorderService: keySequenceRecorderService,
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
                ProgressView("Loading macros…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(listBackground)
            } else if viewModel.macros.isEmpty {
                emptyStateView
            } else {
                macroListView
                    .background(listBackground)
            }

            // Bottom Bar
            if !viewModel.macros.isEmpty {
                Divider()
                bottomBar
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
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
                    keySequenceRecorderService: viewModel.keySequenceRecorderService,
                    executorService: viewModel.executorService,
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
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task {
                await viewModel.refreshAccessibilityPermission()
            }
        }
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
                .help(String(localized: "Settings", comment: "Help text for opening app settings."))
            }
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 10)
        .background(
            Color(NSColor.windowBackgroundColor)
                .overlay(
                    Rectangle()
                        .fill(Color.primary.opacity(0.06))
                        .frame(height: 0.5),
                    alignment: .bottom
                )
        )
        .edgesIgnoringSafeArea(.vertical)
    }

    private var addMacroMenu: some View {
        Menu {
            Button(action: {
                viewModel.createQuickMacro(type: .autoClicker)
            }) {
                Label("Auto Clicker", systemImage: "cursorarrow.click")
            }
            .accessibilityIdentifier("Create Auto Clicker")

            Button(action: {
                viewModel.createQuickMacro(type: .autoKeyPress)
            }) {
                Label("Auto Key Press", systemImage: "keyboard")
            }
            .accessibilityIdentifier("Create Auto Key Press")

            Button(action: {
                viewModel.createQuickMacro(type: .textInput)
            }) {
                Label("Type Text", systemImage: "text.cursor")
            }
            .accessibilityIdentifier("Create Type Text")

            Button(action: {
                viewModel.createQuickMacro(type: .keySequence)
            }) {
                Label("Key Sequence", systemImage: "keyboard.badge.ellipsis")
            }
            .accessibilityIdentifier("Create Key Sequence")

            Divider()

            Button(action: {
                Task {
                    await viewModel.importMacros()
                }
            }) {
                Label("Import Macro…", systemImage: "square.and.arrow.down")
            }
            .accessibilityIdentifier("Import Macro")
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
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 28, height: 28)
                .background(.orange.opacity(0.14), in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: "Accessibility access is required", comment: "Title of the non-modal accessibility permission callout."))
                    .font(.callout.weight(.semibold))

                Text(String(localized: "Enable KeyAutoClicker in System Settings > Privacy & Security > Accessibility so it can perform your macros.", comment: "Instructions in the accessibility permission callout."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            Button(String(localized: "Grant Access…", comment: "Button that starts the accessibility permission flow.")) {
                Task {
                    await viewModel.requestAccessibilityPermission()
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help(String(localized: "Open the macOS Accessibility permission controls", comment: "Help text for the accessibility permission button."))
            .accessibilityIdentifier("Grant Accessibility Access")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.08))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    // MARK: - Main Content

    private var macroListView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                sectionLabel
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                    .padding(.bottom, 2)

                VStack(spacing: 6) {
                    ForEach(viewModel.macros) { macro in
                        MacroRowView(macro: macro, parentViewModel: self.viewModel)
                            .id(macro.id)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }
        }
    }

    private var sectionLabel: some View {
        HStack(spacing: 6) {
            Text("Macros")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.8)

            Text("\(viewModel.macros.count)")
                .font(.caption2.weight(.semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(
                    Capsule()
                        .fill(Color.secondary.opacity(0.15))
                )

            Spacer(minLength: 0)
        }
    }

    private var listBackground: some View {
        LinearGradient(
            colors: [
                Color(NSColor.windowBackgroundColor),
                Color.accentColor.opacity(0.05)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var emptyStateView: some View {
        MacroEmptyStateView(
            onCreateAutoClicker: { viewModel.createQuickMacro(type: .autoClicker) },
            onCreateAutoKeyPress: { viewModel.createQuickMacro(type: .autoKeyPress) },
            onCreateTextInput: { viewModel.createQuickMacro(type: .textInput) },
            onCreateKeySequence: { viewModel.createQuickMacro(type: .keySequence) },
            onImport: {
                Task {
                    await viewModel.importMacros()
                }
            }
        )
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: viewModel.hasActiveMacros ? "circle.fill" : "circle")
                    .font(.system(size: 8))
                    .foregroundColor(viewModel.hasActiveMacros ? .green : .gray)
                    .animation(viewModel.hasActiveMacros ? .easeInOut(duration: 0.8).repeatForever() : .default, value: viewModel.hasActiveMacros)
                Text(activeMacroCountText)
                    .font(.caption)
                    .foregroundColor(.secondary)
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
                    ),
                    accessibilityIdentifier: "Global Stop Shortcut Compact"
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

            supportControl
        }
    }

    private var supportControl: some View {
        Group {
            if viewModel.supportPurchaseState.isSupporter {
                Button {
                    presentSupportModal()
                } label: {
                    SupporterBadge(compact: true)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Supporter status", comment: "Help text for the supporter status button."))
                .accessibilityLabel(String(localized: "Supporter status", comment: "Accessibility label for the supporter status button."))
            } else {
                SupportHeartButton {
                    presentSupportModal()
                }
            }
        }
        .disabled(viewModel.hasActiveMacros)
        .opacity(viewModel.hasActiveMacros ? 0.45 : 1)
        .sheet(isPresented: $isShowingSupportModal, onDismiss: {
            viewModel.finishSupportModalPresentation()
        }) {
            supportModal
        }
    }

    private var activeMacroCountText: String {
        let count = viewModel.hasActiveMacros ? viewModel.activeMacroCount : 0
        if count == 0 {
            return String(localized: "No active macros", comment: "Bottom bar status when no macro is active.")
        }
        if count == 1 {
            return String(localized: "1 active macro", comment: "Bottom bar status when exactly one macro is active.")
        }
        return String(localized: "\(count) active macros", comment: "Bottom bar status when a number of macros other than one is active.")
    }

    private func presentSupportModal() {
        viewModel.prepareSupportModalPresentation()
        isShowingSupportModal = true
    }

    private var supportModal: some View {
        SupportDeveloperModal(
            state: viewModel.supportPurchaseState,
            onPurchaseSupport: {
                Task {
                    await viewModel.purchaseSupport()
                }
            },
            onRestorePurchases: {
                Task {
                    await viewModel.restoreSupportPurchases()
                }
            },
            onLeaveReview: {
                AppReviewRequester.requestReview()
            }
        )
        .task {
            await viewModel.loadSupportProducts()
        }
    }
}
