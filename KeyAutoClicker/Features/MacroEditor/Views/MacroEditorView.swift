//
//  MacroEditorView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI
import AppKit

struct MacroEditorView: View {

    // MARK: - Properties

    @StateObject var viewModel: MacroEditorViewModel

    @Environment(\.presentationMode) var presentationMode
    @FocusState private var nameFieldFocused: Bool
    @State private var eventMonitor: Any?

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
            shortcutsUpdateHandler: shortcutsUpdateHandler,
            edgeLimitsPreview: EdgeLimitsPreviewWindowController()
        )
        _viewModel = StateObject(wrappedValue: vm)
    }

    private var hasTiming: Bool {
        let type = viewModel.macro.action.base.type
        return type == .keyPress || type == .mouseClick
    }

    private var isMouseClick: Bool {
        viewModel.macro.action.base.type == .mouseClick
    }

    private var isTextInput: Bool {
        viewModel.macro.action.base.type == .textInput
    }

    // Text input has no per-iteration sound — these are only consulted for
    // the mouseClick / keyPress paths (the sound column is hidden for textInput).
    private var iterationSoundLabel: String {
        switch viewModel.macro.action.base.type {
        case .mouseClick: return "On Click"
        case .keyPress:   return "On Press"
        case .textInput:  return ""
        }
    }

    private var iterationSoundIcon: String {
        switch viewModel.macro.action.base.type {
        case .mouseClick: return "cursorarrow.click"
        case .keyPress:   return "keyboard"
        case .textInput:  return ""
        }
    }

    private var typeAccent: Color {
        Color.accent(for: viewModel.macro.action.base.type)
    }

    private func resignFocus() {
        nameFieldFocused = false
        NSApp.keyWindow?.makeFirstResponder(nil)
    }

    private func setupEventMonitor() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            guard let window = event.window,
                  let hitView = window.contentView?.hitTest(event.locationInWindow) else {
                return event
            }
            if !(hitView is NSTextField) && !(hitView is NSTextView) {
                window.makeFirstResponder(nil)
            }
            return event
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            headerView

            Divider()

            ScrollView {
                VStack(spacing: 12) {
                    identityHero

                    VStack(spacing: 10) {
                        if hasTiming {
                            HeroTimingPanel(
                                delayText: viewModel.delayInputBinding,
                                cpsText: viewModel.cpsInputBinding,
                                onCommit: { viewModel.finishTimingEdit() }
                            )
                        }

                        ActionEditorView(viewModel: viewModel)

                        if hasTiming {
                            HStack(alignment: .top, spacing: 10) {
                                randomDelaySection
                                if isMouseClick {
                                    randomMovementSection
                                }
                            }
                        }

                        if isTextInput {
                            notificationSection
                        } else {
                            HStack(alignment: .top, spacing: 10) {
                                clickLimitSection
                                notificationSection
                            }

                            edgeLimitsSection
                        }

                        soundSection
                    }
                    .opacity(viewModel.macro.isEnabled ? 1.0 : 0.45)
                    .disabled(!viewModel.macro.isEnabled)
                    .animation(.easeInOut(duration: 0.15), value: viewModel.macro.isEnabled)
                }
                .padding(14)
                .frame(maxWidth: .infinity)
            }
            .frame(minHeight: 400)
        }
        .frame(minWidth: 720, idealWidth: 780, maxWidth: 900,
               minHeight: 600, idealHeight: 780, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
        .tint(typeAccent)
        .environment(\.macroAccent, typeAccent)
        .animation(.easeInOut(duration: 0.2), value: viewModel.macro.action.base.type)
        .onAppear {
            setupEventMonitor()
            if !viewModel.isNew {
                DispatchQueue.main.async {
                    NSApp.keyWindow?.makeFirstResponder(nil)
                }
            }
        }
        .onDisappear {
            if let monitor = eventMonitor {
                NSEvent.removeMonitor(monitor)
                eventMonitor = nil
            }
        }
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

    // MARK: - Identity Hero

    private var identityHero: some View {
        HStack(alignment: .center, spacing: 16) {
            EmojiPickerField(
                emoji: $viewModel.macro.emoji,
                size: 52,
                fallbackSystemImage: viewModel.macro.action.base.icon
            )

            VStack(alignment: .leading, spacing: 4) {
                Text("MACRO")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.secondary)
                TextField("Untitled Macro", text: $viewModel.macro.name)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20, weight: .semibold))
                    .focused($nameFieldFocused)
                    .onSubmit { resignFocus() }
                    .accessibilityIdentifier("Macro Name Field")
                Rectangle()
                    .fill(nameFieldFocused ? typeAccent : Color.gray.opacity(0.35))
                    .frame(height: nameFieldFocused ? 1.5 : 1)
                    .animation(.easeInOut(duration: 0.15), value: nameFieldFocused)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().frame(height: 56)

            VStack(alignment: .leading, spacing: 4) {
                Text("TRIGGER")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    KeyShortcutButton(
                        shortcut: Binding<KeyShortcut>(
                            get: { viewModel.macro.keyShortcut },
                            set: { viewModel.updateKeyShortcut($0) }
                        ),
                        prominent: true
                    )
                    if !viewModel.macro.keyShortcut.isNever {
                        Button(action: {
                            viewModel.updateKeyShortcut(.never)
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Clear shortcut")
                    }
                }
            }

            Divider().frame(height: 56)

            VStack(spacing: 6) {
                Text(viewModel.macro.isEnabled ? "ENABLED" : "DISABLED")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(viewModel.macro.isEnabled ? typeAccent : .secondary)
                Toggle("", isOn: $viewModel.macro.isEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.large)
                    .labelsHidden()
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color(NSColor.controlBackgroundColor).opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(viewModel.macro.isEnabled
                        ? typeAccent.opacity(0.4)
                        : Color.gray.opacity(0.18),
                        lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.15), value: viewModel.macro.isEnabled)
    }

    // MARK: - Sections

    private var randomDelaySection: some View {
        MacroEditorSection("Random Delay", enabled: $viewModel.macro.randomDelay) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(viewModel.macro.randomDelayRange.lowerBound, specifier: "%.2f")×")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(viewModel.macro.randomDelayRange.upperBound, specifier: "%.2f")×")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                RangeSlider(range: $viewModel.macro.randomDelayRange, bounds: 0.5...2.0)
                    .frame(height: 28)

                Text("Multiplies each delay by a value within this range.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var randomMovementSection: some View {
        let action = viewModel.mouseClickAction
        let moveRangeBinding = Binding<Double>(
            get: { action?.moveRange.upperBound ?? 1 },
            set: { viewModel.updateMouseMoveRange($0) }
        )
        let flipYBinding = Binding<Bool>(
            get: { action?.flipY ?? false },
            set: { viewModel.updateMouseFlipY($0) }
        )
        let randomMoveBinding = Binding<Bool>(
            get: { action?.moveMouse ?? false },
            set: { viewModel.updateMouseRandomMovement($0) }
        )

        return MacroEditorSection("Random Move", enabled: randomMoveBinding) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Range")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("±\(Int(action?.moveRange.upperBound ?? 0)) px")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Slider(value: moveRangeBinding, in: 1...20, step: 1)
                    .frame(height: 28)

                Toggle("Flip Y-Axis", isOn: flipYBinding)
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
        }
    }

    /// Renamed from "Repeat" — when the corner toggle is OFF the section title
    /// reads as "no limit" and the macro runs indefinitely. When ON, the count
    /// is the cap. This makes the disabled state intuitive without relying on
    /// secondary text.
    private var clickLimitSection: some View {
        MacroEditorSection("Limit Repeats", enabled: invertedIndefiniteBinding) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Stop after")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Stepper(
                        value: countStepperBinding,
                        in: 1...999
                    ) {
                        UnitTextField(
                            text: Binding(
                                get: {
                                    let value = viewModel.macro.repeatCount
                                    return value == -1 ? "1" : "\(value)"
                                },
                                set: { newValue in
                                    if let val = Int(newValue), val >= 1 {
                                        viewModel.macro.repeatCount = val
                                    }
                                }
                            ),
                            unit: "repeats",
                            width: 60
                        )
                    }
                }

                Text(viewModel.macro.repeatCount == -1
                     ? "No limit — runs until stopped manually."
                     : "Stops automatically after \(viewModel.macro.repeatCount) repeat\(viewModel.macro.repeatCount == 1 ? "" : "s").")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var invertedIndefiniteBinding: Binding<Bool> {
        Binding(
            get: { !viewModel.indefiniteRepeatBinding.wrappedValue },
            set: { viewModel.indefiniteRepeatBinding.wrappedValue = !$0 }
        )
    }

    private var countStepperBinding: Binding<Int> {
        Binding(
            get: {
                let v = viewModel.macro.repeatCount
                return v == -1 ? 1 : v
            },
            set: { viewModel.macro.repeatCount = $0 }
        )
    }

    private var edgeLimitsSection: some View {
        MacroEditorSection("Edge Limits", enabled: viewModel.edgeLimitsEnabledBinding) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("Threshold")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        UnitTextField(
                            text: Binding(
                                get: { String(format: "%.0f", viewModel.macro.edgeLimits.threshold) },
                                set: { if let value = Double($0) { viewModel.updateEdgeThreshold(value) } }
                            ),
                            unit: "px",
                            width: 60
                        )
                        .accessibilityIdentifier("Edge Threshold Field")
                    }

                    Text("Stops the macro when the cursor enters any selected zone within \(Int(viewModel.macro.edgeLimits.threshold)) px of the screen edge.")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)

                EdgeLimitsGrid(limits: $viewModel.macro.edgeLimits)
            }
        }
    }

    private var notificationSection: some View {
        MacroEditorSection("Notifications") {
            VStack(alignment: .leading, spacing: 8) {
                Picker("", selection: $viewModel.macro.notificationPersistence) {
                    ForEach(NotificationPersistence.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                Text(viewModel.notificationDescription)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var soundSection: some View {
        MacroEditorSection("Sound") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 16) {
                    soundColumn(
                        label: "On Start",
                        icon: "play.fill",
                        selection: $viewModel.macro.soundOnStart,
                        testAction: { await viewModel.playStartSound() }
                    )

                    if !isTextInput {
                        soundColumn(
                            label: iterationSoundLabel,
                            icon: iterationSoundIcon,
                            selection: $viewModel.macro.soundOnClick,
                            testAction: { await viewModel.playClickSound() }
                        )
                    }
                }

                if !isTextInput && viewModel.macro.soundOnClick != "No Sound" {
                    throttleNotice
                }
            }
        }
    }

    private func soundColumn(
        label: String,
        icon: String,
        selection: Binding<String>,
        testAction: @escaping () async -> Void
    ) -> some View {
        let isActive = selection.wrappedValue != "No Sound"
        return HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(isActive
                        ? typeAccent.opacity(0.14)
                        : Color.gray.opacity(0.12))
                    .frame(width: 26, height: 26)
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isActive ? typeAccent : Color.secondary)
            }

            Text(label)
                .font(.callout)

            Picker("", selection: selection) {
                ForEach(viewModel.availableSounds, id: \.self) { sound in
                    Text(sound).tag(sound)
                }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .onChange(of: selection.wrappedValue) { _, newValue in
                Task { await viewModel.onSoundChanged(newValue) }
            }

            Button {
                Task { await testAction() }
            } label: {
                Image(systemName: isActive ? "speaker.wave.2.fill" : "speaker.slash")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isActive ? typeAccent : Color.secondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .disabled(!isActive)
            .help("Preview sound")
        }
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: 0.15), value: isActive)
    }

    private var throttleNotice: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "info.circle.fill")
                .font(.caption)
                .foregroundStyle(typeAccent.opacity(0.75))
            Text("Sounds throttle to ~13/sec at high rates so they stay audible.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(typeAccent.opacity(0.07))
        )
    }
}
