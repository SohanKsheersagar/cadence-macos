# Cadence

A native, local-only macOS command center for a steady day. SwiftUI dashboard, Kolkata timetable, manual completion tracking, daily priorities, BHEL study log, focus timer, local reminders, and a menu bar companion. No accounts, paid services, third-party packages, or network access are needed.

## Source repository

[GitHub: SohanKsheersagar/cadence-macos](https://github.com/SohanKsheersagar/cadence-macos)

This is a native macOS application, not a website. Once built, double-click Cadence.app to launch it; no local server, npm, or development process is required. Keep it running in the menu bar for continuous reminders.

GitHub contains the source, assets, checks, and instructions. Compiled `.app` bundles, build caches, and personal progress files are excluded. After cloning, build your local app with `./Scripts/build.sh`.

## Launch

Open **Cadence.app** in this folder with Finder. You can also run this in a normal Terminal:

```sh
open Cadence.app
```

The included build is for **Apple silicon**, with a **macOS 15.0 Sequoia** minimum. It was built and run on the available host, which reports macOS 27.2; Sequoia itself was not available for runtime testing. The app is locally ad-hoc signed, not notarized for distribution to other Macs. No security settings were changed.

Keep the app anywhere convenient, or manually copy it to your user Applications folder. Quit the running copy before replacing it with a newer build. The project does not install software globally.

Closing the window keeps Cadence running in the menu bar. Its half-circle icon opens a compact companion with the current block, remaining time, next activity, completion menu, timer controls, and **Open dashboard**. Use **Quit** or Command-Q to exit fully.

## Daily use

- **Today:** current time/date, current and next blocks, live countdowns, next break, progress, three initial editable priorities, today's BHEL rotation, focus controls, and the full day. Priorities can be added, renamed, checked, and removed.
- **Timetable:** edit the Monday–Saturday and Sunday schedules separately. Add/remove activities, change names and start/end times, select an activity kind, and save. Empty schedules and gaps are supported. Invalid names, identical start/end times, and overlaps—including overnight Sunday handoffs—block saving.
- **Gaming:** select weekdays in Timetable. The Leisure block becomes gaming on selected days and light revision/relaxation on the others. Change its time in each schedule; change the game name in Timetable.
- **Focus:** start, pause/resume, stop, reset, or prepare a break. Use 25/5, 50/10, 90/15, or custom durations. Preset/custom changes bank elapsed focus before resetting. Breaks and subsequent focus sessions require a manual start.
- **Uninterrupted blocks:** “Focus until block ends” tracks one session through the current work/study block. It does not insert Pomodoro breaks. This shortcut is disabled for sleep, wind-down, meal, and break blocks.
- **BHEL study:** add topics, MCQ practice counts, mock scores, and error-log entries with notes/correct reasoning. Check topics complete and errors resolved, flag weak subjects, or delete entries after confirmation. Scores must be between zero and the maximum; MCQ counts must be whole numbers. This is your provisional rotation, not an official syllabus.
- **History:** expand a day to see saved activity statuses, priorities, study hours, and focus time. Days appear as Cadence is used; it does not invent records for days the app was never opened.
- **Preferences:** manage reminders, reveal the data file, or reset today's progress after confirmation.

All schedule interpretation, notification times, date keys, and focus-day boundaries use **Asia/Kolkata**, regardless of the Mac's timezone.

### Completion and time accounting

Activities are **never completed automatically**. Choose Not marked, Completed, Partial, or Skipped. The progress percentage assigns one unit to Completed, half to Partial, and zero to the other states. It includes all activities, including routine and rest; the completed count counts only fully completed activities. Scheduled study hours include activities with the **Study** kind (8 hours on the default daily plan). Actual focus is measured separately by the focus timer; break-timer time is excluded.

An activity ending earlier than its start continues into the following day. For example, Friday's 11 PM–7 AM sleep belongs to Friday even when shown at 1 AM Saturday. The current card marks the originating day's block. Today's timetable lists blocks that start today. Historic schedules are snapshots; editing the timetable updates today's snapshot and preserves other days.

Focus runs against elapsed wall-clock time, not tick counts. A running timer recovers from its last saved checkpoint after an app restart and credits at most the session's remaining duration. Closing the window does not pause it. The app pauses the timer on a macOS sleep event while running. If it is quit or forcibly killed while the timer runs, it cannot observe later sleep: elapsed time while closed counts up to the saved session deadline. Pause before quitting if you want no closed-app credit. Focus crossing midnight is split between the correct Kolkata days.

Resetting today's progress pauses the timer, clears today's activity marks and accumulated focus, and unchecks today's priorities. It keeps priority text, study logs, schedules, and every other day.

### Sunday defaults

The requested review/assessment timetable is included. To make the unspecified evening concrete, **Personal time is 4:30–9 PM**, followed by the configurable 9–10:30 PM Leisure block, 10:30 PM wind-down, and 11 PM–7 AM sleep. Every block is editable. No feature pushes unfinished work beyond bedtime.

## Notifications and permissions

Reminders start **off**. In Preferences, read the explanation and click **Enable reminders…** to request macOS notification permission. You decide whether to allow it. Cadence requires no Accessibility, Screen Recording, Full Disk Access, location, calendar, microphone, or cloud permission for normal operation.

Individual switches control activity starts/end-of-block reminders/manual completion notices, five-minute major-activity warnings, scheduled breaks, gaming/revision starts, the daily 10:30 PM wind-down, and timer finishes. The advance warning applies to Study, Work, and Exercise activities. The 10:30 PM reminder is independent of schedule edits, so moving a Wind down block does not move that reminder.

Notifications use clear messages such as **Now: Python + FastAPI**, followed by **Next: Break at 11:30 AM IST**. At a contiguous schedule boundary, the next activity's notification announces the transition once. If a block ends before the next begins, a separate **Time block ended** alert gives the next start time. Marking an activity Completed sends a completion notice with the next scheduled activity; it does not move the timetable forward or start a break early. No elapsed block is automatically marked complete.

Enabling reminders sends the current activity and next step immediately. Use **Send test in 5 seconds**, then switch to another app or hide Cadence to test background delivery. These are native macOS notifications with a default sound, not dashboard-only messages. Closing Cadence's window keeps the menu bar process running.

A break card appears in the dashboard during a scheduled Rest block. Snooze for 5 or 10 minutes; the in-app reminder is suppressed until then, and a deferred notification is queued if break notifications are enabled. Snooze state survives restart.

Requests have stable identifiers. Refreshing and restarting replace the matching requests and remove obsolete Cadence requests, avoiding duplicate pending alerts. Cadence keeps up to **60 schedule notifications across the next 48 hours**, with two additional slots for a running timer and snoozed break, plus one shared slot for an immediate current/completion/test notice. Busy custom timetables may cover less than 48 hours because of the count limit; Preferences shows the actual last queued time. The queue refreshes every minute, at startup/wake, and after relevant changes. Keep the app in the menu bar for ongoing coverage. Queued alerts can still arrive after quitting; no new alerts are generated indefinitely while the app is closed.

macOS Focus/Do Not Disturb, permission denial, or system delivery policy may suppress banners. If permission was denied, use **System Settings → Notifications → Cadence**, then return and refresh status. Permission is never requested automatically on launch.

The notification planner and native calendar-trigger conversion have been checked. On the development Mac, notifications were enabled and macOS confirmed delivery of the five-second test after Cadence was hidden: “Test · Now: System Design — Until 1:30 PM IST. Next: Lunch and rest at 1:30 PM IST.” There were 42 upcoming OS requests queued at that check. Actual banner visibility and audible sound depend on the Mac’s notification and Focus settings; no Focus settings were changed. If an agent-launched process reports a registration error, quit it and reopen the app normally through Finder or Launch Services, then retry.

## Saved data and recovery

The normal location is:

```text
~/Library/Application Support/Cadence/cadence.json
~/Library/Application Support/Cadence/cadence.json.backup
```

Settings, activity marks, daily priority text/checkmarks, focus state, study entries, weak-subject flags, and history are stored together. Actions save immediately; a running timer checkpoints every 15 seconds and saves on normal termination. Writes are atomic and preserve the previous saved JSON as a backup. Load failures preserve the original file and lock persistence, with a visible error instead of silently replacing it with defaults. Save failures also appear in the window.

For a corrupt file: quit Cadence, copy both files somewhere safe, then replace `cadence.json` with a valid `cadence.json.backup` and reopen. A backup is the previous successful save, not a full historical backup system. You can back up this folder with your normal Mac backups. Do not run multiple independent Cadence processes against one data file.

Development runs can use `CADENCE_DATA_DIR` to choose an isolated directory. The delivered app is not configured to use the test folder.

## Launch at login

Nothing was enabled automatically. If you want it, open **System Settings → General → Login Items** (called **Login Items & Extensions** on some versions), then under **Open at Login** click **+** and select your chosen copy of Cadence.app. Keep that copy at the same path. Remove it from this list to undo.

## Wallpaper

Open **Preferences → Wallpaper & app logo → View wallpaper** to preview the bundled image, or **Show file** to reveal it. The matching logo is included as `Assets/AppIcon.png` (1024 × 1024) and `Assets/AppIcon.icns`, declared as the app icon and loaded for the Dock on launch.

`Assets/Cadence-Wallpaper-4K.png` is a **3840 × 2160, 16:9** static wallpaper with the default daily timetable, three blank priority slots, and “Consistency compounds.” It is intentionally separate from the app and does not display live progress. Sunday and subsequent custom schedule changes are not reflected automatically.

To set it: **System Settings → Wallpaper → Add Photo / Choose File**, select the PNG, and use Fill or Fit as preferred. The app does not change your wallpaper. The editable typography/layout generator is `Scripts/make-assets.swift`.

## Desktop widget: source provided, not installed

`Widget/CadenceWidget.swift` contains a medium WidgetKit widget for current activity/countdown, next activity, completed count, and next break. It has been type-checked for macOS 15. It has **not** been packaged, signed, installed, or tested as a desktop widget. Full Xcode is missing from this environment. The command-line app bundle contains no `.appex`, so Cadence will not appear in Edit Widgets yet.

Read **Widget/SETUP.md** for the exact Xcode targets, shared App Group, signing, data migration, and desktop installation steps. The app already supports reading/writing the shared container when an App Group is configured; it requests widget timeline reloads at most once a minute. WidgetKit controls actual update timing.

## Build and check

The supplied local app is ready to open. If you cloned from GitHub, build it first. Building needs Apple's Swift toolchain and macOS SDK (Swift 6.0+; the verified toolchain is Swift 6.3.3). No dependencies are downloaded. From this directory:

```sh
./Scripts/build.sh
./Scripts/check.sh
open Cadence.app
```

The first script compiles an optimized executable, assembles a real `.app` bundle, copies the icon, and signs it locally. It builds for the host architecture. On an Intel Mac, build from source there; the included binary is Apple silicon only. SwiftPM uses the project's `.build` caches. The scripts do not install packages or alter system security.

The checks are a dependency-free Swift executable (`CadenceChecks`) so they also run with Command Line Tools, where XCTest is unavailable. They check boundaries across a whole week, Sunday transitions, overnight sleep, Kolkata timezone independence, empty/gapped/invalid schedules, gaming/subject rotation, explicit completion weighting, focus pause/resume/caps/midnight/restart, JSON round trips, corrupt-data preservation, write failures, and notification IDs/switches/cutoffs. See `VERIFICATION.md` for observed results and limits.

To regenerate the supplied assets from source:

```sh
swift Scripts/make-assets.swift "$PWD"
./Scripts/build.sh
```

Launch the UI through Finder or `open`, rather than directly executing it from a restricted agent shell. The initial restricted-shell test aborted inside macOS application registration before app code ran. A normal desktop launch was subsequently verified.

## Project structure

```text
Package.swift
Sources/CadenceCore/      Codable models, defaults, pure schedule engine,
                         notification planner, timer accounting, atomic JSON
Sources/CadenceApp/       Main-actor store, UserNotifications service,
                         SwiftUI dashboard/pages and MenuBarExtra
Tests/CadenceCoreTests/   Dependency-free executable checks
Scripts/                 Build, checks, reproducible AppKit wallpaper/icon
Widget/                  WidgetKit source and full-Xcode setup guide
Assets/                  4K wallpaper and application icon
Cadence.app/             Locally signed Apple-silicon app
```

Views use the store; schedules and countdown arithmetic live in the shared core. Native notification scheduling is separate from the pure, tested notification planner. There are no bundled web views, servers, analytics, subscriptions, or background cloud services.
