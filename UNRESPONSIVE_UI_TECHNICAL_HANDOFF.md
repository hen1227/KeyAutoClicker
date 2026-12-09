# KeyAutoClicker Unresponsive UI — Technical Handoff

## Purpose and scope

This document records the information collected about a KeyAutoClicker window that renders but does not respond to mouse input on one reported Mac.

It intentionally contains:

- Reported behavior
- Environment and build information
- Process-sample evidence
- Relevant source-code observations
- Local investigation results
- Limitations and unresolved questions

It intentionally does not propose a cause, workaround, or implementation change.

## Incident summary

A user, Damien Lee, reported that KeyAutoClicker opens to its main/home window but does not react to mouse input. No application buttons respond or show hover feedback. The standard macOS red, yellow, and green window controls also do not respond or highlight on hover. The application can only be exited by force-quitting it.

The issue persisted after Accessibility permission was manually granted in System Settings. Manually granting permission stopped the permission prompt from appearing on subsequent launches, but did not restore mouse input.

A process sample captured from the affected machine approximately 90 seconds after launch shows the main thread continuously waiting for the next AppKit event. It does not show a persistent main-thread computation, deadlock, synchronous `NSAlert.runModal()` call, or permission check on the sampled stack.

## Affected environment

| Property | Value |
|---|---|
| Hardware reported by user | M1 Max Mac |
| Process architecture | ARM64 |
| macOS version | macOS 15.1.1 |
| macOS build | 24B91 |
| KeyAutoClicker version | 2.1.0 |
| KeyAutoClicker build | 14 |
| Bundle identifier | `com.henhen1227.KeyAutoClicker` |
| Application path | `/Applications/KeyAutoClicker.app/Contents/MacOS/KeyAutoClicker` |
| Distribution channel stated in project documentation | Mac App Store |

The repository contains commit `5e0aaa32ebf59376d02422436c2436eaf07960a3`, labeled `v2.1.0 Release`. The binary archive or dSYM was not available during this investigation, so the sampled binary has not been UUID-matched to that commit.

## User-reported behavior

### Initial report

The user reported:

- The application launches and displays its home screen.
- Clicking anywhere in the application produces no response.
- Application buttons do not highlight on hover.
- The red, yellow, and green standard window controls do not highlight or respond.
- The application cannot be closed normally.
- Force Quit is the only reported way to terminate it.
- Accessibility permission had been granted.

No crash was reported.

### Permission behavior

The user later clarified:

- A permission prompt did appear during earlier launches.
- The prompt itself could not be used because input in the application UI was not working.
- The user manually enabled KeyAutoClicker under System Settings → Privacy & Security → Accessibility.
- After the manual change, the permission prompt stopped appearing at launch.
- The rest of the application remained nonresponsive to clicks.

### Video

A screen recording was provided, but the reporter’s textual description was considered sufficient and the recording was not used as diagnostic evidence in the final investigation.

## Process sample

### File provenance

| Property | Value |
|---|---|
| Original filename | `Sample of KeyAutoClicker.txt` |
| Local investigation path | `/Users/henry/Downloads/Sample of KeyAutoClicker.txt` |
| File size | 108,560 bytes |
| SHA-256 | `a03990e3e6e2470537acb8bda7cb0ad46f7fed2f1f3e25a6875d594784e5e3d7` |
| Sample process ID | 36969 |
| Sampling interval | 1 millisecond |
| Main-thread samples | 2,582 |
| Sample timestamp | 2026-07-24 11:52:54.180 +1000 |
| Process launch timestamp | 2026-07-24 11:51:24.539 +1000 |
| Physical footprint | 34.9 MB |
| Peak physical footprint | 44.8 MB |

The sample was taken about 89.6 seconds after process launch.

### Captured main-thread stack

All 2,582 main-thread samples followed the same path:

```text
Thread_402084 DispatchQueue_1: com.apple.main-thread (serial)
start
KeyAutoClicker application entry point
static App.main()
SwiftUI runApp
NSApplicationMain
-[NSApplication run]
-[NSApplication(NSEventRouting)
  _nextEventMatchingEventMask:untilDate:inMode:dequeue:]
_DPSNextEvent
_BlockUntilNextEventMatchingListInModeWithFilter
ReceiveNextEventCommon
RunCurrentEventLoopInMode
CFRunLoopRunSpecific
__CFRunLoopRun
__CFRunLoopServiceMachPort
mach_msg
mach_msg_overwrite
mach_msg2_internal
mach_msg2_trap
```

### Captured AppKit event thread

All 2,582 samples of `com.apple.NSEventThread` were also waiting in its normal run loop:

```text
Thread_402183: com.apple.NSEventThread
thread_start
_pthread_start
_NSEventThread
CFRunLoopRunSpecific
__CFRunLoopRun
__CFRunLoopServiceMachPort
mach_msg
mach_msg_overwrite
mach_msg2_internal
mach_msg2_trap
```

### What is present in the sample

