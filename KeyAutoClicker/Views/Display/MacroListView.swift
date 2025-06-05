//
//  MacroListView.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/19/25.
//

import SwiftUI

struct MacroListView: View {
    @EnvironmentObject private var appState: AppStateViewModel
    @State private var selectedMacroID: UUID?
    
    var body: some View {
        VStack {
            HStack {
                Image("Icon")
                    .resizable(resizingMode: .stretch)
                    .frame(maxWidth: 44, maxHeight: 44)
                Text("KeyAutoClicker")
                    .font(.title)
                    .fontWeight(.bold)
                
                Spacer()
                
                Menu {
                    Button(action: {
                        let newMacro = Macro(action: AnyMacroAction(MouseClickAction()))
                        appState.macros.append(newMacro)
                        selectedMacroID = newMacro.id
                    }) {
                        Label("Add Autoclicker", systemImage: "cursorarrow.click")
                    }
                    
                    Button(action: {
                        let newMacro = Macro(action: AnyMacroAction(KeyPressAction()))
                        appState.macros.append(newMacro)
                        selectedMacroID = newMacro.id
                    }) {
                        Label("Add Auto-Key Presser", systemImage: "keyboard")
                    }
                } label: {
                    Label("Add Macro", systemImage: "plus")
                }
                
                .buttonStyle(.borderless)
                .frame(maxWidth: 250, alignment: .trailing)
                
                Button(action: {
                    AppStateViewModel.shared.openSetingsWindow()
                }) {
                    Label("Settings", systemImage: "gear")
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal)
            List {
                ForEach(appState.macros) { macro in
                    if let index = appState.macros.firstIndex(where: { $0.id == macro.id }) {
                        MacroRowView(macro: $appState.macros[index], isActive: appState.activeStatus[macro.id.uuidString] == true)
                            .onTapGesture {
                                selectedMacroID = macro.id
                            }
                            .contextMenu {
                                Button(action: {
                                    appState.executeMacro(macro)
                                }) {
                                    Label("Run Now", systemImage: "play.fill")
                                }
                                
                                Button(action: {
                                    if let index = appState.macros.firstIndex(of: macro) {
                                        appState.macros[index].isEnabled.toggle()
                                        appState.setupShortcuts()
                                    }
                                }) {
                                    Label(macro.isEnabled ? "Disable" : "Enable",
                                          systemImage: macro.isEnabled ? "pause.fill" : "play.fill")
                                }
                                
                                Divider()
                                
                                Button(role: .destructive, action: {
                                    if let index = appState.macros.firstIndex(of: macro) {
                                        appState.macros.remove(at: index)
                                    }
                                }) {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowSeparator(.hidden)
                    }
                }
                .onMove(perform: moveMacros)
                .onDelete(perform: deleteMacros)
            }

            
            HStack {
                Button(action: {
                    appState.stopAllActivities()
                }) {
                    Label("Stop All", systemImage: "stop.fill")
                }
                .disabled(!appState.activeStatus.values.contains(true))
                
                Spacer()
                
                Button(action: {
                    appState.exportMacros()
                }) {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
            }
            .padding()
        }
        .frame(minWidth: 600)
        .sheet(isPresented: Binding(
            get: { selectedMacroID != nil },
            set: { isPresented in
                if !isPresented {
                    selectedMacroID = nil
                }
            }
        )) {
            if let id = selectedMacroID,
               let index = appState.macros.firstIndex(where: { $0.id == id }) {
                MacroEditorView(macro: $appState.macros[index], isNew: false, onComplete: {
                    appState.setupShortcuts()
                })
                .environmentObject(appState)
            }
        }
    }
    
    func moveMacros(from source: IndexSet, to destination: Int) {
        appState.macros.move(fromOffsets: source, toOffset: destination)
        appState.saveMacros()
    }
    
    func deleteMacros(at offsets: IndexSet) {
        appState.macros.remove(atOffsets: offsets)
        appState.setupShortcuts()
    }
}
