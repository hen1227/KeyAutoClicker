//
//  TextInputEditorView.swift
//  KeyAutoClicker
//

import SwiftUI

struct TextInputEditorView: View {
    @ObservedObject var viewModel: MacroEditorViewModel
    @Environment(\.macroAccent) private var accent

    private var action: TextInputAction? {
        viewModel.textInputAction
    }

    private var text: String {
        action?.text ?? ""
    }

    private var isUnconfigured: Bool {
        text.isEmpty
    }

    private var textBinding: Binding<String> {
        Binding(
            get: { self.action?.text ?? "" },
            set: { viewModel.updateTextInputText($0) }
        )
    }

    private var perCharacterDelayMillisecondsBinding: Binding<Double> {
        Binding(
            get: { (self.action?.perCharacterDelay ?? 0) * 1000 },
            set: { viewModel.updateTextInputPerCharacterDelay($0 / 1000) }
        )
    }

    var body: some View {
        MacroEditorSection("Text") {
            VStack(alignment: .leading, spacing: 12) {
                textEditor
                statusLine
                Divider()
                timingRow
            }
        }
    }

    private var textEditor: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isUnconfigured ? Color.orange.opacity(0.06) : accent.opacity(0.06))
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isUnconfigured ? Color.orange.opacity(0.6) : accent.opacity(0.45),
                        style: StrokeStyle(lineWidth: 1.25, dash: isUnconfigured ? [5, 4] : []))

            TextEditor(text: textBinding)
                .font(.system(size: 14, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(10)
                .accessibilityIdentifier("Text Input Field")

            if isUnconfigured {
                Text("Type the text this macro should send each time it runs…")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.top, 16)
                    .allowsHitTesting(false)
            }
        }
        .frame(minHeight: 100, idealHeight: 120, maxHeight: 200)
    }

    @ViewBuilder
    private var statusLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: isUnconfigured ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(isUnconfigured ? Color.orange : Color.green)
            Text(statusText)
                .font(.caption)
                .foregroundStyle(isUnconfigured ? Color.primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var statusText: String {
        if isUnconfigured {
            return String(localized: "No text entered — this macro will run but won't type anything.", comment: "Text input macro status when no text is configured.")
        }
        let count = text.count
        if count == 1 {
            return String(localized: "Will type 1 character each time it runs.", comment: "Text input macro status for exactly one character.")
        }
        return String(localized: "Will type \(count) characters each time it runs.", comment: "Text input macro status for a character count other than one.")
    }

    private var timingRow: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Per-character delay")
                    .font(.callout)
                Text("Some apps drop or reorder text when typed too fast.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Slider(value: perCharacterDelayMillisecondsBinding, in: 0...100, step: 1)
                    .frame(width: 160)
                Text("\(Int((action?.perCharacterDelay ?? 0) * 1000)) ms")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 56, alignment: .trailing)
            }
        }
    }
}
