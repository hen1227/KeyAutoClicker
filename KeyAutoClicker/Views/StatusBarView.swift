//
//  StatusBarView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct StatusBarView: View {
    @EnvironmentObject var appState: AppStateViewModel
    
    var body: some View {
        VStack(spacing: 12) {
            Text("KeyAutoClicker")
                .font(.headline)
                .padding(.top, 8)
            
            Divider()
            
            if appState.macros.isEmpty {
                Text("No macros configured")
                    .foregroundColor(.secondary)
                    .padding()
            } else {
                ForEach(appState.macros.prefix(5)) { macro in
                    Button(action: {
                        appState.executeMacro(macro)
                    }) {
                        HStack {
                            Image(systemName: macro.action.base.icon)
                                .foregroundColor(.accentColor)
                            
                            Text(macro.name)
                            
                            Spacer()
                            
                            if appState.activeStatus[macro.id.uuidString] == true {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            
            Divider()
            
            HStack {
                Button(action: {
                    NSApp.activate(ignoringOtherApps: true)
                    if let window = NSApplication.shared.windows.first {
                        window.makeKeyAndOrderFront(nil)
                    }
                }) {
                    Text("Show Window")
                    //                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                
                Button(action: {
                    appState.stopAllActivities()
                }) {
                    Text("Stop All")
                    //                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                
                Button(action: {
                    appState.quitKeyAutoClicker()
                }) {
                    Text("Quit")
                    //                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            
            Spacer()
        }
        .padding()
        .frame(width: 300)
    }
}
