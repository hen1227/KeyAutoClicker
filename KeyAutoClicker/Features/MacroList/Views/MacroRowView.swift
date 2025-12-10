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
            notificationService: parentViewModel.notificationService,
            soundService: parentViewModel.soundService
        )
        
        // Assign it to the wrapper
        _viewModel = StateObject(wrappedValue: vm)
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // Left side - Icon and Info
            HStack(spacing: 16) {
                // Status Icon
                statusIcon
                
                // Main Info Section
                VStack(alignment: .leading, spacing: 12) {
                    // Macro Name
                    Text(viewModel.macro.name)
                        .font(.headline)
                        .lineLimit(1)
                    
                    // Action and Trigger Row
                    HStack(spacing: 32) {
                        // Action
                        HStack(spacing: 8) {
                            Image(systemName: viewModel.statusIcon)
                                .font(.subheadline)
                                .foregroundColor(.accentColor)
                                .frame(width: 20)
                            
                            Text(viewModel.actionDescription)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .lineLimit(1)
                        }
                    }
                    
                    // Quick Info Pills
                    quickInfoPills
                }
                
                Spacer(minLength: 16)
            }
            .padding(.leading, 16)
            .padding(.vertical, 16)
            
            // Right side - Control Buttons
            controlButtons
                .padding(.trailing, 16)
        }
        .background(backgroundView)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(borderOverlay)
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
        .onChange(of: macro) { newValue in
            viewModel.macro = newValue
        }
    }
    
    // MARK: - View Components
    
    private var statusIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    viewModel.isActive ? Color.green.opacity(0.15) :
                        !viewModel.macro.isEnabled ? Color.gray.opacity(0.1) :
                        Color.accentColor.opacity(0.1)
                )
                .frame(width: 40, height: 40)
            
            Image(systemName: viewModel.statusIcon)
                .foregroundColor(
                    viewModel.isActive ? .green :
                        !viewModel.macro.isEnabled ? .gray :
                            .accentColor
                )
                .font(.system(size: 18))
        }
    }
    
    private var quickInfoPills: some View {
        HStack(spacing: 12) {
            // CPS/Delay
            HStack(spacing: 4) {
                Image(systemName: "timer")
                    .font(.caption2)
                Text(viewModel.cpsText)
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
                    if viewModel.shortcutDescription != "No Shortcut" {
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
                .disabled(!viewModel.macro.isEnabled && !viewModel.isActive)
                .help(viewModel.isActive ? "Stop macro" : "Start macro")
                .accessibilityIdentifier("RunStop Button")
            }
            
            Divider()
                .frame(height: 32)
                .padding(.horizontal, 4)
            
            VStack(spacing: 8) {
                // Edit button
                Button(action: {
                    viewModel.edit()
                }) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13))
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Edit macro")
                .accessibilityIdentifier("Edit Button")
                
                // Delete button
                Button(action: {
                    viewModel.promptDelete()
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Delete macro")
                .accessibilityIdentifier("Delete Button")
            }
        }
    }
    
    // MARK: - Background and Overlay
    
    @ViewBuilder
    private var backgroundView: some View {
        if viewModel.isActive {
            LinearGradient(
                colors: [
                    Color.green.opacity(0.05),
                    Color.green.opacity(0.02)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if !viewModel.macro.isEnabled {
            Color.gray.opacity(0.05)
//        } else if viewModel.isHovering {
//            Color.primary.opacity(0.02)
        } else {
            Color(NSColor.controlBackgroundColor)
        }
    }
    
    private var borderOverlay: some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(
                viewModel.isActive ? Color.green.opacity(0.3) :
                    !viewModel.macro.isEnabled ? Color.gray.opacity(0.15) :
                    Color.gray.opacity(0.15),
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
            Label(
                viewModel.macro.isEnabled ? "Disable" : "Enable",
                systemImage: viewModel.macro.isEnabled ? "pause.fill" : "play.fill"
            )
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
