import SwiftUI
import WidgetKit
import Combine

// MARK: - Home View

struct HomeView: View {
    // Default Day Progress
    @State private var defaultThemeID: String = SharedSettings.shared.defaultThemeID
    @State private var defaultDisplayMode: DisplayMode = SharedSettings.shared.displayMode
    @State private var editingDefault = false

    // Custom timers
    @State private var customTimers: [ProgressTimer] = SharedSettings.shared.customTimers
    @State private var draftTimer: ProgressTimer? = nil
    @State private var draftOriginalIndex: Int? = nil

    @Environment(\.appTheme) private var appTheme

    var body: some View {
        NavigationStack {
            ScrollView {
                // Ticks once a second, only while this tab is on screen
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let now = context.date
                    VStack(spacing: 16) {
                        // Default Day Progress card
                        TimerCard(
                            title: "Time Left Today",
                            progress: SharedSettings.currentProgress(at: now),
                            theme: Theme.named(defaultThemeID),
                            displayMode: defaultDisplayMode,
                            onEdit: { editingDefault = true }
                        )

                        // Custom timer cards
                        ForEach(Array(customTimers.enumerated()), id: \.element.id) { index, timer in
                            TimerCard(
                                title: timer.name,
                                progress: timer.dayProgress(at: now),
                                theme: Theme.named(timer.themeID),
                                displayMode: timer.displayMode,
                                onEdit: {
                                    draftTimer = timer
                                    draftOriginalIndex = index
                                }
                            )
                        }

                        // Add timer card (max 3 custom timers)
                        if customTimers.count < 3 {
                            AddTimerCard {
                                let cal = Calendar.current
                                let today = cal.startOfDay(for: Date())
                                let start = cal.date(byAdding: .hour, value: 9,  to: today)!
                                let end   = cal.date(byAdding: .hour, value: 17, to: today)!
                                draftTimer = ProgressTimer(name: "New Timer", startDate: start, endDate: end)
                                draftOriginalIndex = nil
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .background(appTheme.background.ignoresSafeArea())
            .foregroundStyle(appTheme.text)
            .navigationTitle("Day Progress")
            .toolbarTitleDisplayMode(.inlineLarge) // title sits in the bar, no empty band above it
        }
        // Default Day Progress edit sheet
        .sheet(isPresented: $editingDefault) {
            DefaultTimerEditSheet(themeID: defaultThemeID, displayMode: defaultDisplayMode) { themeID, mode in
                defaultThemeID = themeID
                defaultDisplayMode = mode
                SharedSettings.shared.defaultThemeID = themeID
                SharedSettings.shared.displayMode = mode
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        // Custom timer edit sheet
        .sheet(
            isPresented: Binding(
                get: { draftTimer != nil },
                set: { if !$0 { draftTimer = nil } }
            )
        ) {
            if draftTimer != nil {
                CustomTimerEditSheet(
                    timer: Binding(
                        get: { draftTimer! },
                        set: { draftTimer = $0 }
                    ),
                    isNew: draftOriginalIndex == nil,
                    onSave: {
                        guard let t = draftTimer else { return }
                        if let idx = draftOriginalIndex {
                            customTimers[idx] = t
                        } else {
                            customTimers.append(t)
                        }
                        SharedSettings.shared.customTimers = customTimers
                        WidgetCenter.shared.reloadAllTimelines()
                    },
                    onDelete: {
                        if let idx = draftOriginalIndex {
                            customTimers.remove(at: idx)
                            SharedSettings.shared.customTimers = customTimers
                            WidgetCenter.shared.reloadAllTimelines()
                        }
                    }
                )
            }
        }
    }
}

// MARK: - Timer Card

struct TimerCard: View {
    let title: String
    let progress: DayProgress
    let theme: Theme
    let displayMode: DisplayMode
    let onEdit: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    private var isDark: Bool { (theme.scheme ?? colorScheme) == .dark }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(title)
                    .font(.paperMono(.headline))
                Spacer()
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 30)
                        .background(theme.text.opacity(0.1))
                        .clipShape(Circle())
                }
                // 44pt hit area without letting it inflate the card's top/right padding
                .padding(7)
                .contentShape(Rectangle())
                .padding(-7)
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Edit \(title)")
            }

            ProgressBarView(progress: progress, displayMode: displayMode, color: theme.accent)
        }
        .padding(16)
        .background(theme.surface)
        .themed(theme) // each card wears its own theme, independent of the app theme
        .cornerRadius(16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(progress.percentageText) done, \(progress.timeRemainingText)")
        .accessibilityAction(named: "Edit", onEdit)
        .accessibilityAction { onEdit() } // double-tap edits
        // Layered soft shadows in light mode; dark mode relies on the lighter surface instead
        .shadow(color: .black.opacity(isDark ? 0 : 0.04), radius: 1, x: 0, y: 1)
        .shadow(color: .black.opacity(isDark ? 0 : 0.06), radius: 12, x: 0, y: 4)
    }
}

// MARK: - Add Timer Card

struct AddTimerCard: View {
    let onAdd: () -> Void

    var body: some View {
        Button(action: onAdd) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .strokeBorder(
                            Color.secondary.opacity(0.6),
                            style: StrokeStyle(lineWidth: 2, dash: [4])
                        )
                        .frame(width: 40, height: 40)
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Text("Add Timer")
                    .font(.paperMono(.subheadline))
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 100)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        Color.secondary.opacity(0.5),
                        style: StrokeStyle(lineWidth: 2, dash: [8])
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

// MARK: - Pressable Button Style

/// Plain button that scales to 0.97 while pressed, so custom buttons still give touch feedback.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            // Critically damped spring: instant on press, interruptible if released mid-animation
            .animation(.spring(response: 0.25, dampingFraction: 1), value: configuration.isPressed)
    }
}

// MARK: - Default Timer Edit Sheet

struct DefaultTimerEditSheet: View {
    @State private var themeID: String
    @State private var displayMode: DisplayMode

