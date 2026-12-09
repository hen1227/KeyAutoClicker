//
//  KeySequenceEditorView.swift
//  KeyAutoClicker
//

import SwiftUI

struct KeySequenceEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel
    @Environment(\.macroAccent) private var accent

    private var action: SequenceAction? { viewModel.sequenceAction }
    private var steps: [SequenceStep] { viewModel.orderedSequenceSteps }

    var body: some View {
        VStack(spacing: 10) {
            MacroEditorSection("Key Sequence") {
                VStack(alignment: .leading, spacing: 10) {
                    toolbar

                    if steps.isEmpty {
                        emptyState
                    } else {
                        SequenceTimelineView(steps: steps, accent: accent)
                            .frame(height: timelineHeight)
                            .accessibilityIdentifier("Sequence Timeline")

                        VStack(spacing: 6) {
                            ForEach(steps) { step in
                                stepRow(step)
                            }
                        }
                    }

                    statusLine
                }
            }

            playbackTimingSection
        }
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            Button {
                if viewModel.sequenceRecorderMode == .continuous {
                    viewModel.stopSequenceRecording()
                } else {
                    viewModel.startSequenceRecording()
                }
            } label: {
                Label(
                    viewModel.sequenceRecorderMode == .continuous
                        ? String(localized: "Stop")
                        : String(localized: "Record"),
                    systemImage: viewModel.sequenceRecorderMode == .continuous ? "stop.fill" : "record.circle"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(viewModel.sequenceRecorderMode == .continuous ? .red : accent)
            .disabled(viewModel.sequenceRecorderMode == .singleCapture)
            .accessibilityIdentifier("Record Sequence")

            Button {
                viewModel.addSequenceKey()
            } label: {
                Label("Add Key", systemImage: "plus")
            }
            .disabled(viewModel.sequenceRecorderMode != .idle)
            .accessibilityIdentifier("Add Sequence Key")

            Button {
                Task { await viewModel.toggleSequencePreview() }
            } label: {
                Label(
                    viewModel.isPreviewingSequence
                        ? String(localized: "Stop Preview")
                        : String(localized: "Preview Once"),
                    systemImage: viewModel.isPreviewingSequence ? "stop.fill" : "play.fill"
                )
            }
            .disabled((!viewModel.macro.isValid && !viewModel.isPreviewingSequence) || viewModel.sequenceRecorderMode != .idle)
            .accessibilityIdentifier("Preview Sequence")

            Spacer()

            Button(role: .destructive) {
                viewModel.clearSequenceSteps()
            } label: {
                Label("Clear", systemImage: "trash")
            }
            .disabled(steps.isEmpty || viewModel.sequenceRecorderMode != .idle)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "keyboard.badge.ellipsis")
                .font(.system(size: 28))
                .foregroundStyle(accent)
            Text("Record a performance or add one key at a time.")
                .font(.callout.weight(.medium))
            Text("Mouse input is ignored. Different keys may overlap, and every chord can be adjusted afterward.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(accent.opacity(0.06))
        )
    }

    private func stepRow(_ step: SequenceStep) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.tertiary)
                .help(String(localized: "Drag to reorder", comment: "Help text for a draggable sequence step."))

            Button {
                viewModel.replaceSequenceKey(stepID: step.id)
            } label: {
                Text(step.shortcut?.displayString ?? String(localized: "Choose Key"))
                    .font(.system(.body, design: .monospaced).weight(.semibold))
                    .frame(minWidth: 88)
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.sequenceRecorderMode != .idle)
            .help(String(localized: "Record a replacement key and modifiers", comment: "Help text for replacing a sequence key."))

            VStack(alignment: .leading, spacing: 2) {
                Text("Start at")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                UnitTextField(
                    text: numberBinding(
                        get: { step.startOffsetMilliseconds },
                        set: { viewModel.updateSequenceStepStart(id: step.id, milliseconds: $0) }
                    ),
                    unit: String(localized: "ms", comment: "Milliseconds abbreviation."),
                    width: 64
                )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Hold for")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                UnitTextField(
                    text: numberBinding(
                        get: { step.holdDurationMilliseconds },
                        set: { viewModel.updateSequenceStepHold(id: step.id, milliseconds: $0) }
                    ),
                    unit: String(localized: "ms", comment: "Milliseconds abbreviation."),
                    width: 64
                )
            }

            Text(relationText(for: step))
                .font(.caption2)
                .foregroundStyle(relationColor(for: step))
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(role: .destructive) {
                viewModel.deleteSequenceStep(id: step.id)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help(String(localized: "Delete sequence key", comment: "Help text for deleting a sequence step."))
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color(NSColor.controlBackgroundColor).opacity(0.8))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(accent.opacity(0.16), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .draggable(step.id.uuidString)
        .dropDestination(for: String.self) { items, _ in
            guard let rawID = items.first,
                  let draggedID = UUID(uuidString: rawID) else { return false }
            viewModel.moveSequenceStep(draggedID, before: step.id)
            return true
        }
    }

    private var statusLine: some View {
        HStack(spacing: 6) {
            Image(systemName: statusIcon)
                .foregroundStyle(statusColor)
            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            if let action, !action.steps.isEmpty {
                Text("\(action.steps.count) keys • \(LocalizedFormat.decimal(action.totalDurationMilliseconds, maxFractionDigits: 0)) ms")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var playbackTimingSection: some View {
        MacroEditorSection("Sequence Timing") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Initial delay")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        UnitTextField(
                            text: numberBinding(
                                get: { viewModel.macro.delay },
                                set: viewModel.updateSequenceInitialDelay
                            ),
                            unit: String(localized: "ms", comment: "Milliseconds abbreviation."),
                            width: 72
                        )
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Pause between runs")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        UnitTextField(
                            text: numberBinding(
                                get: { action?.repeatPauseMilliseconds ?? SequenceAction.defaultRepeatPauseMilliseconds },
                                set: viewModel.updateSequenceRepeatPause
                            ),
                            unit: String(localized: "ms", comment: "Milliseconds abbreviation."),
                            width: 72
                        )
                    }
                    Spacer()
                }

                Toggle("Randomize timeline intervals", isOn: $viewModel.macro.randomDelay)
                    .toggleStyle(.switch)
                    .controlSize(.small)

                if viewModel.macro.randomDelay {
                    HStack {
                        Text("\(LocalizedFormat.decimal(viewModel.macro.randomDelayRange.lowerBound, minFractionDigits: 2, maxFractionDigits: 2))×")
                            .font(.caption.monospacedDigit())
                        RangeSlider(range: $viewModel.macro.randomDelayRange, bounds: 0.5...2.0)
                            .frame(height: 26)
                        Text("\(LocalizedFormat.decimal(viewModel.macro.randomDelayRange.upperBound, minFractionDigits: 2, maxFractionDigits: 2))×")
                            .font(.caption.monospacedDigit())
                    }
                    .foregroundStyle(.secondary)
                    Text("Randomization changes every positive interval while preserving event order and overlaps.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityIdentifier("Sequence Timing Section")
    }

    private func numberBinding(get: @escaping () -> Double, set: @escaping (Double) -> Void) -> Binding<String> {
        Binding(
            get: { LocalizedFormat.decimal(get(), maxFractionDigits: 0) },
            set: { value in
                if let parsed = LocalizedFormat.double(from: value) {
                    set(parsed)
                }
            }
        )
    }

    private func relationText(for step: SequenceStep) -> String {
        guard let index = steps.firstIndex(where: { $0.id == step.id }), index > 0 else {
            return String(localized: "Starts sequence", comment: "Timeline relation for the first sequence step.")
        }
        let previous = steps[index - 1]
        let gap = step.startOffsetMilliseconds - previous.endOffsetMilliseconds
        if gap < 0 {
            return String(
                localized: "\(LocalizedFormat.decimal(abs(gap), maxFractionDigits: 0)) ms overlap",
                comment: "Timeline relation when two key steps overlap."
            )
        }
        return String(
            localized: "\(LocalizedFormat.decimal(gap, maxFractionDigits: 0)) ms gap",
            comment: "Timeline relation between two key steps."
        )
    }

    private func relationColor(for step: SequenceStep) -> Color {
        guard let index = steps.firstIndex(where: { $0.id == step.id }), index > 0 else { return .secondary }
        return step.startOffsetMilliseconds < steps[index - 1].endOffsetMilliseconds ? accent : .secondary
    }

    private var statusText: String {
        switch viewModel.sequenceRecorderMode {
        case .continuous:
            return String(localized: "Recording… \(viewModel.recordedSequenceSteps.count) completed keys. Click Stop when finished.")
        case .singleCapture:
            return String(localized: "Press and release one key with any modifiers…")
        case .idle:
            if action?.isValid == true {
                return String(localized: "Sequence is ready to preview or save.")
            }
            return String(localized: "Add at least one configured key with valid timing.")
        }
    }

    private var statusIcon: String {
        switch viewModel.sequenceRecorderMode {
        case .continuous, .singleCapture: return "dot.radiowaves.left.and.right"
        case .idle: return action?.isValid == true ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
        }
    }

    private var statusColor: Color {
        switch viewModel.sequenceRecorderMode {
        case .continuous, .singleCapture: return accent
        case .idle: return action?.isValid == true ? .green : .orange
        }
    }

    private var timelineHeight: CGFloat {
        CGFloat(max(1, SequenceTimelineView.laneCount(for: steps))) * 30 + 20
    }
}