- The process remained alive.
- The main thread was inside the ordinary `NSApplication` event loop.
- The main thread was waiting for an event throughout the sample.
- The AppKit event thread was also waiting in its run loop.
- The sample lists only the main thread and the AppKit event thread.
- AppKit, SwiftUI, CoreGraphics, TCC, CoreAudio, StoreKit, and other linked frameworks were loaded.

### What is absent from the sampled stacks

No sampled stack contains:

- `NSAlert.runModal()`
- The application’s permission-request methods
- `AXIsProcessTrusted` or `AXIsProcessTrustedWithOptions`
- `NSEvent.addGlobalMonitorForEvents`
- `NSEvent.addLocalMonitorForEvents`
- `NSSound` creation or playback
- StoreKit product or transaction work
- A mutex, semaphore, or condition-variable wait owned by application code
- Application-specific view or button handlers
- A persistent CPU-bound application stack

### Limits of the process sample

The process sample does not include:

- A list of AppKit windows or their ordering
- The key-window or main-window identity
- Window `isEnabled` or `ignoresMouseEvents` state
- The current modal window or sheet relationship
- SwiftUI hit-test results
- An accessibility hierarchy
- Mouse-event delivery logs
- WindowServer diagnostics
- The cursor location during sampling
- Click timestamps
- Confirmation that clicks occurred during the approximately 2.6-second sample

The sampled stack excludes a persistent synchronous `runModal()` call and a persistent main-thread stall during the sample interval. It does not by itself establish whether individual mouse events reached the application, reached a window, were hit-tested to a view, or were handled briefly between samples.

## Relevant release-source structure

The observations in this section were made from repository commit `5e0aaa3` (`v2.1.0 Release`) unless otherwise stated.

### Main window composition

`KeyAutoClicker/KeyAutoClickerApp.swift` declares:

```swift
Window("KeyAutoClicker", id: "main") {
    MacroListView(...)
        .frame(minWidth: 500, minHeight: 300)
        .task {
            await MainActor.run {
                NSWindow.allowsAutomaticWindowTabbing = false
                setupAppDelegate()
            }
        }
        .overlay {
            SettingsBridge(coordinator: appViewModel.appCoordinator)
        }
}
.windowStyle(HiddenTitleBarWindowStyle())
.windowToolbarStyle(UnifiedCompactWindowToolbarStyle())
```

`SettingsBridge` contains an `EmptyView` with `onAppear` and `onReceive` handlers used to connect SwiftUI’s `openSettings` environment action to the coordinator.

`MacroListView` applies:

```swift
.ignoresSafeArea(edges: .top)
```

Its header also extends into the safe-area region. The home screen is constructed from ordinary SwiftUI `Button` views, including quick-start buttons with `onHover` state.

### Application delegate startup

The release `AppDelegate`:

1. Creates the status-bar item in `applicationDidFinishLaunching`.
2. Marks launch as finished.
3. Calls `checkInitialPermissions()`.
4. Also calls `checkInitialPermissions()` from the `permissionService` property observer when the service is injected after launch.

The initial permission path reads the permission service’s cached value. If the cached value is false, it constructs an `NSAlert` and calls:

```swift
alert.runModal()
```

The permission service initializes `hasAccessibilityPermission` to false and schedules a `Task` in its initializer to perform an actual Accessibility trust check and update the cached value.

The relative execution order of the permission service’s initial task, SwiftUI view task, delegate injection, and delegate permission check was not captured on the affected machine.

### Input-monitor registration

`InputListener.start()` registers:

```swift
NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .keyUp], ...)
NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp], ...)
```

These monitors handle keyboard events. Their local callback returns the original event.

`SystemModifierFlagMonitor` registers a global monitor for:

```swift
.flagsChanged
```

`MacroEditorView` installs a local `.leftMouseDown` monitor when the macro editor view appears and removes it when the editor disappears. The reported screen was the home screen, not the macro editor.

No release-source assignment setting the main application window’s `ignoresMouseEvents` property was found.

### Auxiliary windows

`NotificationWindow` is an `NSPanel` created with:

```swift
styleMask: [.borderless, .nonactivatingPanel]
```

It is configured with:

```swift
level = .statusBar
ignoresMouseEvents = true
collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
```

The notification service creates these windows at a nominal size of 360 × 100 points and calls `orderFrontRegardless()`.

Edge-limit preview windows also set `ignoresMouseEvents = true`.

### Other modal presentation paths

The release source contains:

- The startup `NSAlert.runModal()` in `AppDelegate`.
- `SystemAlertPresenter.showAlert()`, which calls `NSAlert.runModal()` for explicit permission-request follow-up.
- `NSOpenPanel.runModal()` for user-initiated imports.
- `NSSavePanel.runModal()` for user-initiated exports.
- SwiftUI editor, support, and error presentations controlled by state properties initialized as false or nil.

No import, export, editor, or support action was reported before the nonresponsive state.

## Local investigation

### Local environment

| Property | Value |
|---|---|
| Hardware | ARM64 MacBook Pro |
| macOS | 26.5.2 |
| macOS build | 25F84 |
| Xcode | 26.5 |
| Xcode build | 17F42 |

The issue was not reproduced locally.

### Local process sample

A locally built KeyAutoClicker 2.1.0 (14) process was launched and sampled. Its main-thread stack was also idle in:

