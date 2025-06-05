//
//  AppDelegate.swift
//  AutoClicker
//
//  Created by Henry Abrahamsen on 3/29/23.
//

import Cocoa

var activeKeyReaction: [((_ event: NSEvent) -> Void)] = []
var selectingKeyReaction: [((_ event: NSEvent) -> Void)] = []

let kCGEventFieldAutoclickerIdentifier = CGEventField(rawValue: 25)

@main
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {

    public static var accessEnabled = false

    var control: NSWindowController?

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Insert code here to initialize your application
        
        //Create a window controller object
        let control = NSWindowController()
        //Put the window of the window controler om the screen
        control.showWindow(self)
        
        AppDelegate.acquirePrivileges()
        
        if let window = NSApplication.shared.windows.first {
            window.delegate = self
        }
        
        AppKit.NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if(event.charactersIgnoringModifiers == "q" && event.modifierFlags.intersection(.deviceIndependentFlagsMask).rawValue == NSEvent.ModifierFlags.command.rawValue){
                NSApplication.shared.terminate(self)
            }
            
            for reaction in activeKeyReaction {
                reaction(event)
            }
            
            return event
        }
        
        AppKit.NSEvent.addLocalMonitorForEvents(matching: .keyUp) { event in
            for reaction in selectingKeyReaction {
                reaction(event)
            }
            selectingKeyReaction = []
            
            return event
        }
        
        AppKit.NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            for reaction in activeKeyReaction {
                reaction(event)
            }
        }
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }
    
    func windowWillClose(_ notification: Notification) {
        NSApplication.shared.terminate(self)
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    @discardableResult
    static func acquirePrivileges() -> Bool {
        AppDelegate.accessEnabled = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        
        if AppDelegate.accessEnabled != true {
            print("You need to enable the keylogger in the System Prefrences")
        }
        
        return AppDelegate.accessEnabled
    }
    

    public static func showWarning(window: NSWindow){
        if !acquirePrivileges() {
            let alert = NSAlert()
            alert.messageText = "Unable to read keypresses"
            alert.informativeText = "To use the full functionality of KeyAutoClicker, enable Privacy - Accesablity to KeyAutoClicker in System Preference."
            alert.addButton(withTitle: "Open System Preference")
            let notNowButton = alert.addButton(withTitle: "Not now")
            alert.beginSheetModal(for: window) { (response) in
                if response.rawValue == 1000 {
                    let prefsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                    NSWorkspace.shared.open(prefsURL)
                }
            }
        }
    }
}
