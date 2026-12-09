//
//  MacroRowView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/19/25.
//

import SwiftUI

struct MacroRowView: View {
    @StateObject private var viewModel: MacroRowViewModel
    private let macro: Macro

    init(macro: Macro, parentViewModel: MacroListViewModel) {
        self.macro = macro

        // Create the VM
        let vm = MacroRowViewModel(
            macro: macro,
            parentViewModel: parentViewModel,
            macroService: parentViewModel.macroService,
            executorService: parentViewModel.executorService,
            keySequenceRecorderService: parentViewModel.keySequenceRecorderService,
            notificationService: parentViewModel.notificationService,
            soundService: parentViewModel.soundService
        )

        // Assign it to the wrapper
        _viewModel = StateObject(wrappedValue: vm)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left side - Icon and Info
            HStack(spacing: 14) {
                // Status Icon
                statusIcon

                // Main Info Section
                VStack(alignment: .leading, spacing: 6) {
                    // Macro Name
                    Text(viewModel.macro.name)
                        .font(.headline)
                        .lineLimit(1)

                    // Action description
                    HStack(spacing: 6) {
                        Image(systemName: viewModel.statusIcon)
                            .font(.caption)
                            .foregroundColor(accentColor)

                        Text(viewModel.actionDescription)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    // Quick Info Pills
                    quickInfoPills
                        .padding(.top, 2)
                }

                Spacer(minLength: 12)
            }
            .padding(.leading, 12)
            .padding(.vertical, 12)

            // Right side - Control Buttons
            controlButtons
                .padding(.trailing, 12)
        }
        .background(backgroundView)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(borderOverlay)
        .shadow(
            color: viewModel.isHovering ? accentColor.opacity(0.15) : Color.black.opacity(0.03),
            radius: viewModel.isHovering ? 5 : 2,
            x: 0,
            y: viewModel.isHovering ? 2 : 1
        )
        .animation(.easeOut(duration: 0.15), value: viewModel.isHovering)
        .animation(.easeOut(duration: 0.2), value: viewModel.isActive)
        .accessibilityIdentifier("MacroRow_\(viewModel.macro.name)")
        .onHover { hovering in
            viewModel.setHovering(hovering)
        }
        .contextMenu { contextMenuContent }
        .sheet(isPresented: $viewModel.showEditSheet) {
            if let macro = viewModel.editingMacro {
                MacroEditorView(
                    macro: macro,
                    isNew: false,
                    onComplete: { editedMacro async in
                        await viewModel.updateMacro(editedMacro)
                        viewModel.closeEditSheet()
                    },
                    soundService: viewModel.soundService,
                    notificationService: viewModel.notificationService,
                    keySequenceRecorderService: viewModel.keySequenceRecorderService,
                    executorService: viewModel.executorService,
                    shortcutsUpdateHandler: {_ in }
                )
            }
        }
        .confirmationDialog(
            viewModel.deleteAlertTitle,
            isPresented: $viewModel.showDeleteAlert,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                viewModel.confirmDelete()
            }
            Button("Cancel", role: .cancel) {
                viewModel.cancelDelete()
            }
        } message: {
            Text(viewModel.deleteAlertMessage)
        }
        .onChange(of: macro) { _, newValue in
            viewModel.macro = newValue
        }
    }

    // MARK: - View Components

    private var accentColor: Color {
        if viewModel.isActive { return .green }
        if !viewModel.macro.isEnabled { return .gray }
        return Color.accent(for: viewModel.macro.action.base.type)
    }

    @ViewBuilder
    private var statusIcon: some View {
        let emoji = viewModel.macro.emoji
        if !emoji.isEmpty {
            ZStack {
//                RoundedRectangle(cornerRadius: 9, style: .continuous)
//                    .fill(accentColor.opacity(0.14))
//                    .frame(width: 40, height: 40)
//                RoundedRectangle(cornerRadius: 9, style: .continuous)
//                    .strokeBorder(accentColor.opacity(0.25), lineWidth: 1)
//                    .frame(width: 40, height: 40)
                Text(emoji)
                    .font(.system(size: 30))
            }
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accentColor.opacity(0.95), accentColor.opacity(0.65)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 40, height: 40)
                    .shadow(color: accentColor.opacity(viewModel.macro.isEnabled ? 0.3 : 0.15), radius: 4, x: 0, y: 2)

                Image(systemName: viewModel.statusIcon)
                    .foregroundColor(.white)
                    .font(.system(size: 17, weight: .semibold))
            }
        }
    }

    private var quickInfoPills: some View {
        HStack(spacing: 12) {
            // Timing
            HStack(spacing: 4) {
                Image(systemName: "timer")
                    .font(.caption2)
                Text(viewModel.timingText)
                    .font(.caption2)
            }
            .foregroundColor(.secondary)

            // Repeat Count
            HStack(spacing: 4) {
                Image(systemName: "repeat")
                    .font(.caption2)
                Text(viewModel.repeatText)
                    .font(.caption2)
            }
            .foregroundColor(.secondary)

            // Sound indicator
            if viewModel.hasSounds {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 8) {
            VStack(spacing: 12) {
                // Trigger
                HStack(spacing: 6) {
                    if !viewModel.macro.keyShortcut.isNever {
                        Text("\(viewModel.macro.keyShortcut.displayString)")
                            .font(.callout)
                            .foregroundColor(.primary)
                    } else {
                        Text("No Shortcut")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Play/Stop button
                Button(action: {
                    viewModel.toggleExecution()
                }) {
                    if viewModel.isActive {
                        HStack(spacing: 4) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 12))
                            Text("Stop")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .frame(width: 70)
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 12))
                            Text("Run")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .frame(width: 70)
                    }
                }
                .controlSize(.regular)
                .disabled(!viewModel.canRun && !viewModel.isActive)
                .help(viewModel.isActive
                      ? String(localized: "Stop macro", comment: "Help text for stopping one macro.")
                      : String(localized: "Start macro", comment: "Help text for starting one macro."))
                .accessibilityIdentifier("RunStop Button")
            }

            Divider()
                .frame(height: 32)
                .padding(.horizontal, 4)

            HStack(spacing: 6) {
                enableDisableButton
                editButton
                deleteButton
            }
        }
    }

    private var enableDisableButton: some View {
        Button(action: {
            Task {
                await viewModel.setEnabled(!viewModel.macro.isEnabled)
            }
        }) {
            Image(systemName: "power")
                .font(.system(size: 12, weight: .semibold))
                .frame(width: 26, height: 26)
                .foregroundStyle(viewModel.macro.isEnabled ? accentColor : Color.secondary)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(viewModel.macro.isEnabled ? accentColor.opacity(0.13) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(viewModel.macro.isEnabled ? accentColor.opacity(0.28) : Color.secondary.opacity(0.18), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .help(viewModel.macro.isEnabled
              ? String(localized: "Disable macro", comment: "Help text for disabling one macro.")
              : String(localized: "Enable macro", comment: "Help text for enabling one macro."))
        .accessibilityLabel(viewModel.macro.isEnabled
                            ? String(localized: "Disable macro", comment: "Accessibility label for disabling one macro.")
                            : String(localized: "Enable macro", comment: "Accessibility label for enabling one macro."))
        .accessibilityValue(viewModel.macro.isEnabled
                            ? String(localized: "Enabled", comment: "Accessibility value for an enabled macro.")
                            : String(localized: "Disabled", comment: "Accessibility value for a disabled macro."))
        .accessibilityIdentifier("Enable Macro Button")
    }

    private var editButton: some View {
        Button(action: {
            viewModel.edit()
        }) {
            Image(systemName: "pencil")
                .font(.system(size: 12, weight: .medium))
                .frame(width: 26, height: 26)
                .foregroundStyle(Color.secondary)
                .background(rowToolBackground)
                .overlay(rowToolBorder)
        }
        .buttonStyle(.plain)
        .help(String(localized: "Edit macro", comment: "Help text for editing one macro."))
        .accessibilityIdentifier("Edit Button")
    }

    private var deleteButton: some View {
        Button(action: {
            viewModel.promptDelete()
        }) {
            Image(systemName: "trash")
                .font(.system(size: 12, weight: .medium))
                .frame(width: 26, height: 26)
                .foregroundStyle(Color.secondary)
                .background(rowToolBackground)
                .overlay(rowToolBorder)
        }
        .buttonStyle(.plain)
        .help(String(localized: "Delete macro", comment: "Help text for deleting one macro."))
        .accessibilityIdentifier("Delete Button")
    }

    private var rowToolBackground: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(Color.primary.opacity(0.035))
    }

    private var rowToolBorder: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
    }

    // MARK: - Background and Overlay

    @ViewBuilder
    private var backgroundView: some View {
        if viewModel.isActive {
            LinearGradient(
                colors: [
                    Color.green.opacity(0.10),
                    Color.green.opacity(0.04)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if !viewModel.macro.isEnabled {
            Color.gray.opacity(0.06)
        } else {
            Color(NSColor.controlBackgroundColor)
        }
    }

    private var borderOverlay: some View {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(
                viewModel.isActive ? Color.green.opacity(0.4) :
                    !viewModel.macro.isEnabled ? Color.gray.opacity(0.18) :
                    viewModel.isHovering ? accentColor.opacity(0.4) :
                    Color.primary.opacity(0.08),
                lineWidth: 1
            )
    }

    // MARK: - Context Menu

    @ViewBuilder
    private var contextMenuContent: some View {
        Button(action: {
            Task {
                await viewModel.run()
            }
        }) {
            Label("Run Now", systemImage: "play.fill")
        }
        .disabled(!viewModel.canRun)

        Button(action: {
            Task {
                await viewModel.toggleEnabled()
            }
        }) {
            if viewModel.macro.isEnabled {
                Label("Disable", systemImage: "pause.fill")
            } else {
                Label("Enable", systemImage: "play.fill")
            }
        }

        Button(action: {
            Task {
                viewModel.edit()
            }
        }) {
            Label("Edit", systemImage: "pencil")
        }

        Divider()

        Button(action: {
            Task {
                await viewModel.duplicate()
            }
        }) {
            Label("Duplicate", systemImage: "doc.on.doc")
        }

        Button(action: {
            Task {
                await viewModel.export()
            }
        }) {
            Label("Export", systemImage: "square.and.arrow.up")
        }

        Divider()

        Button(role: .destructive, action: {
            viewModel.promptDelete()
        }) {
            Label("Delete", systemImage: "trash")
        }
    }
}
