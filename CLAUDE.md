# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Native macOS auto-clicker app (Swift / SwiftUI + AppKit). Deployment target macOS 14.6, Swift 5. Sandboxed (`com.apple.security.app-sandbox`); only entitlement beyond sandbox is user-selected file read/write. Distributed via the Mac App Store. License is CC BY-NC 4.0.

The Xcode project lives at `KeyAutoClicker.xcodeproj` and has three targets sharing a single scheme named `KeyAutoClicker`:

- `KeyAutoClicker` — the app
- `KeyAutoClickerTests` — XCTest unit tests (plus one stub `swift-testing` file `KeyAutoClickerTests.swift`)
- `KeyAutoClickerUITests` — XCUITest UI tests

## Build / run / test commands

The project uses `xcodebuild`; there is no Swift Package Manager manifest. Run from the repo root.

```bash
# Build (Debug)
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker -configuration Debug build

# Run all unit + UI tests
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test

# Unit tests only
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test \
  -only-testing:KeyAutoClickerTests

# A single test class or method
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test \
  -only-testing:KeyAutoClickerTests/MacroExecutorServiceTests
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test \
  -only-testing:KeyAutoClickerTests/MacroExecutorServiceTests/testStopAllMacros
```

UI tests launch the app with these arguments (search for them before adding new ones):

- `--reset-state` — `AppViewModel` passes this through to `MacroService`, which wipes `macros.json` before loading.
- `--uitesting-show-main-window` — `AppDelegate` activates the app and opens the main window on launch.

## Architecture

### Composition root and DI

`KeyAutoClickerApp` (`@main`) owns a single `AppViewModel` (`@StateObject`) that instantiates **every** service once. Services are then passed down to views as constructor arguments and pushed into `AppDelegate` via property injection inside `setupAppDelegate()` (called from a `.task` on the root view because `@NSApplicationDelegateAdaptor` is not available during `App.init`). When adding a service:

1. Define a protocol in `Core/Services/<Name>/` and a production implementation in the same folder.
2. Construct it in `AppViewModel.init()` in dependency order.
3. Add a mock under `KeyAutoClickerTests/Mocks/Services/` conforming to the same protocol.
4. Inject through view initializers — do **not** add new singletons or `EnvironmentObject` wiring at the root.

`MacroService` exposes a `.shared` static for legacy callers but the app always passes the instance from `AppViewModel`; prefer that.

### Folder layout

```
KeyAutoClicker/
  KeyAutoClickerApp.swift        # @main, scene + Settings scene, commands
  AppDelegate.swift              # status bar item, permission prompt, app lifecycle
  AppViewModel.swift             # composition root
  Core/
    Coordinators/                # AppCoordinator — navigation (open editor, settings, dialogs)
    Models/                      # Macro, KeyShortcut, MacroAction/*, EdgeLimits, Settings/, Notifications/
    Services/                    # MacroExecutor, Macro, Storage, Settings, Sound, Notifications,
                                 #   Permissions, InputListener (one folder per service)
    SystemAbstractions/          # Protocol wrappers over every OS API used by services
    Utilities/  Windows/
  Features/                      # MVVM by feature: MacroList, MacroEditor, Settings, StatusBar,
                                 #   Recording, Notifications — each has ViewModels/ and Views/
  Shared/                        # Components, Extensions, ViewModifiers
```

### Services and the system-abstraction layer

`Core/SystemAbstractions/` is load-bearing: every interaction with AppKit, Core Graphics, `NSEvent`, `Task.sleep`, `Date`, `NSScreen`, `NSWorkspace`, etc. is wrapped in a protocol with a `System…` production struct (e.g. `SystemEventPoster`, `SystemAsyncDelayer`, `SystemScreenInfo`, `SystemModifierFlagMonitor`). `MacroExecutorService.init` accepts every one of these with a `System…` default, and `KeyAutoClickerTests/Mocks/SystemAbstractions/` contains a `Mock*` for each. **When you add code that touches an OS API inside a service, add a protocol abstraction and a mock instead of calling AppKit/CG directly** — that pattern is what makes `MacroExecutorServiceTests` deterministic.

