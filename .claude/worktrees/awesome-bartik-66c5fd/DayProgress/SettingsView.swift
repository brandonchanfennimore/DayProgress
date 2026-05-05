import SwiftUI
import Combine
import WidgetKit

struct SettingsView: View {
    @State private var displayMode: DisplayMode = SharedSettings.shared.displayMode
    @State private var boundaries: DayBoundaries = SharedSettings.shared.dayBoundaries
    @State private var selectedAccent: String = SharedSettings.shared.accentColorName

    // Custom color
    @State private var customRed: Double = SharedSettings.shared.customColorComponents?.red ?? 1.0
    @State private var customGreen: Double = SharedSettings.shared.customColorComponents?.green ?? 0.0
    @State private var customBlue: Double = SharedSettings.shared.customColorComponents?.blue ?? 0.0
    @State private var hasCustomColor: Bool = SharedSettings.shared.customColorComponents != nil
    @State private var showingColorPicker = false

    // Live preview
    @State private var currentProgress: DayProgress = SharedSettings.currentProgress()

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                // MARK: - Live Preview
                Section {
                    VStack(spacing: 8) {
                        Text("Today's Progress")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        ProgressBarView(
                            progress: currentProgress,
                            displayMode: displayMode,
                            color: widgetAccent(for: selectedAccent)
                        )
                        .frame(height: 60)
                    }
                    .padding(.vertical, 4)
                }

                // MARK: - Display Mode
                Section("Widget Display") {
                    Picker("Show", selection: $displayMode) {
                        ForEach(DisplayMode.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: displayMode) {
                        SharedSettings.shared.displayMode = displayMode
                        reloadWidgets()
                    }
                }

                // MARK: - Day Boundaries
                Section("Day Start & End") {
                    HStack {
                        Text("Start")
                        Spacer()
                        TimePicker(hour: $boundaries.startHour, minute: $boundaries.startMinute)
                    }
                    HStack {
                        Text("End")
                        Spacer()
                        TimePicker(hour: $boundaries.endHour, minute: $boundaries.endMinute)
                    }

                    Text("Track progress between these times. Default is midnight to 11:59 PM (full day).")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .onChange(of: boundaries.startHour) { saveBoundaries() }
                .onChange(of: boundaries.startMinute) { saveBoundaries() }
                .onChange(of: boundaries.endHour) { saveBoundaries() }
                .onChange(of: boundaries.endMinute) { saveBoundaries() }

                // MARK: - Accent Color
                Section("Accent Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(accentColorOptions) { option in
                            Circle()
                                .fill(option.color)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedAccent == option.id ? 3 : 0)
                                        .padding(-3)
                                )
                                .onTapGesture {
                                    selectedAccent = option.id
                                    SharedSettings.shared.accentColorName = option.id
                                    reloadWidgets()
                                }
                        }

                        // Custom color cell
                        ZStack {
                            if hasCustomColor {
                                Circle()
                                    .fill(Color(red: customRed, green: customGreen, blue: customBlue))
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.primary, lineWidth: selectedAccent == "custom" ? 3 : 0)
                                            .padding(-3)
                                    )
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .shadow(radius: 1)
                            } else {
                                Circle()
                                    .strokeBorder(Color.secondary, style: StrokeStyle(lineWidth: 2, dash: [4]))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .onTapGesture {
                            showingColorPicker = true
                        }
                    }
                    .padding(.vertical, 4)
                }
                .sheet(isPresented: $showingColorPicker) {
                    ColorPickerSheet(
                        red: $customRed,
                        green: $customGreen,
                        blue: $customBlue
                    ) {
                        hasCustomColor = true
                        SharedSettings.shared.customColorComponents = (customRed, customGreen, customBlue)
                        selectedAccent = "custom"
                        SharedSettings.shared.accentColorName = "custom"
                        reloadWidgets()
                    }
                    .presentationDetents([.medium])
                }

                // MARK: - Instructions
                Section("How to Add Widgets") {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Long-press your home screen", systemImage: "hand.tap")
                        Label("Tap the + button (top left)", systemImage: "plus.circle")
                        Label("Search \"Day Progress\"", systemImage: "magnifyingglass")
                        Label("Choose a widget size", systemImage: "rectangle.grid.2x2")
                        Label("For lock screen: Settings → Wallpaper → Customize", systemImage: "lock")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Day Progress")
            .onReceive(timer) { _ in
                currentProgress = SharedSettings.currentProgress()
            }
        }
    }

    private func saveBoundaries() {
        SharedSettings.shared.dayBoundaries = boundaries
        reloadWidgets()
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - Progress Bar View (Reused in app + widgets)
struct ProgressBarView: View {
    let progress: DayProgress
    let displayMode: DisplayMode
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.3))

                    RoundedRectangle(cornerRadius: 8)
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(progress.percentage))
                }
            }
            .frame(height: 20)

            // Labels
            HStack {
                if displayMode == .percentageOnly || displayMode == .both {
                    Text(progress.percentageText)
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                }

                Spacer()

                if displayMode == .timeRemaining || displayMode == .both {
                    Text(progress.timeRemainingText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Simple Time Picker
struct TimePicker: View {
    @Binding var hour: Int
    @Binding var minute: Int

    var body: some View {
        HStack(spacing: 2) {
            Picker("", selection: $hour) {
                ForEach(0..<24, id: \.self) { h in
                    Text(String(format: "%02d", h)).tag(h)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: 60, height: 80)
            .clipped()

            Text(":")

            Picker("", selection: $minute) {
                ForEach(0..<60, id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: 60, height: 80)
            .clipped()
        }
    }
}

// MARK: - Custom Color Picker Sheet
struct ColorPickerSheet: View {
    @Binding var red: Double
    @Binding var green: Double
    @Binding var blue: Double
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Circle()
                    .fill(Color(red: red, green: green, blue: blue))
                    .frame(width: 80, height: 80)
                    .shadow(radius: 4)

                VStack(spacing: 16) {
                    ColorSliderRow(label: "R", value: $red, trackColor: .red)
                    ColorSliderRow(label: "G", value: $green, trackColor: .green)
                    ColorSliderRow(label: "B", value: $blue, trackColor: .blue)
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top, 24)
            .navigationTitle("Custom Color")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onDone()
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ColorSliderRow: View {
    let label: String
    @Binding var value: Double
    let trackColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(.body, design: .monospaced))
                .fontWeight(.semibold)
                .frame(width: 16)
            Slider(value: $value)
                .tint(trackColor)
            Text("\(Int(value * 255))")
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

#Preview {
    SettingsView()
}
