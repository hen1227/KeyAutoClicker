import SwiftUI

struct SequenceRecorderView: View {
    @EnvironmentObject private var appState: AppStateViewModel

    @State private var startStopShortcut: KeyShortcut = .never
    @State private var isRecording = false
    @State private var startTime: TimeInterval?
    @State private var timer: Timer?
    
    let recordingNotificationUUID: UUID = UUID()
    
    let columns = InputListener.eventTypesList.sorted { $0.rawValue < $1.rawValue }

    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Start/Stop Key:")
                Spacer()
                KeyShortcutButton(shortcut: $startStopShortcut)
                Button(isRecording ? "Stop" : "Record") {
                    toggleRecording()
                }
                .buttonStyle(.borderedProminent)
            }
            
            Divider()
            
            Text("Live Event Timeline")
                .font(.headline)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        ForEach(columns, id: \.self) { type in
                            Text(type.label)
                                .font(.caption)
                                .frame(maxWidth: .infinity)
                                .multilineTextAlignment(.center)
                        }
                    }
                    
                    ForEach(appState.inputListener.recordedEvents.indices, id: \.self) { i in
                        let event = appState.inputListener.recordedEvents[i]
                        HStack {
                            ForEach(columns, id: \.self) { type in
                                ZStack {
                                    Circle()
                                        .fill(Color(event.type == type ? type.color : .clear))
                                        .frame(width: event.type == type ? 20 : 0, height: 20)
                                        .frame(maxWidth: .infinity)
                                    
                                    if event.type == type {
                                        if event.type == .keyUp || event.type == .keyDown,
                                           let chars = event.characters, !chars.isEmpty {
                                            Text(chars)
                                                .font(.caption2)
                                                .foregroundColor(.primary)
                                        } else {
                                            Image(systemName: event.type.symbolName)
                                                .font(.caption2)
                                                .foregroundColor(.primary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    
                    HStack {
                        Button("▶️ Play Sequence") {
                            let sequence = appState.inputListener.toSequenceAction(from: startTime)
                            MacroExecutor.shared.executeSequence(action: sequence) {
                                print("✅ Playback finished")
                            }
                        }
                        
                        Button("💾 Save to Macros") {
                            let sequence = appState.inputListener.toSequenceAction(from: startTime)
                            let macro = Macro(name: "Manual Save Sequence", action: AnyMacroAction(sequence))
                            appState.macros.append(macro)
                            appState.saveMacros()
                            NotificationManager.shared.showPopup(
                                title: "Saved to Macros",
                                subtitle: "Sequence saved as new macro",
                                icon: "tray.and.arrow.down",
                                duration: 2
                            )
                        }
                    }
                    .padding(.top)
                }
                .padding(.horizontal)
            }
        }
        .padding()
        .frame(minWidth: 600, minHeight: 500)
        .onDisappear {
            timer?.invalidate()
        }
    }

    private func toggleRecording() {
        if isRecording {
            appState.inputListener.stopRecording()
            isRecording = false
            timer?.invalidate()
            NotificationManager.shared.dismissPopup(id: recordingNotificationUUID)
            NotificationManager.shared.showPopup(
                title: "Recording Stopped",
                subtitle: "Captured \(appState.inputListener.recordedEvents.count) events.",
                icon: "stop.circle",
                duration: 3
            )
            
            let sequence = appState.inputListener.toSequenceAction(from: startTime)
            let macro = Macro(name: "Recorded Sequence", action: AnyMacroAction(sequence))
            appState.macros.append(macro)
            appState.saveMacros()

        } else {
            appState.inputListener.configureRecording(
                startKey: startStopShortcut,
                countdown: 3,
                onStart: {
                    isRecording = true
                    startTime = ProcessInfo.processInfo.systemUptime
                    NotificationManager.shared.showPopup(
                        title: "Recording Started",
                        subtitle: "Now tracking inputs...",
                        icon: "record.circle",
                        duration: nil, // persistent notification
                        id: recordingNotificationUUID
                    )
                    // Live update timer
                    timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                        // Just triggers a view update
                        withAnimation { }
                    }
                },
                onStop: {
                    isRecording = false
                    timer?.invalidate()
                }
            )
            appState.inputListener.startRecording()
        }
    }
}

extension NSEvent.EventType {
    var color: NSColor {
        switch self {
        case .keyDown: return .systemGreen
        case .keyUp: return .systemRed
        case .leftMouseDown: return .systemBlue
        case .leftMouseUp: return .systemTeal
        case .rightMouseDown: return .systemOrange
        case .rightMouseUp: return .systemPink
        case .mouseMoved: return .systemGray
        case .leftMouseDragged: return .systemPurple
        case .swipe: return .systemBrown
        case .scrollWheel: return .systemYellow
        default: return .black
        }
    }

    var label: String {
        switch self {
        case .keyDown: return "Key Down"
        case .keyUp: return "Key Up"
        case .leftMouseDown: return "Left Click Down"
        case .leftMouseUp: return "Left Click Up"
        case .rightMouseDown: return "Right Click Down"
        case .rightMouseUp: return "Right Click Up"
        case .mouseMoved: return "Mouse Move"
        case .leftMouseDragged: return "Left Drag"
        case .swipe: return "Swipe"
        case .scrollWheel: return "Scroll"
        default: return "Other"
        }
    }
}

extension NSEvent.EventType {
    var symbolName: String {
        switch self {
        case .keyDown, .keyUp:
            return "keyboard"
        case .leftMouseDown:
            return "rectangle.leftthird.inset.filled"
        case .leftMouseUp:
            return "rectangle.leftthird.inset"
        case .rightMouseDown:
            return "rectangle.rightthird.inset.filled"
        case .rightMouseUp:
            return "rectangle.rightthird.inset"
        case .mouseMoved:
            return "arrow.up.left.and.arrow.down.right"
        case .leftMouseDragged:
            return "hand.draw"
        case .swipe:
            return "hand.point.left.fill"
        case .scrollWheel:
            return "arrow.up.and.down.circle"
        default:
            return "questionmark"
        }
    }
}

