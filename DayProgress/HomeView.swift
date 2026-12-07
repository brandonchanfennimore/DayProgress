import SwiftUI
import WidgetKit
import Combine

// MARK: - Home View

struct HomeView: View {
    // Default Day Progress
    @State private var defaultAccent: String = SharedSettings.shared.accentColorName
    @State private var defaultCustomColors: [CustomColor] = SharedSettings.shared.customColors
    @State private var defaultDisplayMode: DisplayMode = SharedSettings.shared.displayMode
    @State private var editingDefault = false

    // Custom timers
    @State private var customTimers: [ProgressTimer] = SharedSettings.shared.customTimers
    @State private var draftTimer: ProgressTimer? = nil
    @State private var draftOriginalIndex: Int? = nil

    var defaultColor: Color { widgetAccent(for: defaultAccent) }

    // Converts "custom_0" → "custom" for the edit sheet's color grid
    var defaultAccentForPicker: String {
        defaultAccent.hasPrefix("custom_") ? "custom" : defaultAccent
    }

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
                            color: defaultColor,
                            displayMode: defaultDisplayMode,
                            onEdit: { editingDefault = true }
                        )

                        // Custom timer cards
                        ForEach(Array(customTimers.enumerated()), id: \.element.id) { index, timer in
                            TimerCard(
                                title: timer.name,
                                progress: timer.dayProgress(at: now),
                                color: timerAccentColor(colorName: timer.accentColorName, customColor: timer.customColor),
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
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Day Progress")
        }
        // Default Day Progress edit sheet
        .sheet(isPresented: $editingDefault) {
            DefaultTimerEditSheet(
                accentColorName: defaultAccentForPicker,
                customColor: defaultCustomColors.first,
                displayMode: defaultDisplayMode
            ) { accent, customColor, mode in
                // Map "custom" back to "custom_0" for widget compatibility
                let widgetName = (accent == "custom") ? "custom_0" : accent
                defaultAccent = widgetName
                defaultCustomColors = customColor.map { [$0] } ?? []
                defaultDisplayMode = mode
                SharedSettings.shared.accentColorName = widgetName
                SharedSettings.shared.customColors = defaultCustomColors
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
    let color: Color
    let displayMode: DisplayMode
    let onEdit: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(title)
                    .font(.paperMono(.headline))
                Spacer()
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(8)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Circle())
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Edit \(title)")
            }

            ProgressBarView(progress: progress, displayMode: displayMode, color: color)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(progress.percentageText) done, \(progress.timeRemainingText)")
        .accessibilityAction(named: "Edit", onEdit)
        .accessibilityAction { onEdit() } // double-tap edits
        // Layered soft shadows in light mode; dark mode relies on the lighter surface instead
        .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.04), radius: 1, x: 0, y: 1)
        .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.06), radius: 12, x: 0, y: 4)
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
                        .foregroundColor(.secondary)
                }
                Text("Add Timer")
                    .font(.paperMono(.subheadline))
                    .foregroundColor(.secondary)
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

// MARK: - Color Grid Picker (7 presets + 1 custom)

struct ColorGridPicker: View {
    @Binding var selectedColorName: String
    @Binding var customColor: CustomColor?

    /// Bridges the system ColorPicker to the stored RGB custom color; picking one selects it.
    private var customBinding: Binding<Color> {
        Binding(
            get: { customColor.map { Color(red: $0.red, green: $0.green, blue: $0.blue) } ?? .cyan },
            set: { color in
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
                customColor = CustomColor(red: Double(r), green: Double(g), blue: Double(b))
                selectedColorName = "custom"
            }
        )
    }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
            ForEach(accentColorOptions) { option in
                Button { selectedColorName = option.id } label: {
                    Circle()
                        .fill(option.color)
                        .frame(width: 44, height: 44)
                        .overlay(selectionRing(selectedColorName == option.id))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(option.label)
                .accessibilityAddTraits(selectedColorName == option.id ? .isSelected : [])
            }

            // System color picker (eyedropper, grid, spectrum, sliders, VoiceOver support built in)
            ColorPicker("Custom color", selection: customBinding, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 44, height: 44)
                .overlay(selectionRing(selectedColorName == "custom").allowsHitTesting(false))
                .accessibilityLabel("Custom color")
                .accessibilityAddTraits(selectedColorName == "custom" ? .isSelected : [])
        }
    }

    private func selectionRing(_ selected: Bool) -> some View {
        Circle()
            .stroke(Color.primary, lineWidth: selected ? 3 : 0)
            .padding(-3)
    }
}

// MARK: - Default Timer Edit Sheet

struct DefaultTimerEditSheet: View {
    @State private var accentColorName: String
    @State private var customColor: CustomColor?
    @State private var displayMode: DisplayMode

    let onSave: (String, CustomColor?, DisplayMode) -> Void
    @Environment(\.dismiss) private var dismiss

    init(accentColorName: String, customColor: CustomColor?, displayMode: DisplayMode,
         onSave: @escaping (String, CustomColor?, DisplayMode) -> Void) {
        _accentColorName = State(initialValue: accentColorName)
        _customColor = State(initialValue: customColor)
        _displayMode = State(initialValue: displayMode)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            List {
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
                    .foregroundColor(.secondary)
                }

                // Color picker
                Section("Accent Color") {
                    ColorGridPicker(selectedColorName: $accentColorName, customColor: $customColor)
                        .padding(.vertical, 6)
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
            .navigationTitle("Time Left Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(accentColorName, customColor, displayMode)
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
                .foregroundColor(.secondary)
            Image(systemName: "lock.fill")
                .foregroundColor(.secondary)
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

    /// Needs a name and an end after the start, otherwise the card would sit at 0% forever.
    private var isValid: Bool {
        !timer.name.trimmingCharacters(in: .whitespaces).isEmpty && timer.endDate > timer.startDate
    }

    var body: some View {
        NavigationStack {
            List {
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

                // Color
                Section("Accent Color") {
                    ColorGridPicker(
                        selectedColorName: $timer.accentColorName,
                        customColor: $timer.customColor
                    )
                    .padding(.vertical, 6)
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

