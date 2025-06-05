//
//  SequenceSettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct SequenceSettingsView: View {
    @Binding var action: SequenceAction
    @State private var isRecording = false
    @State private var recordedActions: [TimedInputAction] = []

    var body: some View {
        Section(header: Text("Sequence Settings")) {
            HStack {
                Text("Loop Count")
                Spacer()
                TextField("", value: $action.loopCount, formatter: NumberFormatter.integer)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
            }

            HStack {
                Text("Playback Speed")
                Spacer()
                Text("\(action.playbackSpeed, specifier: "%.1f")x")
            }

            Slider(value: $action.playbackSpeed, in: 0.1...5.0, step: 0.1)

            Button(action: {
                isRecording ? stopRecording() : startRecording()
            }) {
                Label(isRecording ? "Stop Recording" : "Record Sequence",
                      systemImage: isRecording ? "stop.circle" : "record.circle")
                    .foregroundColor(isRecording ? .red : .accentColor)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .padding(.vertical, 4)
        }

        if !action.actions.isEmpty {
            Section(header: Text("Recorded Actions")) {
                List {
                    ForEach(action.actions) { input in
                        SequenceActionRow(action: input)
                    }
                    .onDelete(perform: deleteAction)
                }
                .frame(minHeight: 100, maxHeight: 200)
            }
        }
    }

    private func startRecording() {
        isRecording = true
        recordedActions = []
        // TODO: Hook into event monitor or record real input
    }

    private func stopRecording() {
        isRecording = false
        // For now, populate dummy data if none recorded
        if recordedActions.isEmpty {
            let mouse = AnyMacroAction(MouseClickAction())
            let key = AnyMacroAction(KeyPressAction())

            action.actions = [
                TimedInputAction(timestamp: 0.0, action: mouse),
                TimedInputAction(timestamp: 0.5, action: key),
                TimedInputAction(timestamp: 1.0, action: mouse)
            ]
        } else {
            action.actions = recordedActions
        }
    }

    private func deleteAction(at offsets: IndexSet) {
        action.actions.remove(atOffsets: offsets)
    }
}

// MARK: - Formatter Extension
extension NumberFormatter {
    static let integer: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 0
        return nf
    }()
}
