import SwiftUI

struct StatusBarView: View {
    @StateObject var viewModel: StatusBarViewModel
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("KeyAutoClicker")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Primary Actions (Stop All)
            HStack(spacing: 12) {                
                Button(action: {
                    viewModel.stopAllActivities()
                }) {
                    Label("Stop All", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity)
                }
                .controlSize(.regular)
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Macros List
            if viewModel.macros.isEmpty {
                Text("No macros configured")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(20)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.macros) { macro in
                            MacroStatusRow(
                                macro: macro,
                                isActive: viewModel.isActive(macro),
                                action: { viewModel.executeMacro(macro) }
                            )
                            Divider() 
                        }
                    }
                }
                .frame(maxHeight: 250)
            }
            
            Divider()
            
            // Secondary Actions (Window/Quit)
            HStack {
                Button("Open Main Window") {
                    viewModel.showWindow()
                }
                .buttonStyle(.link)
                .controlSize(.small)
                
                Spacer()
                
                Button("Quit") {
                    viewModel.quit()
                }
                .buttonStyle(.link)
                .controlSize(.small)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: 320)
        .background(Color(NSColor.windowBackgroundColor))
    }
}