private struct SequenceTimelineView: View {
    let steps: [SequenceStep]
    let accent: Color

    struct PositionedStep: Identifiable {
        let step: SequenceStep
        let lane: Int
        var id: UUID { step.id }
    }

    var body: some View {
        GeometryReader { proxy in
            let duration = max(1, steps.map(\.endOffsetMilliseconds).max() ?? 1)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(0.035))

                ForEach(Self.positionedSteps(for: steps)) { item in
                    let availableWidth = max(1, proxy.size.width - 16)
                    let x = 8 + availableWidth * item.step.startOffsetMilliseconds / duration
                    let proportionalWidth = availableWidth * item.step.holdDurationMilliseconds / duration
                    Text(item.step.shortcut?.displayString ?? "?")
                        .font(.caption2.monospaced().weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .frame(width: max(28, proportionalWidth), height: 22, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(accent.opacity(0.75))
                        )
                        .foregroundStyle(.white)
                        .offset(x: min(x, max(8, proxy.size.width - 36)), y: CGFloat(item.lane) * 30 + 9)
                }
            }
        }
    }

    static func laneCount(for steps: [SequenceStep]) -> Int {
        let positions = positionedSteps(for: steps)
        return (positions.map(\.lane).max() ?? 0) + 1
    }

    static func positionedSteps(for steps: [SequenceStep]) -> [PositionedStep] {
        var laneEnds: [Double] = []
        return steps.map { step in
            let lane: Int
            if let reusable = laneEnds.firstIndex(where: { $0 <= step.startOffsetMilliseconds }) {
                lane = reusable
                laneEnds[reusable] = step.endOffsetMilliseconds
            } else {
                lane = laneEnds.count
                laneEnds.append(step.endOffsetMilliseconds)
            }
            return PositionedStep(step: step, lane: lane)
        }
    }
}
