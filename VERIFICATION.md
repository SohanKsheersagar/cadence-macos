# Verification — November 27, 2026

## Environment observed

- macOS host reports 27.2, build 26B123, Apple silicon.
- Swift 6.3.3 (Swift 5 language mode).
- `/Library/Developer/CommandLineTools` is selected. Full Xcode is not installed; `xcodebuild -version` reports that it requires Xcode.
- Release executable inspection reports **minimum macOS 15.0**, SDK 26.5, ARM64.
- No external dependencies, global installations, system-security changes, login-item changes, or wallpaper changes were made.

## Passed

| Check | Observed result |
|---|---|
| Optimized app build | SwiftPM release compilation and linking succeeded. Native `.app` bundle assembled and ad-hoc signed. |
| Bundle validation | `codesign --verify --deep --strict` and Info.plist syntax check passed. |
| Core behavior | `Scripts/check.sh`: **22 test groups, 423 assertions passed**. |
| Weekly boundaries | Every default block start, last instant, and end across a week checked. |
| Sunday / midnight | Saturday→Sunday, Sunday→Monday, overnight sleep ownership, and Kolkata midnight focus splits checked. |
| Missing / invalid schedules | Empty schedules, gaps, duplicate IDs, blank names, invalid/equal times, overlaps, and cross-day overlaps checked. |
| Completion / history | Pending stays pending, manual statuses and 50% partial weighting, and historical schedule snapshots checked. |
| Timer accounting | Pause/resume, completion cap, break exclusion, backward clock protection, and restart without double credit checked. |
| Persistence | JSON round trip preserves settings, priorities, marks, study results, weak flags, and running timer; backup created. Corrupt data preserved; failed write does not destroy an existing file. |
| Notification plan | Stable and unique request IDs, individual switches, lead time, fixed wind-down deduplication, future filtering, horizon, and count limit checked. |
| Native notification triggers | Built app diagnostic exited 0: **42 native calendar triggers validated**, permission **Allowed**, pending OS requests **42** in the follow-up background delivery test. |
| Live dashboard | Native UI inspected: current Python + FastAPI block, correct time range, decreasing countdown, next Break, subject rotation, 16-block plan, and 8.0 study hours. |
| Manual partial mark | Native UI selection changed the activity to Partial and progress to 3.125% (displayed 3%). |
| Focus UI | Started and paused from the UI; **66.857 seconds** were recorded separately from scheduled time. |
| Real app relaunch | Isolated test directory retained Partial mark, priority checkmark, **1m 6s** displayed focus, **00:23:54** paused timer, and the saved BHEL test topic. |
| Schedule editor | Editor opens with the timetable; clearing a name shows validation and disables Save. Cancel leaves the schedule intact. |
| BHEL entry | Added a topic through the native sheet; verified it reappeared after relaunch. |
| Wallpaper | Generated and visually inspected the **3840×2160** dark timetable/priority wallpaper. |
| Widget source | `swiftc -typecheck -parse-as-library -target arm64-apple-macos15.0` passed with the shared core module. |

The checks use standard Foundation and a small fail-fast assertion harness; no XCTest framework is available in the Command Line Tools environment. Build/test caches and disposable UI-test data are outside the delivered archive.

## Startup incident and resolution

The initial attempt to execute the app from the restricted agent shell produced a macOS crash dialog. The crash report showed SIGABRT in `_RegisterApplication` / `NSApplication` initialization, **before Cadence's startup code**. The executable existed and its signature verified. The same app subsequently launched successfully using normal macOS Launch Services outside that restricted context, remained usable during UI checks, and survived real relaunches. A direct native diagnostic invocation outside the restricted context also exited successfully. Use Finder or `open Cadence.app` for normal launch.

## Not verified / not delivered as installed functionality

- **Native menu bar interaction:** MenuBarExtra and companion controls are implemented, compile, and run as part of the launched app; the status-item popup was not opened by the available automation surface. Inspect it manually by clicking the half-circle icon in the macOS menu bar.
- **Notification presentation:** native macOS delivery was verified in the follow-up below. Visual banner presentation, audible sound, and behavior under Focus modes were not independently observed; Focus settings were not changed.
- **Widget installation:** no embedded, signed WidgetKit extension exists in the command-line app bundle. Source and integration instructions are delivered. Desktop rendering, App Group entitlement access, widget refresh budgets, and signing have not been tested.
- **macOS Sequoia hardware/runtime:** the app targets 15.0 but was run only on this host, not a separate Sequoia installation. Intel runtime is also untested; the provided binary is ARM64.
- **Sleep / extended operation:** a sleep-event pause handler is implemented. Physical lid-close/wake, multi-day continuous operation, OS clock adjustments in the live UI, forced power loss, and long-term notification coverage were not exercised. The corresponding timer/date calculations were checked in the core harness.
- **Distribution:** local ad-hoc signing was verified. Developer ID signing, notarization, App Store distribution, login-item enrollment, and installation onto another Mac were not attempted.

## Wallpaper and logo follow-up

App build 2 includes the 4K wallpaper inside `Contents/Resources` and a Wallpaper & app logo panel in Preferences. The app icon is declared in Info.plist and explicitly loaded as the application icon at launch. Release compilation, bundle signature verification, and Info.plist validation passed. An AppKit self-check decoded the bundled 1024×1024 ICNS logo and 3840×2160 wallpaper and checked their pixel dimensions. The relaunched native Preferences UI showed the logo, View wallpaper button, and Show file button. The desktop background was not changed; external-preview opening was not verified.

## Background activity notifications follow-up

Build 3 adds Now/Next notification text, single announcements at contiguous boundaries, end reminders for gaps, manual-completion notices, and an explicit five-second native test. The expanded core harness passes 22 groups / 423 assertions, including gap handling, transition deduplication, overnight messages, empty plans, and early completion without advancing the schedule.

The app was restarted through normal Launch Services, notifications were enabled in Preferences, and the UI showed Allowed permission and 42 queued reminders. The test button was clicked and Cadence was hidden with Command-H. After its five-second delay, `UNUserNotificationCenter.deliveredNotifications()` returned:

> Test · Now: System Design — Until 1:30 PM IST. Next: Lunch and rest at 1:30 PM IST.

The native diagnostic exited 0 with 42 valid calendar triggers and 42 future requests. This verifies macOS accepted and delivered the test outside the visible Cadence window; it does not claim a visually observed banner or audible sound. Personal activity marks and priorities were preserved. Notification permission and the app's reminder setting are now enabled on this Mac.
