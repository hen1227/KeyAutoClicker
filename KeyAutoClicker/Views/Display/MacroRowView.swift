//
//  MacroRowView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/19/25.
//

import SwiftUI

struct MacroRowView: View {
    @EnvironmentObject private var appState: AppStateViewModel
    @Binding var macro: Macro
    var isActive: Bool

    
    private var holdLabel: some View {
        switch macro.action.base.type {
        case .mouseClick:
            let hold = (macro.action.base as! MouseClickAction).holdDuration
            return Label(
                hold == 0 ? "Tap" : "Hold: \(Int(hold))ms",
                systemImage: hold == 0 ? "hand.tap" : "hand.point.up.left.fill"
            )
        case .keyPress:
            let hold = (macro.action.base as! KeyPressAction).holdDuration
            return Label(
                hold == 0 ? "Tap" : "Hold: \(Int(hold))ms",
                systemImage: hold == 0 ? "hand.tap" : "hand.point.up.left.fill"
            )
        default:
            return Label("",systemImage: "")
        }
    }

    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Top Section
            HStack {
                Image(systemName: macro.action.base.icon)
                    .foregroundColor(isActive ? .green : .accentColor)
                    .frame(width: 24)

                Text(macro.name)
                    .font(.headline)
                    .frame(width: 140, alignment: .leading)

                Spacer()

                VStack(spacing: 2) {
                    Text(macro.keyShortcut.asKeyShortcut.stringValue())
                        .font(.subheadline)
                    Text(macro.actionDescription)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(width: 160, alignment: .center)

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        AppStateViewModel.shared.executeMacro(macro)
                    } label: {
                        // Label("Start", systemImage: "play.fill")
                        Image(systemName: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .disabled(isActive || macro.keyShortcut.asKeyShortcut.isNever) // prevent duplicate starts

                    Button {
                        AppStateViewModel.shared.stopMacro(macro)
                    } label: {
//                         Label("Stop", systemImage: "stop.fill")
                        Image(systemName: "stop.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .disabled(!isActive) // only enabled when running
                }
                .frame(width: 115)
                
            }
            .padding(.top, 8)

            // Info Section
            HStack(spacing: 12) {
                Label("Trigger: \(macro.keyShortcut.asKeyShortcut.stringValue())", systemImage: "bolt")
                Label("Delay: \(Int(macro.delay))ms | \(formatCPS(delayMS: macro.delay)) CPS", systemImage: "timer")
                Label(
                    (macro.soundOnStart == "No Sound" ? "No Start Sound" : "Start Sound: \(macro.soundOnStart)"),
                    systemImage: macro.soundOnStart != "No Sound" ? "speaker.wave.2.fill" : "speaker.slash.fill"
                )
                Label(
                    (macro.soundOnClick == "No Sound" ? "No Click Sound" : "Click Sound: \(macro.soundOnClick)"),
                    systemImage: macro.soundOnClick != "No Sound" ? "speaker.wave.2.fill" : "speaker.slash.fill"
                )
                Label(
                    macro.repeatCount == -1
                        ? "Repeats: ∞"
                        : "Repeats: \(macro.repeatCount)",
                    systemImage: "repeat"
                )
                holdLabel
                Spacer()
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 12)
        .padding(.horizontal)
//        .background(isActive ? Color.green.opacity(0.12) : ShapeStyle.regularMaterial)
        .background(isActive ? Color.green.opacity(0.12) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.25), lineWidth: 1)
        )
        .onDrag {
            let tempURL = appState.exportMacroToTempFile(macro)
            return NSItemProvider(contentsOf: tempURL)!
        }
    }
}