### Macro execution engine

`MacroExecutorService` (`@MainActor`, `ObservableObject`) is the heart of the app:

- `activeExecutions: [UUID: Bool]` publishes per-macro state; `AppDelegate` subscribes to tint the menu-bar icon green when any macro is active.
- `executeMacro(_:)` toggles: starting an already-active macro stops it. It checks accessibility permission, then spawns a detached `Task` stored in `executionTasks[macro.id]`.
- The loop in `performExecutionLoop` honors `repeatCount` (`-1` = infinite), applies `randomDelay` via the injected `RandomNumberProvider`, and checks the **edge-limit failsafe** (`EdgeProximityChecker` + `EdgeLimits` zones) before every iteration — moving the cursor into an enabled edge/corner zone stops the macro and shows a distinct notification.
- `stopMacro` / `stopAllMacros` cancel tasks and dismiss in-flight notification popups. There is a global `⌘.` ("Stop All") command registered in `KeyAutoClickerApp.body`.

### Macro action model (polymorphic Codable)

`Macro.action` is `AnyMacroAction`, a type-erased `Codable` wrapper around `any MacroAction`. Encoding writes a `{ type, data }` envelope keyed by a `MacroActionType` enum case. `MouseClickAction` and `KeyPressAction` are the currently active concrete types; `SequenceAction`, `MouseMoveAction`, `MouseDragAction`, `ScrollAction`, `ModifierFlagsAction` exist as files but their encode/decode arms are commented out in `AnyMacroAction.swift`. **When adding a new action type:** add a case to `MacroActionType`, uncomment/add the matching encode + decode arm in `AnyMacroAction`, extend the `==` switch, and handle it in `MacroExecutorService.executeAction(_:)`. `Macro`'s custom `init(from:)` uses `decodeIfPresent` with defaults for every field added after the initial release — preserve that pattern so saved `macros.json` files keep loading.

`KeyShortcut.never` (key `"__never__"`) is the sentinel for "unbound" — check `isNever` rather than comparing key strings, and never let it leak into actual matching (`KeyShortcut.matches(event:)` already returns `false` for it).

### Persistence

`StorageService` writes `~/Library/Application Support/KeyAutoClicker/macros.json` via `JSONEncoder`. There is no migration framework — schema evolution relies entirely on `Macro.init(from:)` providing defaults for new fields.

### Status bar / windows

The app is a `.regular` activation-policy app (not a pure menu-bar app). `AppDelegate` owns the `NSStatusItem` and an `NSPopover` hosting `StatusBarView`. `applicationShouldTerminateAfterLastWindowClosed` returns based on the `keepRunningOnClose` setting, so closing the main window may keep the menu-bar item alive. `AppCoordinator.showMainWindow()` looks up the SwiftUI `Window` by `identifier == "main"`. The Settings scene (SwiftUI `Settings { … }`) is opened by writing `initialSettingsTab` to `UserDefaults` and invoking `openSettingsHandler`, which `SettingsBridge` wires up using SwiftUI's `openSettings` environment action.

### Permissions

`PermissionService` covers accessibility (required to post `CGEvent`s and to install global `NSEvent` monitors) and surfaces it via `hasAccessibilityPermissionPublisher`. `AppDelegate.applicationDidFinishLaunching` and `MacroExecutorService.executeMacro` both check it; if missing, the executor calls `requestAccessibilityPermission()` and aborts the run.

## Testing patterns

- Unit tests use **XCTest** (`@MainActor class … : XCTestCase`), not `swift-testing`, despite the lone `Testing` stub in `KeyAutoClickerTests.swift`. Follow XCTest when adding tests.
- Every service test instantiates its `Mock*` collaborators in `setUp()` and resets them in `tearDown()`; see `MacroExecutorServiceTests` for the canonical template. `createTestMacro(…)` factories with defaulted parameters are the standard shape.
- Time-dependent code goes through `AsyncDelayer` / `TimerScheduling` / `DateProvider`, never `Task.sleep` or `Date()` directly, so tests can advance time deterministically.
