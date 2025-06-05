//
//  MacroEditorView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import SwiftUI

struct MacroEditorView: View {
    @Binding var macro: Macro
    let isNew: Bool
    let onComplete: (() -> Void)?
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject private var appState: AppStateViewModel
    
    @State private var delayInput: String = ""
    @State private var cpsInput: String = ""
    @State private var isEditingTiming = false
    @State private var timingLastEdited = Date()


    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    basicInfoSection
                    ActionSettingsView(macro: $macro)
                    timingSection
                    if macro.action.base.type == .keyPress || macro.action.base.type == .mouseClick {
                        repeatSection
                    }
                    soundSection
                    notificationSection
                }
                .padding()
                .frame(maxWidth: .infinity)
            }
            .toolbarRole(.editor)
            .toolbarTitleMenu {
                Text("\(isNew ? "New" : "Edit") \($macro.action.wrappedValue.base.name)")
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        (onComplete ?? ({() in }))()
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 550, maxWidth: .infinity, idealHeight: 800, maxHeight: .infinity)
        .background(Color.clear)
    }

    private var basicInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Macro Name", text: $macro.name)
                .textFieldStyle(.roundedBorder)

            HStack {
                Text("Shortcut")
                Spacer()
                KeyShortcutButton(
                    shortcut: Binding(
                        get: { macro.keyShortcut.asKeyShortcut },
                        set: {
                            macro.keyShortcut = KeyShortcutCodableWrapper.from($0)
                            appState.setupShortcuts()
                        }
                    ),
                    onChanged: {
                        appState.setupShortcuts()
                    }
                )
            }

            Toggle("Enabled", isOn: $macro.isEnabled)
        }
        .editorSectionStyle()
    }

    private var timingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
                Text("Timing")
                    .font(.headline)

                HStack(spacing: 16) {
                    Spacer()
                    VStack(alignment: .leading) {
                        Text("Delay (ms)")
                        Text(" ")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        TextField("", text: Binding(
                            get: {
                                if !isEditingTiming { return String(format: "%.0f", macro.delay) }
                                return delayInput
                            },
                            set: { newValue in
                                delayInput = newValue
                                timingLastEdited = Date()
                                isEditingTiming = true
                                if let value = Double(newValue) {
                                    macro.delay = value
                                    cpsInput = formatCPS(delayMS: value)
                                }
                            }
                        ))
                        .frame(width: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .multilineTextAlignment(.trailing)
                        .onSubmit { finishTimingEdit() }
                    }.frame(minWidth: 100, maxWidth: .infinity)
                    VStack(alignment: .leading) {
                        Text("CPS")
                        Text("(max: 30 cps)")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        TextField("", text: Binding(
                            get: {
                                if !isEditingTiming { return String(format: "%.2f", 1000.0 / macro.delay) }
                                return cpsInput
                            },
                            set: { newValue in
                                cpsInput = newValue
                                timingLastEdited = Date()
                                isEditingTiming = true
                                if let value = Double(newValue), value != 0 {
                                    macro.delay = 1000.0 / value
                                    delayInput = String(format: "%.0f", macro.delay)
                                }
                            }
                        ))
                        .frame(width: 80)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { finishTimingEdit() }
                    }.frame(minWidth: 100, maxWidth: .infinity)
                    Spacer()
                }

                Toggle("Random Delay", isOn: $macro.randomDelay)

                if macro.randomDelay {
                    VStack(alignment: .leading) {
                        Text("Delay Multiplier Range:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        HStack {
                            Text("\(macro.randomDelayRange.lowerBound, specifier: "%.2f")x")
                            Spacer()
                            Text("\(macro.randomDelayRange.upperBound, specifier: "%.2f")x")
                        }
                        .font(.caption)

                        RangeSlider(range: $macro.randomDelayRange, bounds: 0.5...2.0)
                            .frame(height: 30)
                            .padding(.vertical, 8)
                    }
                }
            }
            .onChange(of: timingLastEdited) { () in
                // Start debounce
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    if Date().timeIntervalSince(timingLastEdited) >= 3 {
                        finishTimingEdit()
                    }
                }
            }
        .editorSectionStyle()
    }

    private var repeatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Repeat")
                .font(.headline)

            HStack {
                Stepper("Repeat Count", value: $macro.repeatCount, in: 1...999)
                    .disabled(macro.repeatCount == -1)

                Spacer()

                Toggle("Indefinite", isOn: Binding(
                    get: { macro.repeatCount == -1 },
                    set: { macro.repeatCount = $0 ? -1 : 1 }
                ))
                .toggleStyle(.checkbox)
            }

            if macro.repeatCount != -1 {
                Text("Will run \(macro.repeatCount) time\(macro.repeatCount == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("Will run indefinitely until manually stopped")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .editorSectionStyle()
    }
    

    private var notificationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notification Popups")
                .font(.headline)
            
            Picker("Notification Preference", selection: $macro.notificationPersistence) {
                ForEach(NotificationPersistence.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            
            if macro.notificationPersistence == .none {
                Text("No popups will be shown.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if (macro.notificationPersistence == .startAndEnd) {
                Text("Will show a popup when the macro starts and stops.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if (macro.notificationPersistence == .whileRunning) {
                Text("Will show a popup the entire time the macro is running.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .editorSectionStyle()
    }

    private var soundSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sound")
                .font(.headline)

            GroupBox(label: Label("On Start", systemImage: "play.circle")) {
                HStack {
                    Picker("", selection: $macro.soundOnStart) {
                        ForEach(availableSounds, id: \.self) { sound in
                            Text(sound).tag(sound)
                        }
                    }
                    .labelsHidden()
                    .onChange(of: macro.soundOnStart) { _, newValue in
                        AppStateViewModel.shared.playSound(named: newValue)
                    }

                    Spacer()

                    Button("Test") {
                        AppStateViewModel.shared.playSound(named: macro.soundOnStart)
                    }
                    .disabled(macro.soundOnStart == "No Sound")
                    .help("Preview the start sound")
                }
                .padding(.horizontal)
            }

            GroupBox(label: Label("On Click", systemImage: "cursorarrow.click")) {
                HStack {
                    Picker("", selection: $macro.soundOnClick) {
                        ForEach(availableSounds, id: \.self) { sound in
                            Text(sound).tag(sound)
                        }
                    }
                    .labelsHidden()
                    .onChange(of: macro.soundOnClick) { _, newValue in
                        AppStateViewModel.shared.playSound(named: newValue)
                    }

                    Spacer()

                    Button("Test") {
                        AppStateViewModel.shared.playSound(named: macro.soundOnClick)
                    }
                    .disabled(macro.soundOnClick == "No Sound")
                    .help("Preview the click sound")
                }
                .padding(.horizontal)
            }
        }
        .editorSectionStyle()
    }
    
    private func finishTimingEdit() {
        isEditingTiming = false

        // Clamp CPS to between 0.00001 and 30
        let currentCPS = 1000.0 / macro.delay
        let clampedCPS = max(min(currentCPS, 30), 0.00001)
        macro.delay = 1000.0 / clampedCPS

        delayInput = String(format: "%.0f", macro.delay)
        cpsInput = formatCPS(delayMS: macro.delay)
    }

}

func formatCPS(delayMS value: Double) -> String {
    let cps = 1000.0 / value
    let formatted = String(format: "%.2f", cps)
    
    return formatted.hasSuffix("00") ? String(Int(cps)) :
           formatted.hasSuffix("0") ? String(format: "%.1f", cps) :
           formatted
}

// MARK: - Formatter Extension
extension NumberFormatter {
    static let decimal: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.minimumFractionDigits = 0
        nf.maximumFractionDigits = 2
        return nf
    }()
}