```text
NSApplication run
nextEventMatchingMask
AppKit/CoreFoundation event-loop wait
```

This local stack matches the high-level state seen in the affected-machine sample, but the local window accepted input normally.

### Local UI-test observation

The existing UI test `MacroEditorUITests.testEditor_ElementsExist()` failed locally because it could not find either the home-screen creation button or the macro editor.

The captured accessibility hierarchy contained the application menu bar but no main window. The test launches with:

```text
--uitesting
--reset-state
--uitesting-show-main-window
```

`AppDelegate.applicationDidFinishLaunching` checks `--uitesting-show-main-window` and calls `appCoordinator?.showMainWindow()`. The coordinator is injected later from the root SwiftUI view’s `.task`. During the failed test run, no main window was present in the captured hierarchy.

This test result did not reproduce the reporter’s state because the reporter had a visible main window.

### Static search performed

The repository was searched for:

- Synchronous modal APIs
- SwiftUI sheets and alerts
- Mouse-event monitors
- Global and local `NSEvent` monitors
- `CGEventTap`
- Window ordering calls
- `ignoresMouseEvents`
- Full-window overlays
- Main-thread synchronous waits, locks, and sleeps

No main-window `ignoresMouseEvents` assignment or home-screen mouse-event monitor was found.

## Experimental code changes

Two code changes were made during the investigation and subsequently reverted because the available evidence did not establish that either change would fix the reported issue:

1. The automatic startup permission alert and its delegate injection were temporarily removed.
2. `SettingsBridge` was temporarily moved from `.overlay` to `.background` and marked as excluded from hit testing and accessibility.

Both experimental behaviors have been restored to their pre-investigation implementation. There is no active issue-specific fix from this investigation in the current working tree.

The repository contains a large set of pre-existing staged modifications unrelated to this incident. Those changes were preserved.

## Tests run

Before the experimental changes were reverted:

- A Debug build completed successfully.
- 57 focused tests in `PermissionServiceTests` and `MacroListViewModelTests` passed.

These tests cover permission-service behavior, macro-list state, shortcut setup, imports/exports, and support-modal state. They do not exercise native macOS window-control hover behavior or SwiftUI/AppKit mouse hit testing on macOS 15.1.1.

## Verification after reverting experiments

After reverting the experimental behavior:

- The Debug build completed successfully.
- All 57 focused tests in `PermissionServiceTests` and `MacroListViewModelTests` passed.
- The compiler emitted two pre-existing warnings in `KeyAutoClickerApp.setupAppDelegate()` because it compares nonoptional values to `nil`.

## Unresolved information

The following details were not established:

- Whether application menu-bar commands respond while the main window is nonresponsive.
- Whether keyboard shortcuts or keyboard focus work.
- Whether the window can be moved or resized.
- Whether the window is key and/or main at runtime.
- Whether another visible or invisible application window or sheet exists.
- Whether WindowServer delivers mouse events to the process.
- Whether AppKit delivers mouse events to the main window.
- Which runtime view wins hit testing at a clicked coordinate.
- Whether the behavior occurs for other users on macOS 15.1.1.
- Whether it occurs on other macOS 15 point releases.
- Whether it occurs on non-M1-Max Apple Silicon hardware.
- Whether external window-management, accessibility, automation, or input software is installed.
- Whether deleting application preferences or saved window state changes the behavior.
- Whether updating macOS changes the behavior.
- Whether the issue occurs in a locally signed Debug build on the affected Mac.
- Whether the issue occurs in a TestFlight build on the affected Mac.
- Whether the user clicked during the submitted process-sample interval.
- The affected window’s runtime AppKit and accessibility properties.

## Evidence files and repository references

- Process sample: `Sample of KeyAutoClicker.txt`
- Release source commit: `5e0aaa32ebf59376d02422436c2436eaf07960a3`
- Main app composition: `KeyAutoClicker/KeyAutoClickerApp.swift`
- Application delegate: `KeyAutoClicker/AppDelegate.swift`
- Main view: `KeyAutoClicker/Features/MacroList/Views/MacroListView.swift`
- Home view: `KeyAutoClicker/Features/MacroList/Views/MacroEmptyStateView.swift`
- Quick-start buttons: `KeyAutoClicker/Features/MacroList/Views/QuickStartButton.swift`
- Settings bridge: `KeyAutoClicker/Features/Settings/SettingsBridge.swift`
- Input listener: `KeyAutoClicker/Core/Services/InputListener/InputListener.swift`
- Modifier monitor: `KeyAutoClicker/Core/SystemAbstractions/ModifierFlagMonitor.swift`
- Permission service: `KeyAutoClicker/Core/Services/Permissions/PermissionService.swift`
- Alert abstraction: `KeyAutoClicker/Core/SystemAbstractions/AlertPresentation.swift`
- Notification panel: `KeyAutoClicker/Core/Windows/NotificationWindow.swift`
- Notification service: `KeyAutoClicker/Core/Services/Notifications/NotificationService.swift`
- UI tests: `KeyAutoClickerUITests/MacroEditorViewTests.swift`