    let onSave: (String, DisplayMode) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var appTheme

    init(themeID: String, displayMode: DisplayMode, onSave: @escaping (String, DisplayMode) -> Void) {
        _themeID = State(initialValue: themeID)
        _displayMode = State(initialValue: displayMode)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                    // Locked fields
                    Section {
                        lockedRow(label: "Name", value: "Time Left Today")
                        lockedRow(label: "Tracks", value: "Full Day")
                    } footer: {
                        HStack(spacing: 4) {
                            Image(systemName: "lock.fill")
                            Text("These settings are fixed for the default Day Progress timer.")
                        }
                        .font(.paperMono(.caption))
                        .foregroundStyle(.secondary)
                    }

                    Section {
                        ThemePicker(title: "Theme", selection: $themeID)
                    } footer: {
                        Text("Also used by widgets showing this progress bar.")
                    }

                    // Display mode
                    Section("Display") {
                        Picker("Show", selection: $displayMode) {
                            ForEach(DisplayMode.allCases, id: \.self) { mode in
                                Text(mode.shortLabel).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .listRowBackground(appTheme.rowBackground)
            }
            .themedList(appTheme)
            .navigationTitle("Time Left Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(themeID, displayMode)
                        dismiss()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func lockedRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
            Image(systemName: "lock.fill")
                .foregroundStyle(.secondary)
                .font(.paperMono(.caption))
        }
    }
}

// MARK: - Custom Timer Edit Sheet

struct CustomTimerEditSheet: View {
    @Binding var timer: ProgressTimer
    let isNew: Bool
    let onSave: () -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var appTheme

    /// Needs a name and an end after the start, otherwise the card would sit at 0% forever.
    private var isValid: Bool {
        !timer.name.trimmingCharacters(in: .whitespaces).isEmpty && timer.endDate > timer.startDate
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                    // Name
                    Section("Name") {
                        TextField("Timer name", text: $timer.name)
                    }

                    // Schedule
                    Section {
                        DatePicker("Start", selection: $timer.startDate)
                        DatePicker("End", selection: $timer.endDate)
                    } header: {
                        Text("Schedule")
                    } footer: {
                        if timer.endDate <= timer.startDate {
                            Text("End must be after start.")
                                .foregroundStyle(.red)
                        }
                    }

                    Section {
                        ThemePicker(title: "Theme", selection: $timer.themeID)
                    } footer: {
                        Text("Also used by widgets showing this progress bar.")
                    }

                    // Display mode
                    Section("Display") {
                        Picker("Show", selection: $timer.displayMode) {
                            ForEach(DisplayMode.allCases, id: \.self) { mode in
                                Text(mode.shortLabel).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // Delete (not shown for brand-new timers)
                    if !isNew {
                        Section {
                            Button(role: .destructive) {
                                onDelete()
                                dismiss()
                            } label: {
                                HStack {
                                    Spacer()
                                    Text("Delete Timer")
                                    Spacer()
                                }
                            }
                        }
                    }
                }
                .listRowBackground(appTheme.rowBackground)
            }
            .themedList(appTheme)
            .navigationTitle(isNew ? "New Timer" : timer.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        timer.name = timer.name.trimmingCharacters(in: .whitespaces)
                        onSave()
                        dismiss()
                    }
                    .disabled(!isValid)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    HomeView()
}//
//  HomeView.swift
//  DayProgress
//
//  Created by Brandon Chan Fennimore on 6/13/26.
//

