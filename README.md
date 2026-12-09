# Day Progress

An iOS app and widget that show how much of a time window (a day, or a custom range) has passed, plus a full-screen countdown timer with a Live Activity on the lock screen.

<p align="center">
  <img src="screenshots/progress-light.png" width="200" alt="Progress tab in light mode">
  <img src="screenshots/progress-dark.png" width="200" alt="Progress tab in dark mode">
  <img src="screenshots/timer-setup.png" width="200" alt="Timer setup with duration wheels and accent colors">
  <img src="screenshots/timer-running.png" width="200" alt="Timer counting down with a progress bar">
</p>

## Features

### Progress
- **"Time Left Today" card**: tracks a daily window you set (default is the full day, midnight to 11:59pm).
- **Up to 3 custom timers**: each has its own start and end date-time, name, theme, and display mode (e.g. "Sprint", "Vacation Countdown"). End must be after start.
- **Display modes**: percentage only, time remaining only, or both.

### Timer
- Hours, minutes, and seconds wheels, a theme, and toggles for hundredths and a progress bar.
- Large countdown that switches between a portrait and a landscape layout. Rotation is only unlocked while a timer is running, and the tab bar hides in landscape.
- Pause and Stop appear on tap and hide again after 3 seconds.
- The screen stays on while the Timer tab is open.
- A notification fires when the timer ends.
- **Live Activity** on the lock screen and in the Dynamic Island, with the same accent color and settings.

### Everywhere
- **Themes**: System, Light, Dark, plus palettes from popular VS Code themes (Dark/Light Modern, Monokai, Dracula, One Dark Pro, Solarized, Nord, GitHub, Tokyo Night, Catppuccin Mocha, Night Owl, Gruvbox). Pick one for the whole app in Settings, and one per progress bar and for the Timer.
- **Home and Lock Screen widgets** via WidgetKit. Touch and hold a widget → Edit Widget to choose which progress bar it shows; it uses that bar's theme.
- [Paper Mono](DayProgress/Fonts/PaperMono-OFL.txt) typeface (OFL), scaled with Dynamic Type.
- VoiceOver labels and haptics.

## Tech Stack

- Swift / SwiftUI, iOS 17.6+
- WidgetKit (home and lock screen widgets)
- ActivityKit (timer Live Activity)
- UserNotifications (timer-done alert)
- App Groups + `UserDefaults(suiteName:)` to share state between the app and the widget extension

## Project Structure

### App (`DayProgress/`)

| File | Responsibility |
|---|---|
| `DayProgressApp.swift` | App entry point, font registration, UIKit bar appearance, orientation lock |
| `ContentView.swift` | Root `TabView` (Progress / Timer / Settings), holds `AppState` (appearance) |
| `HomeView.swift` | Progress tab: timer cards, add/edit sheets, color grid picker |
| `TimerView.swift` | Timer tab: setup form, running countdown, controls, notifications, Live Activity start/update |
| `ProgressBarView.swift` | Shared progress bar |
| `AppearanceView.swift` | Settings tab: appearance picker and "how to add a widget" instructions |
| `Theme.swift`* | Theme palettes, `ThemePicker` dropdown, `.themed()` / `.themedList()` modifiers |
| `AccentColors.swift`* | Contrast helpers (`readableAccent`, `labelColor`, `progressTrackColor`) |
| `SharedSettings.swift`* | Data models (`ProgressTimer`, `DayBoundaries`, `DisplayMode`) and the App Group `UserDefaults` wrapper |
| `TimerActivity.swift`* | `TimerActivityAttributes` and countdown formatting |
| `PaperMono.swift`* | Font registration and `Font.paperMono` helpers |

\* Also compiled into the widget extension.

### Widget extension (`DayProgressWidget/`)

| File | Responsibility |
|---|---|
| `DayProgressWidgetBundle.swift` | Registers the home widget, lock screen widget, and Live Activity |
| `DayProgressWidget.swift` | Home screen widget (small / medium / large) and the "Choose Progress Bar" widget configuration |
| `LockScreenWidget.swift` | Lock screen accessory widgets |
| `TimerLiveActivity.swift` | Lock screen and Dynamic Island UI for the running timer |

## How State Sharing Works

The app and widget extension don't talk to each other directly. Both read and write the same `UserDefaults(suiteName: "group.com.brandonchanfennimore.dayprogress")` through `SharedSettings.shared`. When the app changes a setting, it calls `WidgetCenter.shared.reloadAllTimelines()` so the widget picks it up.

Persisted keys: `displayMode`, `dayBoundaries`, `defaultTheme`, `customTimers`, `appTheme`. Timer tab settings (`timer.*`) live in the app's standard `UserDefaults`.

## Setup

1. Open `DayProgress.xcodeproj` in Xcode.
2. Give the app target and the widget extension target the **same App Group** entitlement (`group.com.brandonchanfennimore.dayprogress`, or your own; update `appGroupID` in `SharedSettings.swift` if you rename it).
3. Build and run on a simulator or device running iOS 17.6 or later.
4. To add a widget: long-press the home screen, tap **+**, search "Day Progress", and choose a size. (The Settings tab shows this too.)

## Notes for Future Work

- **The custom timer cap is hardcoded to 3** (`customTimers.count < 3` in `HomeView.swift`) with no UI explanation. If that's deliberate, add a comment; if not, revisit it.
- **Force-unwraps in `HomeView.swift`** (`cal.date(byAdding:...)!` when creating a new timer) are safe today because the inputs are constants, but watch them if that code grows.
- **No automated tests.** The contrast helpers in `AccentColors.swift` and the countdown formatting in `TimerActivity.swift` are the easiest places to start.
