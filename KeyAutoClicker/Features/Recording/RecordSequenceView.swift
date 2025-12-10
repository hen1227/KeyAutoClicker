//import SwiftUI
//
//struct SequenceRecorderView: View {
//    @EnvironmentObject private var appState: AppStateViewModel
//
//    @State private var startStopShortcut: KeyShortcut = KeyShortcut.never
//    @State private var isRecording = false
//    @State private var timer: Timer?
//    @State private var selectedBundleIndex: Int? = nil
//    @State private var selectedEventIndex: Int? = nil
//    @State private var expandedBundles: Set<Int> = []
//    @State private var showSaveDialog = false
//    @State private var sequenceName = "Recorded Sequence"
//    @State private var hasUnsavedChanges = false
//    
//    let recordingNotificationUUID: UUID = UUID()
//    
//    // Bundle consecutive similar events together
//    var bundledEvents: [EventBundle] {
//        var bundles: [EventBundle] = []
//        var currentBundle: EventBundle?
//        
//        for (index, event) in appState.inputListener.recordedEvents.enumerated() {
//            let eventType = categorizeEventType(event.event.type)
//            
//            if let bundle = currentBundle, bundle.type == eventType {
//                // Add to existing bundle
//                currentBundle?.events.append((index, event))
//            } else {
//                // Save previous bundle and start new one
//                if let bundle = currentBundle {
//                    bundles.append(bundle)
//                }
//                currentBundle = EventBundle(
//                    type: eventType,
//                    events: [(index, event)]
//                )
//            }
//        }
//        
//        // Don't forget the last bundle
//        if let bundle = currentBundle {
//            bundles.append(bundle)
//        }
//        
//        return bundles
//    }
//    
//    var body: some View {
//        VStack(spacing: 16) {
//            // Recording Controls
//            HStack {
//                Text("Start/Stop Key:")
//                Spacer()
//                KeyShortcutButton(shortcut: $startStopShortcut)
//                Button(isRecording ? "Stop" : "Record") {
//                    toggleRecording()
//                }
//                .buttonStyle(.borderedProminent)
//            }
//            .padding(.horizontal)
//            
//            // Unsaved Changes Warning
//            if hasUnsavedChanges {
//                HStack {
//                    Image(systemName: "exclamationmark.triangle.fill")
//                        .foregroundColor(.yellow)
//                    Text("You have unsaved changes")
//                        .font(.caption)
//                    Spacer()
//                }
//                .padding(.horizontal)
//                .padding(.vertical, 8)
//                .background(Color.yellow.opacity(0.1))
//                .clipShape(RoundedRectangle(cornerRadius: 8))
//                .padding(.horizontal)
//            }
//            
//            Divider()
//            
//            // Main content area with visual canvas and timeline
//            HStack(spacing: 0) {
//                // Visual Canvas
//                VStack {
//                    Text("Visual Sequence Map")
//                        .font(.headline)
//                    
//                    SequenceVisualCanvas(
//                        events: appState.inputListener.recordedEvents,
//                        selectedEventIndex: $selectedEventIndex,
//                        bundledEvents: bundledEvents,
//                        selectedBundleIndex: selectedBundleIndex
//                    )
//                    .frame(minHeight: 400)
//                    .background(Color.gray.opacity(0.05))
//                    .clipShape(RoundedRectangle(cornerRadius: 8))
//                    .overlay(
//                        RoundedRectangle(cornerRadius: 8)
//                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
//                    )
//                    .padding()
//                }
//                .frame(minWidth: 400)
//                
//                Divider()
//                
//                // Event Timeline List with Bundles
//                VStack {
//                    HStack {
//                        Text("Event Timeline")
//                            .font(.headline)
//                        Spacer()
//                        Button(action: {
//                            // Expand/collapse all
//                            if expandedBundles.count == bundledEvents.count {
//                                expandedBundles.removeAll()
//                            } else {
//                                expandedBundles = Set(0..<bundledEvents.count)
//                            }
//                        }) {
//                            Image(systemName: expandedBundles.count == bundledEvents.count ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
//                                .font(.caption)
//                        }
//                        .buttonStyle(.plain)
//                        .help(expandedBundles.count == bundledEvents.count ? "Collapse All" : "Expand All")
//                    }
//                    .padding(.horizontal)
//                    
//                    ScrollViewReader { proxy in
//                        ScrollView {
//                            VStack(alignment: .leading, spacing: 4) {
//                                ForEach(Array(bundledEvents.enumerated()), id: \.offset) { bundleIndex, bundle in
//                                    BundledEventRow(
//                                        bundle: bundle,
//                                        bundleIndex: bundleIndex,
//                                        isSelected: selectedBundleIndex == bundleIndex,
//                                        isExpanded: Binding(
//                                            get: { expandedBundles.contains(bundleIndex) },
//                                            set: { isExpanded in
//                                                if isExpanded {
//                                                    expandedBundles.insert(bundleIndex)
//                                                } else {
//                                                    expandedBundles.remove(bundleIndex)
//                                                }
//                                            }
//                                        ),
//                                        selectedEventIndex: $selectedEventIndex
//                                    )
//                                    .id(bundleIndex)
//                                    .onTapGesture {
//                                        selectedBundleIndex = bundleIndex
//                                        // Select the first event in the bundle
//                                        if let firstEvent = bundle.events.first {
//                                            selectedEventIndex = firstEvent.0
//                                        }
//                                    }
//                                    .background(
//                                        selectedBundleIndex == bundleIndex ?
//                                        Color.accentColor.opacity(0.1) : Color.clear
//                                    )
//                                    .clipShape(RoundedRectangle(cornerRadius: 6))
//                                    
//                                    // Expanded events
//                                    if expandedBundles.contains(bundleIndex) {
//                                        ForEach(bundle.events, id: \.0) { eventIndex, event in
//                                            HStack {
//                                                Spacer()
//                                                    .frame(width: 20)
//                                                EventTimelineRow(
//                                                    event: event,
//                                                    index: eventIndex,
//                                                    isSelected: selectedEventIndex == eventIndex
//                                                )
//                                                .onTapGesture {
//                                                    selectedEventIndex = eventIndex
//                                                    selectedBundleIndex = bundleIndex
//                                                }
//                                            }
//                                        }
//                                    }
//                                }
//                            }
//                            .padding()
//                        }
//                        .onChange(of: selectedBundleIndex) { newValue in
//                            if let index = newValue {
//                                withAnimation {
//                                    proxy.scrollTo(index, anchor: .center)
//                                }
//                            }
//                        }
//                    }
//                }
//                .frame(width: 300)
//            }
//            
//            // Action Buttons
//            HStack {
//                Button("Test Play") {
//                    let sequence = appState.inputListener.toSequenceAction()
//                    MacroExecutor.shared.executeSequence(action: sequence) {
//                        // Playback finished
//                   }
//                }
//                .disabled(appState.inputListener.recordedEvents.isEmpty)
//                
////                Button("🗑️ Clear") {
////                    showClearConfirmation()
////                }
////                .disabled(appState.inputListener.recordedEvents.isEmpty)
//
//                Spacer()
//                
//                Button("Save as Macro") {
//                    showSaveDialog = true
//                }
//                .buttonStyle(.borderedProminent)
//                .disabled(appState.inputListener.recordedEvents.isEmpty)
//            }
//            .padding()
//        }
//        .frame(minWidth: 800, minHeight: 600)
//        .sheet(isPresented: $showSaveDialog) {
//            SaveSequenceSheet(
//                sequenceName: $sequenceName,
//                isPresented: $showSaveDialog,
//                onSave: { name, repeatCount, playbackSpeed in
//                    saveSequence(name: name, repeatCount: repeatCount, playbackSpeed: playbackSpeed)
//                }
//            )
//        }
//        .onDisappear {
//            timer?.invalidate()
//        }
//        .onChange(of: appState.inputListener.recordedEvents.count) { _ in
//            hasUnsavedChanges = !appState.inputListener.recordedEvents.isEmpty
//        }
//    }
//    
//    private func categorizeEventType(_ type: NSEvent.EventType) -> EventCategory {
//        switch type {
//        case .leftMouseDown, .leftMouseUp:
//            return .leftClick
//        case .rightMouseDown, .rightMouseUp:
//            return .rightClick
//        case .mouseMoved:
//            return .mouseMove
//        case .leftMouseDragged:
//            return .drag
//        case .keyDown, .keyUp:
//            return .key
//        case .scrollWheel:
//            return .scroll
//        default:
//            return .other
//        }
//    }
//
//    private func toggleRecording() {
//        if isRecording {
//            appState.inputListener.stopRecording()
//            isRecording = false
//            timer?.invalidate()
//            NotificationService.shared.dismissPopup(id: recordingNotificationUUID)
//            NotificationService.shared.showPopup(
//                title: "Recording Stopped",
//                subtitle: "Captured \(appState.inputListener.recordedEvents.count) events.",
//                icon: "stop.circle",
//                duration: 3
//            )
//            hasUnsavedChanges = true
//
//        } else {
//            appState.inputListener.configureRecording(
//                startKey: startStopShortcut,
//                countdown: 3,
//                onCountDown: { secondsRemaining in
//                    if secondsRemaining > 0 {
//                        // Show "Recording starts in \(secondsRemaining)..."
//                        NotificationService.shared.showPopup(
//                            title: "Will begin tracking inputs",
//                            subtitle: "Starting in \(secondsRemaining)...",
//                            icon: "record.circle",
//                            duration: 1, // persistent notification
//                            id: recordingNotificationUUID
//                        )
//                    } else {
//                        // Countdown cancelled or finished
//                    }
//                },
//                onStart: {
//                    isRecording = true
//                    NotificationService.shared.showPopup(
//                        title: "Recording Started",
//                        subtitle: "Now tracking inputs...",
//                        icon: "record.circle",
//                        duration: nil, // persistent notification
//                        id: recordingNotificationUUID
//                    )
//                    // Live update timer
//                    timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
//                        // Just triggers a view update
//                        withAnimation { }
//                    }
//                },
//                onStop: {
//                    isRecording = false
//                    timer?.invalidate()
//                }
//            )
//            appState.inputListener.startRecording()
//        }
//    }
//
//    private func saveSequence(name: String, repeatCount: Int, playbackSpeed: Double) {
//        var sequence = appState.inputListener.toSequenceAction()
//        sequence.name = name
//        sequence.playbackSpeed = playbackSpeed
//        
//        var macro = Macro(name: name, action: AnyMacroAction(sequence))
//        macro.repeatCount = repeatCount
//        
//        appState.macros.append(macro)
//        appState.saveMacros()
//        
//        hasUnsavedChanges = false
//        
//        NotificationService.shared.showPopup(
//            title: "Saved to Macros",
//            subtitle: "\(name) - \(sequence.actions.count) actions",
//            icon: "tray.and.arrow.down",
//            duration: 2
//        )
//    }
//}
//
//// Event Category for bundling
//enum EventCategory: String {
//    case leftClick = "Left Clicks"
//    case rightClick = "Right Clicks"
//    case mouseMove = "Mouse Moves"
//    case drag = "Drags"
//    case key = "Key Presses"
//    case scroll = "Scrolls"
//    case other = "Other"
//    
//    var icon: String {
//        switch self {
//        case .leftClick: return "cursorarrow.click"
//        case .rightClick: return "cursorarrow.click.2"
//        case .mouseMove: return "cursorarrow"
//        case .drag: return "hand.draw"
//        case .key: return "keyboard"
//        case .scroll: return "scroll"
//        case .other: return "questionmark"
//        }
//    }
//    
//    var color: Color {
//        switch self {
//        case .leftClick: return .blue
//        case .rightClick: return .orange
//        case .mouseMove: return .gray
//        case .drag: return .purple
//        case .key: return .green
//        case .scroll: return .yellow
//        case .other: return .secondary
//        }
//    }
//}
//
//// Bundle of similar consecutive events
//struct EventBundle {
//    let type: EventCategory
//    var events: [(Int, InputListener.RecordedEvent)]
//    
//    var summary: String {
//        if events.count == 1 {
//            return type.rawValue.dropLast().description // Remove 's' for singular
//        } else {
//            return "\(events.count) \(type.rawValue)"
//        }
//    }
//    
//    var timeRange: String {
//        guard let first = events.first?.1.timestamp,
//              let last = events.last?.1.timestamp else { return "" }
//        
//        if first == last {
//            return String(format: "%.2fs", first)
//        } else {
//            return String(format: "%.2f-%.2fs", first, last)
//        }
//    }
//}
//
//// Bundled Event Row View
//struct BundledEventRow: View {
//    let bundle: EventBundle
//    let bundleIndex: Int
//    let isSelected: Bool
//    @Binding var isExpanded: Bool
//    @Binding var selectedEventIndex: Int?
//    
//    var body: some View {
//        HStack {
//            // Expand/Collapse button for bundles with multiple events
//            if bundle.events.count > 1 {
//                Button(action: {
//                    withAnimation {
//                        isExpanded.toggle()
//                    }
//                }) {
//                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
//                        .font(.caption)
//                }
//                .buttonStyle(.plain)
//                .frame(width: 20)
//            } else {
//                Spacer()
//                    .frame(width: 20)
//            }
//            
//            // Bundle icon
//            Image(systemName: bundle.type.icon)
//                .foregroundColor(bundle.type.color)
//                .frame(width: 20)
//            
//            // Bundle summary
//            VStack(alignment: .leading, spacing: 2) {
//                Text(bundle.summary)
//                    .font(.caption)
//                    .fontWeight(isSelected ? .semibold : .regular)
//                
//                if bundle.events.count > 1 {
//                    Text(bundle.timeRange)
//                        .font(.caption2)
//                        .foregroundColor(.secondary)
//                }
//            }
//            
//            Spacer()
//            
//            // Badge for multiple events
//            if bundle.events.count > 1 {
//                Text("\(bundle.events.count)")
//                    .font(.caption2)
//                    .padding(.horizontal, 6)
//                    .padding(.vertical, 2)
//                    .background(bundle.type.color.opacity(0.2))
//                    .clipShape(Capsule())
//            }
//        }
//        .padding(.horizontal, 8)
//        .padding(.vertical, 6)
//    }
//}
//
//// Enhanced Visual Canvas with auto-fit and multi-monitor support
//struct SequenceVisualCanvas: View {
//    let events: [InputListener.RecordedEvent]
//    @Binding var selectedEventIndex: Int?
//    let bundledEvents: [EventBundle]
//    let selectedBundleIndex: Int?
//    
//    @State private var canvasSize: CGSize = .zero
//    
//    // Get all screens and their arrangement
//    private var screensConfiguration: ScreensConfiguration {
//        let screens = NSScreen.screens
//        var minX: CGFloat = 0
//        var minY: CGFloat = 0
//        var maxX: CGFloat = 0
//        var maxY: CGFloat = 0
//        
//        for screen in screens {
//            let frame = screen.frame
//            minX = min(minX, frame.minX)
//            minY = min(minY, frame.minY)
//            maxX = max(maxX, frame.maxX)
//            maxY = max(maxY, frame.maxY)
//        }
//        
//        let totalWidth = maxX - minX
//        let totalHeight = maxY - minY
//        
//        // Normalize screen positions relative to the total bounds
//        let normalizedScreens = screens.map { screen -> ScreenInfo in
//            let frame = screen.frame
//            return ScreenInfo(
//                frame: CGRect(
//                    x: frame.minX - minX,
//                    y: frame.minY - minY,
//                    width: frame.width,
//                    height: frame.height
//                ),
//                isMain: screen === NSScreen.main
//            )
//        }
//        
//        return ScreensConfiguration(
//            screens: normalizedScreens,
//            totalSize: CGSize(width: totalWidth, height: totalHeight),
//            offset: CGPoint(x: -minX, y: -minY)
//        )
//    }
//    
//    // Calculate scale to fit canvas
//    private func calculateScale(canvasSize: CGSize, desktopSize: CGSize) -> CGFloat {
//        guard canvasSize.width > 0 && canvasSize.height > 0 &&
//              desktopSize.width > 0 && desktopSize.height > 0 else { return 1.0 }
//        
//        let padding: CGFloat = 20
//        let availableWidth = canvasSize.width - (padding * 2)
//        let availableHeight = canvasSize.height - (padding * 2)
//        
//        let scaleX = availableWidth / desktopSize.width
//        let scaleY = availableHeight / desktopSize.height
//        
//        return min(scaleX, scaleY)
//    }
//    
//    // Get indices for the selected bundle
//    var highlightedIndices: Set<Int> {
//        guard let bundleIndex = selectedBundleIndex,
//              bundleIndex < bundledEvents.count else { return [] }
//        
//        return Set(bundledEvents[bundleIndex].events.map { $0.0 })
//    }
//    
//    var body: some View {
//        GeometryReader { geometry in
//            let config = screensConfiguration
//            let scale = calculateScale(
//                canvasSize: geometry.size,
//                desktopSize: config.totalSize
//            )
//            let scaledSize = CGSize(
//                width: config.totalSize.width * scale,
//                height: config.totalSize.height * scale
//            )
//            
//            ZStack {
//                // Center the scaled content
//                VStack {
//                    Spacer()
//                    HStack {
//                        Spacer()
//                        
//                        ZStack(alignment: .topLeading) {
//                            // Desktop backgrounds for all monitors
//                            ForEach(Array(config.screens.enumerated()), id: \.offset) { index, screen in
//                                DesktopPlaceholder(
//                                    frame: CGRect(
//                                        x: screen.frame.minX * scale,
//                                        y: screen.frame.minY * scale,
//                                        width: screen.frame.width * scale,
//                                        height: screen.frame.height * scale
//                                    ),
//                                    isMain: screen.isMain,
//                                    monitorIndex: index + 1
//                                )
//                            }
//                            
//                            // Mouse paths and events overlay
//                            Canvas { context, size in
//                                guard !events.isEmpty else { return }
//                                
//                                // Draw all paths first (background)
//                                drawPaths(context: context, scale: scale, offset: config.offset)
//                                
//                                // Draw highlighted paths on top
//                                if !highlightedIndices.isEmpty {
//                                    drawPaths(context: context, scale: scale, offset: config.offset, highlighted: true)
//                                }
//                                
//                                // Draw event markers
//                                drawEventMarkers(context: context, scale: scale, offset: config.offset)
//                            }
//                            .frame(width: scaledSize.width, height: scaledSize.height)
//                        }
//                        .frame(width: scaledSize.width, height: scaledSize.height)
//                        
//                        Spacer()
//                    }
//                    Spacer()
//                }
//            }
//            .onAppear {
//                canvasSize = geometry.size
//            }
//            .onChange(of: geometry.size) { newSize in
//                canvasSize = newSize
//            }
//        }
//    }
//    
//    private func drawPaths(context: GraphicsContext, scale: CGFloat, offset: CGPoint, highlighted: Bool = false) {
//        var lastPosition: CGPoint? = nil
//        var lastEventType: NSEvent.EventType? = nil
//        
//        for (index, event) in events.enumerated() {
//            // Adjust for multi-monitor offset and scale
//            let position = CGPoint(
//                x: (event.screenLocation.x + offset.x) * scale,
//                y: (event.screenLocation.y + offset.y) * scale
//            )
//            
//            let isInHighlight = highlightedIndices.contains(index)
//            
//            // Only draw if this matches our highlight state
//            if highlighted != isInHighlight {
//                lastPosition = position
//                lastEventType = event.event.type
//                continue
//            }
//            
//            // Draw line from last position
//            if let lastPos = lastPosition,
//               let lastType = lastEventType {
//                
//                let lineColor: Color
//                let lineWidth: CGFloat
//                let lineStyle: StrokeStyle
//                
//                if event.event.type == .leftMouseDragged || lastType == .leftMouseDragged {
//                    // Drag line
//                    lineColor = highlighted ? .purple : .purple.opacity(0.5)
//                    lineWidth = highlighted ? 3 : 2
//                    lineStyle = StrokeStyle(lineWidth: lineWidth)
//                } else if event.event.type == .mouseMoved || lastType == .mouseMoved {
//                    // Movement line
//                    lineColor = highlighted ? .blue : .blue.opacity(0.3)
//                    lineWidth = highlighted ? 2 : 1
//                    lineStyle = StrokeStyle(lineWidth: lineWidth, dash: highlighted ? [] : [5, 3])
//                } else {
//                    // Other connections
//                    lineColor = highlighted ? .gray : .gray.opacity(0.3)
//                    lineWidth = highlighted ? 1.5 : 1
//                    lineStyle = StrokeStyle(lineWidth: lineWidth, dash: [3, 3])
//                }
//                
//                context.stroke(
//                    Path { path in
//                        path.move(to: lastPos)
//                        path.addLine(to: position)
//                    },
//                    with: .color(lineColor),
//                    style: lineStyle
//                )
//            }
//            
//            lastPosition = position
//            lastEventType = event.event.type
//        }
//    }
//    
//    private func drawEventMarkers(context: GraphicsContext, scale: CGFloat, offset: CGPoint) {
//        // Only draw click events and key markers as points
//        for (index, event) in events.enumerated() {
//            // Adjust for multi-monitor offset and scale
//            let position = CGPoint(
//                x: (event.screenLocation.x + offset.x) * scale,
//                y: (event.screenLocation.y + offset.y) * scale
//            )
//            
//            let isHighlighted = highlightedIndices.contains(index)
//            let isSelected = selectedEventIndex == index
//            
//            // Only draw markers for significant events
//            switch event.event.type {
//            case .leftMouseDown, .leftMouseUp:
//                drawClickMarker(
//                    context: context,
//                    at: position,
//                    color: .blue,
//                    isHighlighted: isHighlighted,
//                    isSelected: isSelected,
//                    scale: scale
//                )
//            case .rightMouseDown, .rightMouseUp:
//                drawClickMarker(
//                    context: context,
//                    at: position,
//                    color: .orange,
//                    isHighlighted: isHighlighted,
//                    isSelected: isSelected,
//                    scale: scale
//                )
//            case .keyDown:
//                drawKeyMarker(
//                    context: context,
//                    at: position,
//                    isHighlighted: isHighlighted,
//                    isSelected: isSelected,
//                    scale: scale
//                )
//            case .scrollWheel:
//                drawScrollMarker(
//                    context: context,
//                    at: position,
//                    isHighlighted: isHighlighted,
//                    isSelected: isSelected,
//                    scale: scale
//                )
//            default:
//                break
//            }
//        }
//    }
//    
//    private func drawClickMarker(context: GraphicsContext, at position: CGPoint, color: Color, isHighlighted: Bool, isSelected: Bool, scale: CGFloat) {
//        // Adjust marker size based on scale
//        let baseRadius: CGFloat = isSelected ? 12 : (isHighlighted ? 9 : 7)
//        let radius = baseRadius * min(1.0, scale * 2) // Scale markers but cap size
//        
//        // Outer glow for selected items
//        if isSelected {
//            context.fill(
//                Path { path in
//                    path.addEllipse(in: CGRect(
//                        x: position.x - radius * 1.5,
//                        y: position.y - radius * 1.5,
//                        width: radius * 3,
//                        height: radius * 3
//                    ))
//                },
//                with: .color(color.opacity(0.2))
//            )
//        }
//        
//        // Main marker
//        context.fill(
//            Path { path in
//                path.addEllipse(in: CGRect(
//                    x: position.x - radius,
//                    y: position.y - radius,
//                    width: radius * 2,
//                    height: radius * 2
//                ))
//            },
//            with: .color(isSelected ? .accentColor : color.opacity(isHighlighted ? 1.0 : 0.6))
//        )
//        
//        // Inner white dot for contrast
//        let dotSize = radius * 0.3
//        context.fill(
//            Path { path in
//                path.addEllipse(in: CGRect(
//                    x: position.x - dotSize,
//                    y: position.y - dotSize,
//                    width: dotSize * 2,
//                    height: dotSize * 2
//                ))
//            },
//            with: .color(.white)
//        )
//    }
//    
//    private func drawKeyMarker(context: GraphicsContext, at position: CGPoint, isHighlighted: Bool, isSelected: Bool, scale: CGFloat) {
//        let baseSize: CGFloat = isSelected ? 16 : (isHighlighted ? 13 : 10)
//        let size = baseSize * min(1.0, scale * 2)
//        
//        context.fill(
//            Path { path in
//                path.addRoundedRect(
//                    in: CGRect(
//                        x: position.x - size/2,
//                        y: position.y - size/2,
//                        width: size,
//                        height: size
//                    ),
//                    cornerSize: CGSize(width: 2, height: 2)
//                )
//            },
//            with: .color(isSelected ? .accentColor : Color.green.opacity(isHighlighted ? 1.0 : 0.6))
//        )
//    }
//    
//    private func drawScrollMarker(context: GraphicsContext, at position: CGPoint, isHighlighted: Bool, isSelected: Bool, scale: CGFloat) {
//        let baseSize: CGFloat = isSelected ? 16 : (isHighlighted ? 13 : 10)
//        let size = baseSize * min(1.0, scale * 2)
//        
//        // Draw a circular background
//        context.fill(
//            Path { path in
//                path.addEllipse(in: CGRect(
//                    x: position.x - size/2,
//                    y: position.y - size/2,
//                    width: size,
//                    height: size
//                ))
//            },
//            with: .color(Color.yellow.opacity(isHighlighted ? 0.8 : 0.5))
//        )
//        
//        // Draw scroll arrows
//        context.draw(
//            Text("⇕")
//                .font(.system(size: size * 0.6))
//                .foregroundColor(.white),
//            at: position
//        )
//    }
//}
//
//// Screen configuration structures
//struct ScreensConfiguration {
//    let screens: [ScreenInfo]
//    let totalSize: CGSize
//    let offset: CGPoint
//}
//
//struct ScreenInfo {
//    let frame: CGRect
//    let isMain: Bool
//}
//
//// Desktop Placeholder View for each monitor
//struct DesktopPlaceholder: View {
//    let frame: CGRect
//    let isMain: Bool
//    let monitorIndex: Int
//    
//    var body: some View {
//        ZStack {
//            // Background gradient
//            LinearGradient(
//                colors: isMain ? [
//                    Color(red: 0.15, green: 0.25, blue: 0.45),
//                    Color(red: 0.1, green: 0.15, blue: 0.35)
//                ] : [
//                    Color(red: 0.2, green: 0.2, blue: 0.3),
//                    Color(red: 0.15, green: 0.15, blue: 0.25)
//                ],
//                startPoint: .top,
//                endPoint: .bottom
//            )
//            
//            // Grid overlay
//            Canvas { context, size in
//                let gridSpacing: CGFloat = 50 * (frame.width / 1000) // Adjust grid based on monitor size
//                
//                // Vertical lines
//                for x in stride(from: 0, through: size.width, by: gridSpacing) {
//                    context.stroke(
//                        Path { path in
//                            path.move(to: CGPoint(x: x, y: 0))
//                            path.addLine(to: CGPoint(x: x, y: size.height))
//                        },
//                        with: .color(.white.opacity(0.03)),
//                        lineWidth: 0.5
//                    )
//                }
//                
//                // Horizontal lines
//                for y in stride(from: 0, through: size.height, by: gridSpacing) {
//                    context.stroke(
//                        Path { path in
//                            path.move(to: CGPoint(x: 0, y: y))
//                            path.addLine(to: CGPoint(x: size.width, y: y))
//                        },
//                        with: .color(.white.opacity(0.03)),
//                        lineWidth: 0.5
//                    )
//                }
//                
//                // Draw monitor border
//                context.stroke(
//                    Path { path in
//                        path.addRect(CGRect(origin: .zero, size: size))
//                    },
//                    with: .color(isMain ? .accentColor.opacity(0.3) : .white.opacity(0.2)),
//                    lineWidth: isMain ? 2 : 1
//                )
//            }
//            
//            // Monitor label
//            VStack {
//                HStack {
//                    Text("Display \(monitorIndex)")
//                        .font(.caption2)
//                        .foregroundColor(.white.opacity(0.5))
//                        .padding(4)
//                        .background(Color.black.opacity(0.3))
//                        .clipShape(RoundedRectangle(cornerRadius: 4))
//                        .padding(8)
//                    
//                    if isMain {
//                        Text("Main")
//                            .font(.caption2)
//                            .foregroundColor(.accentColor)
//                            .padding(4)
//                            .background(Color.black.opacity(0.3))
//                            .clipShape(RoundedRectangle(cornerRadius: 4))
//                            .padding(.trailing, 8)
//                    }
//                    
//                    Spacer()
//                }
//                Spacer()
//            }
//            
//            // Fake dock (only on main display)
//            if isMain {
//                VStack {
//                    Spacer()
//                    Rectangle()
//                        .fill(Color.black.opacity(0.3))
//                        .frame(height: frame.height * 0.05)
//                        .blur(radius: 1)
//                }
//            }
//            
//            // Menu bar at top
//            VStack {
//                Rectangle()
//                    .fill(Color.black.opacity(0.5))
//                    .frame(height: min(22, frame.height * 0.02))
//                Spacer()
//            }
//        }
//        .frame(width: frame.width, height: frame.height)
//        .position(x: frame.midX, y: frame.midY)
//    }
//}
//
//// Save Dialog Sheet
//struct SaveSequenceSheet: View {
//    @Binding var sequenceName: String
//    @Binding var isPresented: Bool
//    let onSave: (String, Int, Double) -> Void
//    
//    @State private var repeatCount: Int = 1
//    @State private var playbackSpeed: Double = 1.0
//    @State private var indefiniteRepeat: Bool = false
//    
//    var body: some View {
//        VStack(spacing: 20) {
//            Text("Save Sequence as Macro")
//                .font(.title2)
//                .fontWeight(.semibold)
//            
//            Divider()
//            
//            VStack(alignment: .leading, spacing: 16) {
//                // Name Field
//                HStack {
//                    Text("Name:")
//                        .frame(width: 100, alignment: .trailing)
//                    TextField("Macro Name", text: $sequenceName)
//                        .textFieldStyle(.roundedBorder)
//                }
//                
//                // Repeat Count
//                HStack {
//                    Text("Repeat:")
//                        .frame(width: 100, alignment: .trailing)
//                    
//                    if !indefiniteRepeat {
//                        Stepper(value: $repeatCount, in: 1...999) {
//                            Text("\(repeatCount) time\(repeatCount == 1 ? "" : "s")")
//                        }
//                    } else {
//                        Text("Indefinitely")
//                            .foregroundColor(.secondary)
//                    }
//                    
//                    Spacer()
//                    
//                    Toggle("Indefinite", isOn: $indefiniteRepeat)
//                        .toggleStyle(.checkbox)
//                }
//                
//                // Playback Speed
//                HStack {
//                    Text("Speed:")
//                        .frame(width: 100, alignment: .trailing)
//                    Text("\(playbackSpeed, specifier: "%.1f")x")
//                        .frame(width: 50, alignment: .trailing)
//                    Slider(value: $playbackSpeed, in: 0.1...5.0, step: 0.1)
//                }
//            }
//            .padding()
//            .background(Color.gray.opacity(0.05))
//            .clipShape(RoundedRectangle(cornerRadius: 8))
//            
//            Spacer()
//            
//            // Buttons
//            HStack {
//                Button("Cancel") {
//                    isPresented = false
//                }
//                .buttonStyle(.bordered)
//                
//                Spacer()
//                
//                Button("Save") {
//                    let finalRepeatCount = indefiniteRepeat ? -1 : repeatCount
//                    onSave(sequenceName, finalRepeatCount, playbackSpeed)
//                    isPresented = false
//                }
//                .buttonStyle(.borderedProminent)
//                .disabled(sequenceName.isEmpty)
//            }
//        }
//        .padding()
//        .frame(width: 450, height: 300)
//    }
//}
//
//// Event Timeline Row (simplified version for expanded view)
//struct EventTimelineRow: View {
//    let event: InputListener.RecordedEvent
//    let index: Int
//    let isSelected: Bool
//    
//    var body: some View {
//        HStack {
//            // Event icon
//            Image(systemName: event.event.type.symbolName)
//                .foregroundColor(Color(event.event.type.color))
//                .frame(width: 20)
//            
//            // Event description
//            VStack(alignment: .leading, spacing: 2) {
//                Text(event.event.type.label)
//                    .font(.caption)
//                    .fontWeight(isSelected ? .semibold : .regular)
//                
//                if event.event.type == .keyDown || event.event.type == .keyUp,
//                   let chars = event.event.characters {
//                    Text("Key: \(chars)")
//                        .font(.caption2)
//                        .foregroundColor(.secondary)
//                } else if [.leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .mouseMoved, .leftMouseDragged].contains(event.event.type) {
//                    Text("Pos: (\(Int(event.screenLocation.x)), \(Int(event.screenLocation.y)))")
//                        .font(.caption2)
//                        .foregroundColor(.secondary)
//                } else if event.event.type == .scrollWheel {
//                    Text("Scroll: Δx:\(Int(event.event.scrollingDeltaX)) Δy:\(Int(event.event.scrollingDeltaY))")
//                        .font(.caption2)
//                        .foregroundColor(.secondary)
//                }
//            }
//            
//            Spacer()
//            
//            // Timestamp
//            Text("\(String(format: "%.2f", event.timestamp))s")
//                .font(.caption2)
//                .foregroundColor(.secondary)
//                .monospacedDigit()
//        }
//        .padding(.horizontal, 8)
//        .padding(.vertical, 4)
//        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
//        .clipShape(RoundedRectangle(cornerRadius: 4))
//    }
//}
//
//// NSEvent Extensions
//extension NSEvent.EventType {
//    var color: NSColor {
//        switch self {
//        case .keyDown: return .systemGreen
//        case .keyUp: return .systemRed
//        case .leftMouseDown: return .systemBlue
//        case .leftMouseUp: return .systemTeal
//        case .rightMouseDown: return .systemOrange
//        case .rightMouseUp: return .systemPink
//        case .mouseMoved: return .systemGray
//        case .leftMouseDragged: return .systemPurple
//        case .swipe: return .systemBrown
//        case .scrollWheel: return .systemYellow
//        default: return .black
//        }
//    }
//
//    var label: String {
//        switch self {
//        case .keyDown: return "Key Down"
//        case .keyUp: return "Key Up"
//        case .leftMouseDown: return "Left Click Down"
//        case .leftMouseUp: return "Left Click Up"
//        case .rightMouseDown: return "Right Click Down"
//        case .rightMouseUp: return "Right Click Up"
//        case .mouseMoved: return "Mouse Move"
//        case .leftMouseDragged: return "Left Drag"
//        case .swipe: return "Swipe"
//        case .scrollWheel: return "Scroll"
//        default: return "Other"
//        }
//    }
//    
//    var symbolName: String {
//        switch self {
//        case .keyDown, .keyUp:
//            return "keyboard"
//        case .leftMouseDown:
//            return "rectangle.leftthird.inset.filled"
//        case .leftMouseUp:
//            return "rectangle.leftthird.inset"
//        case .rightMouseDown:
//            return "rectangle.rightthird.inset.filled"
//        case .rightMouseUp:
//            return "rectangle.rightthird.inset"
//        case .mouseMoved:
//            return "arrow.up.left.and.arrow.down.right"
//        case .leftMouseDragged:
//            return "hand.draw"
//        case .swipe:
//            return "hand.point.left.fill"
//        case .scrollWheel:
//            return "arrow.up.and.down.circle"
//        default:
//            return "questionmark"
//        }
//    }
//}
