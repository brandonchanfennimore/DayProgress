# Day Progress

An iOS app + widget that shows how much of a time window (a day, or a custom range) has elapsed as a progress bar — on your home screen or lock screen.

## Features

- **Default "Day Progress" timer** — tracks a configurable daily window (default: full day, midnight to 11:59pm)
- **Up to 3 custom timers** — arbitrary start/end date-times with their own name, color, and display mode (e.g. "Sprint," "Vacation Countdown")
- **7 preset accent colors + full custom color picker** (hue strip + saturation/brightness canvas + hex/RGB text entry)
- **Display modes** — percentage only, time remaining only, or both
- **Light/Dark/System appearance**
- **Home & Lock Screen widgets** via WidgetKit, kept in sync with the app through an App Group

## Tech Stack

- Swift / SwiftUI
- WidgetKit (home + lock screen widgets)
- App Groups + `UserDefaults(suiteName:)` for sharing state between the app and widget extension
- `Codable` structs persisted as JSON blobs in shared `UserDefaults`

## Project Structure

| File | Responsibility |
|---|---|
| `DayProgressApp.swift` | App entry point |
| `ContentView.swift` | Root `TabView` (Home / Settings), holds `AppState` (appearance) |
| `HomeView.swift` | Main screen — timer cards, add/edit sheets, color grid picker |
| `SettingsView.swift` | HSB↔RGB color math, the custom color picker sheet (hue strip, SB canvas, hex/RGB fields) |
| `AppearanceView.swift` | Appearance picker + "how to add a widget" instructions |
| `AccentColors.swift` | Accent color presets + resolution logic (including `custom_N` widget encoding) |
| `SharedSettings.swift` | Data models (`ProgressTimer`, `DayBoundaries`, `CustomColor`, `DisplayMode`, `AppAppearance`) and the `SharedSettings` wrapper around App Group `UserDefaults` |

**Note:** the widget extension target itself (the `.swift` files that actually implement the `TimelineProvider`/`WidgetConfiguration`) wasn't in the files I was given — this README covers the main app target. If you want the widget target documented too, send those files over and I'll fold it in.

## How State Sharing Works

The app and widget extension don't talk to each other directly — they both read/write the same `UserDefaults(suiteName: "group.com.brandonchanfennimore.dayprogress")` via `SharedSettings.shared`. Whenever the app changes a setting (accent color, timers, display mode), it calls `WidgetCenter.shared.reloadAllTimelines()` to force the widget to pick up the change.

Persisted keys: `displayMode`, `dayBoundaries`, `accentColor`, `customColors`, `customTimers`, `appearance`.

## Setup

1. Open the project in Xcode.
2. Both the app target and the widget extension target need the **same App Group** entitlement (`group.com.brandonchanfennimore.dayprogress`, or your own group ID — update `appGroupID` in `SharedSettings.swift` if you rename it).
3. Build and run on a simulator or device (iOS 16+ recommended for the widget APIs in use — confirm against your deployment target in Xcode).
4. To add a widget: long-press the home screen → **+** → search "Day Progress" → choose a size. (This flow is also shown in-app under Settings.)

## Notes for Future Work

- **Custom timer cap is hardcoded to 3** (`customTimers.count < 3` in `HomeView.swift`) with no UI explanation for *why* 3 — if that's a deliberate product decision, worth a code comment; if it's arbitrary, worth revisiting.
- **No validation on custom timer start/end dates** — nothing stops a user from setting `endDate` before `startDate`. `dayProgress(at:)` in `SharedSettings.swift` guards against `total <= 0` by returning 0%, so it won't crash, but the UI will silently show a timer stuck at 0% with no explanation to the user.
- **Force-unwraps in `HomeView.swift`** (`Calendar.current.date(byAdding:...)!` when creating a new timer) — safe today since the inputs are hardcoded constants, but worth being aware of as a pattern if that code path grows.
- The custom color picker (`SettingsView.swift`) has real interaction complexity (drag gestures, HSB↔RGB↔hex round-tripping) with no automated tests visible — if this is actively maintained, that's the part most likely to regress silently.
