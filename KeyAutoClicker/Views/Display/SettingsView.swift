//
//  SettingsView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("startWithSystem") private var startWithSystem = false
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("soundVolume") private var soundVolume = 0.5
    @EnvironmentObject private var appState: AppStateViewModel
    
    var body: some View {
        Form {
            Section(header: Text("Application")) {
                Toggle("Start with System", isOn: $startWithSystem)
                Toggle("Show in Menu Bar", isOn: $showInMenuBar)
                
                VStack(alignment: .leading) {
                    Text("Sound Volume")
                    HStack {
                        Image(systemName: "speaker.fill")
                        Slider(value: $soundVolume)
                        Image(systemName: "speaker.wave.3.fill")
                    }
                }
                .padding(.vertical, 4)
            }
            
            Section(header: Text("Keyboard & Mouse")) {
                Text("This app requires accessibility permissions to control your keyboard and mouse.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button("Open Accessibility Settings") {
                    let prefURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                    NSWorkspace.shared.open(prefURL)
                }
            }
            
            Section(header: Text("Actions")) {
                Button("Stop All Activities") {
                    appState.stopAllActivities()
                }
                .foregroundColor(.red)
                
                Button("Save All Macros") {
                    appState.saveMacros()
                }
            }
            
            Section(header: Text("About")) {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Created by")
                    Spacer()
                    Text("Henry Abrahamsen")
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
        .frame(minWidth: 350, minHeight: 400)
    }
}
