//
//  MacroEditorView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct MacroEditorView: View {
    
    // MARK: - Properties
    
    @StateObject var viewModel: MacroEditorViewModel
    
    @Environment(\.presentationMode) var presentationMode
    
    init(
        macro: Macro,
        isNew: Bool,
        onComplete: ((Macro) async -> Void)?,
        soundService: SoundServiceProtocol,
        notificationService: NotificationServiceProtocol,
        shortcutsUpdateHandler: ((KeyShortcut) -> Void)? = nil
    ) {
        let vm = MacroEditorViewModel(
            macro: macro,
            isNew: isNew,
            onComplete: onComplete,
            soundService: soundService,
            notificationService: notificationService,
            shortcutsUpdateHandler: shortcutsUpdateHandler
        )
        _viewModel = StateObject(wrappedValue: vm)
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Scrollable content
            ScrollView {
                VStack(spacing: 24) {
                    basicInfoSection
                    
                    ActionEditorView(viewModel: viewModel)
                    
                    if viewModel.macro.action.base.type == .keyPress || viewModel.macro.action.base.type == .mouseClick {
                        timingSection
                    }
                    
                    repeatSection
                    soundSection
                    notificationSection
                }
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .frame(minHeight: 400)
        }
        .frame(minWidth: 600, idealWidth: 650, maxWidth: 800,
               minHeight: 600, idealHeight: 750, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        HStack {
            Text("\(viewModel.isNew ? "New" : "Edit") \(viewModel.macro.action.base.name)")
                .font(.title2)
                .fontWeight(.semibold)
                .accessibilityIdentifier("Editor Title")
            
            Spacer()
            
            Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }
            .buttonStyle(.bordered)
            .keyboardShortcut(.escape)
            .accessibilityIdentifier("Cancel")
            
            Button("Done") {
                Task {
                    await viewModel.save()
                    presentationMode.wrappedValue.dismiss()
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return)
            .accessibilityIdentifier("Done")
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - Sections
    
    private var basicInfoSection: some View {
        MacroEditorSection("Basic Settings") {
            VStack(spacing: 12) {
                EditMacroRow("Name") {
                    TextField("Macro Name", text: $viewModel.macro.name)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("Macro Name Field")
                }
                
                EditMacroRow("Shortcut") {
                    HStack {
                        KeyShortcutButton(
                            shortcut: Binding<KeyShortcut>(
                                get: { viewModel.macro.keyShortcut },
                                set: { viewModel.updateKeyShortcut($0) }
                            )
                        )
                        
                        if (!viewModel.macro.keyShortcut.isNever) {
                            Button(action: {
                                viewModel.updateKeyShortcut(.never)
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help("Clear shortcut")
                        }
                    }
                }
                
                EditMacroRow("Enabled") {
                    Toggle("", isOn: $viewModel.macro.isEnabled)
                        .toggleStyle(.switch)
                }
            }
        }
    }
    
    private var timingSection: some View {
        MacroEditorSection("Timing") {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 40) {
                    // Delay
                    HStack(alignment: .bottom, spacing: 8) {
                        Text("Delay")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        UnitTextField(
                            text: viewModel.delayInputBinding,
                            unit: "ms",
                            width: 80,
                            onCommit: { viewModel.finishTimingEdit() }
                        )
                        .accessibilityIdentifier("Delay Field")
                    }
                    
                    // CPS
                    HStack(alignment: .bottom, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CPS")
                                .font(.subheadline)
                            Text("(max: 30)")
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                        
                        UnitTextField(
                            text: viewModel.cpsInputBinding,
                            width: 80,
                            onCommit: { viewModel.finishTimingEdit() }
                        )
                    }
                }
                
                Divider()
                
                // Random Delay
                VStack(alignment: .leading, spacing: 12) {
                    EditMacroRow("Random Delay") {
                        Toggle("", isOn: $viewModel.macro.randomDelay)
                            .toggleStyle(.switch)
                    }
                    
                    if viewModel.macro.randomDelay {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("\(viewModel.macro.randomDelayRange.lowerBound, specifier: "%.2f")x")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(viewModel.macro.randomDelayRange.upperBound, specifier: "%.2f")x")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            RangeSlider(range: $viewModel.macro.randomDelayRange, bounds: 0.5...2.0)
                                .frame(height: 30)
                        }
                    }
                }
            }
        }
    }
    
    private var repeatSection: some View {
        MacroEditorSection("Repeat") {
            VStack(spacing: 12) {
                EditMacroRow("Count") {
                    if viewModel.macro.repeatCount != -1 {
                        Stepper(value: $viewModel.macro.repeatCount, in: 1...999) {
                            UnitTextField(
                                text: Binding(
                                    get: { "\(viewModel.macro.repeatCount)" },
                                    set: { if let val = Int($0) { viewModel.macro.repeatCount = val } }
                                ),
                                unit: "times",
                                width: 80
                            )
                        }
                    } else {
                        Text("Indefinite")
                            .foregroundColor(.secondary)
                            .italic()
                    }
                }
                
                EditMacroRow("Indefinite") {
                    Toggle("", isOn: viewModel.indefiniteRepeatBinding)
                        .toggleStyle(.switch)
                }
                
                // Info text
                HStack(spacing: 6) {
                    Image(systemName: viewModel.macro.repeatCount == -1 ? "infinity" : "info.circle")
                    Text(viewModel.macro.repeatCount == -1
                         ? "Will run indefinitely until manually stopped"
                         : "Will run \(viewModel.macro.repeatCount) time\(viewModel.macro.repeatCount == 1 ? "" : "s")")
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
            }
        }
    }
    
    private var notificationSection: some View {
        MacroEditorSection("Notifications") {
            VStack(alignment: .leading, spacing: 12) {
                Picker("", selection: $viewModel.macro.notificationPersistence) {
                    ForEach(NotificationPersistence.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                    Text(viewModel.notificationDescription)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
        }
    }
    
    private var soundSection: some View {
        MacroEditorSection("Sound") {
            VStack(spacing: 16) {
                // On Start Sound
                soundRow(
                    label: "On Start",
                    icon: "play.circle",
                    selection: $viewModel.macro.soundOnStart,
                    testAction: { await viewModel.playStartSound() }
                )
                
                // On Click Sound
                soundRow(
                    label: "On Click",
                    icon: "cursorarrow.click",
                    selection: $viewModel.macro.soundOnClick,
                    testAction: { await viewModel.playClickSound() }
                )
            }
        }
    }
    
    private func soundRow(
        label: String,
        icon: String,
        selection: Binding<String>,
        testAction: @escaping () async -> Void
    ) -> some View {
        EditMacroRow(label) {
            HStack {
                Picker("", selection: selection) {
                    ForEach(viewModel.availableSounds, id: \.self) { sound in
                        Text(sound).tag(sound)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 160)
                .onChange(of: selection.wrappedValue) { _, newValue in
                    Task { await viewModel.onSoundChanged(newValue) }
                }

                Spacer()
                
                Button("Test") {
                    Task { await testAction() }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(selection.wrappedValue == "No Sound")
            }
        }
    }
}
