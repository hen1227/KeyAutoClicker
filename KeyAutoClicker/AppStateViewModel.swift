import SwiftUI
import Combine

class AppStateViewModel: ObservableObject {
    static let shared = AppStateViewModel()
    
    @Published var macros: [Macro] = []
    @Published var activeStatus: [String: Bool] = [:]
    
    @Published var hasAccessibilityPermission: Bool = AXIsProcessTrusted()
    
    let inputListener = InputListener()
    
    private var settingsWindow: NSWindow?

    
    private init() {
        loadMacros()
        setupShortcuts()
    }
    
    
    func setupShortcuts() {
        saveMacros()
        
        inputListener.clear()
                
        for macro in macros where macro.isEnabled {
            let shortcut = macro.keyShortcut.asKeyShortcut
            if !shortcut.isNever {
                inputListener.register(shortcut: shortcut) {
                    self.executeMacro(macro)
                }
            }
        }
        
        inputListener.start()
    }
    
    func stopAllActivities() {
        // Stop all currently running macros
        for key in activeStatus.keys {
            activeStatus[key] = false
        }
        print("Stopping all activities")
    }
}

// MARK: Data import/export
extension AppStateViewModel {
    
    private var macrosFileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KeyAutoClicker", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("macros.json")
    }
    
    func saveMacros() {
        do {
            let data = try JSONEncoder().encode(macros)
            try data.write(to: macrosFileURL)
            print("✅ Saved macros to: \(macrosFileURL.lastPathComponent)")
        } catch {
            print("❌ Failed to save macros:", error)
        }
    }
    
    func loadMacros() {
        do {
            let data = try Data(contentsOf: macrosFileURL)
            macros = try JSONDecoder().decode([Macro].self, from: data)
            print("✅ Loaded macros from: \(macrosFileURL.lastPathComponent)")
        } catch {
            print("❌ Failed to load macros:", error)
            macros = []
            saveMacros()
        }
    }
    
    func importFromFileURL(_ url: URL) {
        do {
            let data = try Data(contentsOf: url)
            if let macro = try? JSONDecoder().decode(Macro.self, from: data) {
                macros.append(macro)
                print("✅ Imported single macro from: \(url.lastPathComponent)")
            } else {
                let macroList = try JSONDecoder().decode([Macro].self, from: data)
                macros.append(contentsOf: macroList)
                print("✅ Imported multiple macros from: \(url.lastPathComponent)")
            }
            saveMacros()
        } catch {
            print("❌ Failed to import macros from \(url.lastPathComponent):", error)
        }
    }
    
    func openMacroImportPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]
        panel.message = "Choose macro file(s) to import"

        if panel.runModal() == .OK {
            for url in panel.urls {
                importFromFileURL(url)
            }
        }
    }
    
    func exportMacros() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "ExportedMacros.json"
        panel.message = "Export all macros as a JSON file"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try JSONEncoder().encode(macros)
                try data.write(to: url)
                print("✅ Exported macros to: \(url.lastPathComponent)")
            } catch {
                print("❌ Failed to export macros:", error)
            }
        }
    }
    
    func exportMacro(_ macro: Macro) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(macro.name).json"
        panel.message = "Export this macro as a JSON file"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try JSONEncoder().encode(macro)
                try data.write(to: url)
                print("✅ Exported macro to: \(url.lastPathComponent)")
            } catch {
                print("❌ Failed to export macro:", error)
            }
        }
    }
    
    func openSingleMacroImportPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]
        panel.message = "Choose a macro file to import"

        if panel.runModal() == .OK, let url = panel.url {
            importFromFileURL(url)
        }
    }
    
    func exportMacroToTempFile(_ macro: Macro) -> URL {
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("\(macro.name).json")
        
        do {
            let data = try JSONEncoder().encode(macro)
            try data.write(to: fileURL)
            return fileURL
        } catch {
            print("❌ Failed to export macro to temp:", error)
            return tempDir // fallback, won’t work as intended
        }
    }
}

// MARK: Window Controls
extension AppStateViewModel {

    func quitKeyAutoClicker() {
        stopAllActivities()
        NSApp.terminate(nil)
    }

    func openSetingsWindow() {
        // Reuse the window if it exists
        if let existing = settingsWindow, existing.isVisible {
            existing.makeKeyAndOrderFront(nil)
            existing.level = .normal
            return
        }

        let settingsView = SettingsView()
            .environmentObject(AppStateViewModel.shared)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 400),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        window.center()
        window.title = "Settings"
        window.contentView = NSHostingView(rootView: settingsView)
        window.isReleasedWhenClosed = false // prevent premature deallocation
        window.makeKeyAndOrderFront(nil)

        // Keep reference and reset on close
        settingsWindow = window
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { [weak self] _ in
            self?.settingsWindow = nil
        }
    }

}
