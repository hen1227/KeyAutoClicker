//
//  SettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @State private var isShowingSupportModal = false

    init(soundService: SoundServiceProtocol,
         storageService: StorageServiceProtocol,
         permissionService: PermissionServiceProtocol,
         notificationService: NotificationServiceProtocol,
         settingsService: SettingsServiceProtocol,
         macroService: MacroServiceProtocol,
         macroExecutorService: MacroExecutorServiceProtocol? = nil,
         supportPurchaseService: SupportPurchaseServiceProtocol) {

        _viewModel = StateObject(wrappedValue: SettingsViewModel(
            soundService: soundService,
            storageService: storageService,
            permissionService: permissionService,
            notificationService: notificationService,
            settingsService: settingsService,
            macroService: macroService,
            macroExecutorService: macroExecutorService,
            supportPurchaseService: supportPurchaseService
        ))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                // MARK: - About Footer
                VStack(spacing: 12) {
                    Image(nsImage: NSImage(named: "Icon") ?? NSImage())
                        .resizable()
                        .frame(width: 64, height: 64)

                    VStack(spacing: 4) {
                        HStack(spacing: 8) {
                            Text("KeyAutoClicker")
                                .font(.headline)

                            if viewModel.supportPurchaseState.isSupporter {
                                SupporterBadge(compact: true)
                            }
                        }

                        Text(viewModel.appVersion)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    HStack(spacing: 10) {
                        Button {
                            viewModel.prepareSupportModalPresentation()
                            isShowingSupportModal = true
                        } label: {
                            if viewModel.supportPurchaseState.isSupporter {
                                Label("Supported", systemImage: "heart.fill")
                            } else {
                                Label("Support", systemImage: "heart")
                            }
                        }
                        .controlSize(.large)
                        .buttonStyle(.borderedProminent)

                        Button("View on GitHub") {
                            viewModel.openGitHubRepo()
                        }
                        .buttonStyle(.link)
                    }
                }
                .padding(.top, 12)

                // MARK: - Application Section
                Section {
                    SettingsSectionHeader(title: "Application")

                    VStack(spacing: 0) {
                        SettingsRow(title: "Show in Menu Bar", icon: "menubar.rectangle") {
                            Toggle("", isOn: Binding(
                                get: { viewModel.settings.showInMenuBar },
                                set: { viewModel.setShowInMenuBar($0) }
                            ))
                            .toggleStyle(.switch)
                            .disabled(!viewModel.settings.showInDock)
                        }

                        Divider()
                            .padding(.leading, 40)

                        SettingsRow(title: "Show in Dock", icon: "dock.rectangle") {
                            Toggle("", isOn: Binding(
                                get: { viewModel.settings.showInDock },
                                set: { viewModel.setShowInDock($0) }
                            ))
                            .toggleStyle(.switch)
                            .disabled(!viewModel.settings.showInMenuBar)
                        }

                        Divider()
                            .padding(.leading, 40)

                        SettingsRow(title: "Stay Open When Closed", icon: "arrow.triangle.2.circlepath") {
                            Toggle("", isOn: Binding(
                                get: { viewModel.settings.keepRunningOnClose },
                                set: { viewModel.setKeepRunningOnClose($0) }
                            ))
                            .toggleStyle(.switch)
                            .disabled(!viewModel.settings.showInMenuBar)
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                // MARK: - Shortcuts Section
                Section {
                    SettingsSectionHeader(title: "Global Shortcuts")

                    VStack(spacing: 0) {
                        SettingsRow(title: "Global Stop Key", subtitle: "Stops all running macros immediately", icon: "xmark.octagon") {
                            KeyShortcutButton(
                                shortcut: Binding(
                                    get: { viewModel.settings.effectiveGlobalStopShortcut },
                                    set: { viewModel.updateGlobalStopShortcut($0) }
                                ),
                                accessibilityIdentifier: "Global Stop Shortcut"
                            )
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                    Text("Note: The Global Stop Key works even when the app is in the background, but only if system permissions are granted.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // MARK: - Notifications Section
                Section {
                    SettingsSectionHeader(title: "Notifications")

                    VStack(spacing: 0) {
                        SettingsRow(title: "Compact Notifications", subtitle: "Smaller, less intrusive popups", icon: "bell.badge") {
                            Toggle("", isOn: Binding(
                                get: { viewModel.settings.useCompactNotifications },
                                set: { viewModel.setCompactNotifications($0) }
                            ))
                            .toggleStyle(.switch)
                        }

                        Divider()
                            .padding(.leading, 40)

                        SettingsRow(title: "Notification Position", icon: "rectangle.grid.1x2") {
                            Picker("", selection: Binding(
                                get: { viewModel.settings.notificationPlacement },
                                set: { viewModel.setNotificationPlacement($0) }
                            )) {
                                ForEach(NotificationPlacement.allCases, id: \.self) { placement in
                                    Text(placement.displayName).tag(placement)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 140)
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )

                    Text("Note: You can disable notifications for each macro individually.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // MARK: - Sound Effects Section
                Section {
                    SettingsSectionHeader(title: "Sound Effects")

                    VStack(spacing: 0) {
//                        SettingsRow(title: "Play Sounds", icon: "speaker.wave.2") {
//                            Toggle("", isOn: $viewModel.settings.playSounds)
//                                .toggleStyle(.switch)
//                        }

//                        Divider()
//                            .padding(.leading, 40)

                        SettingsRow(title: "Volume", icon: "speaker.wave.3.fill") {
                            HStack {
                                Slider(value: $viewModel.settings.soundVolume, in: 0...1)
                                    .frame(width: 100)

                                Button(action: { viewModel.testSound() }) {
                                    Image(systemName: "play.circle")
                                }
                                .buttonStyle(.plain)
                                .help(String(localized: "Test Sound", comment: "Help text for playing a sample settings sound."))
                            }
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                // MARK: - Macro Backup Section
                Section {
                    SettingsSectionHeader(title: "Macro Backup")

                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            Button {
                                viewModel.exportMacros()
                            } label: {
                                Label("Export Macros", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                            }
                            .controlSize(.large)

                            Button {
                                viewModel.importMacros()
                            } label: {
                                Label("Import Macros", systemImage: "square.and.arrow.down")
                                    .frame(maxWidth: .infinity)
                            }
                            .controlSize(.large)
                        }

                        if viewModel.exportSuccessful {
                            Text("Export Successful!")
                                .foregroundColor(.green)
                                .font(.caption)
                        }

                        if viewModel.importSuccessful {
                            Text("Import Successful!")
                                .foregroundColor(.green)
                                .font(.caption)
                        }
                    }
                    .padding()
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                // MARK: - Accessibility Section
                Section {
                    SettingsSectionHeader(title: "Permissions")

                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Image(systemName: viewModel.hasAccessibilityPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.title2)
                                .foregroundColor(viewModel.hasAccessibilityPermission ? .green : .yellow)

                            VStack(alignment: .leading, spacing: 2) {
                                if viewModel.hasAccessibilityPermission {
                                    Text("System Access Granted")
                                        .font(.headline)
                                    Text("KeyAutoClicker can control your computer.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("System Access Required")
                                        .font(.headline)
                                    Text("Required for clicking and typing.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }

                            Spacer()

                            if !viewModel.hasAccessibilityPermission {
                                Button("Open Settings") {
                                    viewModel.openAccessibilityPreferences()
                                }
                            }
                        }
                        .padding()
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                // MARK: - Danger Zone / Reset
                Section {
                    SettingsSectionHeader(title: "Reset")

                    VStack(spacing: 0) {
                        Button(role: .destructive) {
                            viewModel.showResetAlert = true
                        } label: {
                            Label("Reset All Settings", systemImage: "trash")
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity)
                        }
                        .controlSize(.large)
                        .padding()
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                // MARK: Footer Info
                VStack(spacing: 12) {
                    Text("Made with ❤️ by Henry Abrahamsen")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("© 2026 Henhen1227, LLC")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(32)

        }
        .frame(width: 550, height: 600)
        .background(Color(nsColor: .windowBackgroundColor)) // Ensure background for scroll view
        .sheet(isPresented: $isShowingSupportModal, onDismiss: {
            viewModel.finishSupportModalPresentation()
        }) {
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
                    viewModel.requestAppStoreReview()
                }
            )
            .task {
                await viewModel.loadSupportProducts()
            }
        }
        .alert("Reset All Settings?", isPresented: $viewModel.showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                viewModel.resetAllSettings()
            }
        } message: {
            Text("This will delete all your macros and reset settings to default. This action cannot be undone.")
        }
        .onAppear {
            Task {
                await viewModel.checkPermissions()
            }
        }
    }
}
