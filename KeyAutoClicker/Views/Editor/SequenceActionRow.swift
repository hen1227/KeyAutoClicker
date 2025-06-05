//
//  SequenceActionRow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


//
//  SequenceActionRow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

struct SequenceActionRow: View {
    let action: TimedInputAction

    var body: some View {
        HStack {
            Image(systemName: action.action.base.icon)
                .foregroundColor(.accentColor)

            VStack(alignment: .leading) {
                Text("\(String(format: "%.2f", action.timestamp))s")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(action.action.base.name)
                    .font(.body)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}
