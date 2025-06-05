//
//  ContentView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var appState: AppStateViewModel
    @State private var selectedTab = 0
    @State private var isTargeted = false
    
    var body: some View {
                TabView(selection: $selectedTab) {
                    MacroListView()
                        .tabItem {
                            Label("Macros", systemImage: "list.bullet")
                        }
                        .tag(0)
                    
                    SequenceRecorderView()
                        .tabItem {
                            Label("Recorder", systemImage: "record.circle")
                        }
                        .tag(1)
                    
//                    ActivityMonitorView()
//                        .tabItem {
//                            Label("Activity", systemImage: "chart.line.uptrend.xyaxis")
//                        }
//                        .tag(2)
                }
        //        .padding()
//        MacroListView()
            .padding(.top, 8)
            .onDrop(of: [UTType.fileURL], isTargeted: $isTargeted) { providers in
                for provider in providers {
                    provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                        guard let data = item as? Data,
                              let url = URL(dataRepresentation: data, relativeTo: nil)
                        else { return }

                        DispatchQueue.main.async {
                            if url.pathExtension.lowercased() == "json" {
                                appState.importFromFileURL(url)
                            }
                        }
                    }
                }
                return true
            }
            .background(isTargeted ? Color.accentColor.opacity(0.15) : Color.clear)
    }
}
