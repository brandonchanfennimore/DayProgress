import SwiftUI
import ActivityKit

// MARK: - Timer View

struct TimerView: View {
    // Setup
    @State private var hours = 0
    @State private var minutes = 5
    @State private var seconds = 0
    @State private var colorName = "green"
    @State private var customColor: CustomColor?
    @State private var showMilliseconds = false
    @State private var showProgressBar = true

    // Running state: endDate while counting, pausedRemaining while paused, both nil when idle
    @State private var endDate: Date?
    @State private var pausedRemaining: TimeInterval?
    @State private var activity: Activity<TimerActivityAttributes>?

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isActive: Bool { endDate != nil || pausedRemaining != nil }
    private var color: Color { timerAccentColor(colorName: colorName, customColor: customColor) }
    private var duration: TimeInterval { TimeInterval(hours * 3600 + minutes * 60 + seconds) }

    var body: some View {
        Group {
            if isActive { runningView } else { setupView }
        }
        // Keep the screen on while the Timer tab is open
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            allowRotation(isActive)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            allowRotation(false)
        }
        // Rotation only while a timer is running
        .onChange(of: isActive) { _, active in allowRotation(active) }
        // Clean up Live Activities left over if the app was quit mid-timer
        .task {
            guard activity == nil, !isActive else { return }
            for leftover in Activity<TimerActivityAttributes>.activities {
                await leftover.end(nil, dismissalPolicy: .immediate)
            }
        }
        // Finish when the countdown reaches zero
        .task(id: endDate) {
            guard let end = endDate else { return }
            try? await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            stop()
        }
    }

    // MARK: Setup

    private var setupView: some View {
        NavigationStack {
            List {
                Section("Duration") {
                    HStack(spacing: 0) {
                        wheel("hr", selection: $hours, range: 0..<24)
                        wheel("min", selection: $minutes, range: 0..<60)
                        wheel("sec", selection: $seconds, range: 0..<60)
                    }
                    .frame(height: 160)
                }

                Section("Accent Color") {
                    ColorGridPicker(selectedColorName: $colorName, customColor: $customColor)
                        .padding(.vertical, 6)
                }

                Section {
                    Toggle("Show Milliseconds", isOn: $showMilliseconds)
                    Toggle("Show Progress Bar", isOn: $showProgressBar)
                }

                Section {
                    Button(action: start) {
                        Text("Start")
                            .font(.paperMono(.body, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(duration == 0)
                }
            }
            .navigationTitle("Timer")
        }
    }

    private func wheel(_ label: String, selection: Binding<Int>, range: Range<Int>) -> some View {
        Picker(label, selection: selection) {
            ForEach(range, id: \.self) { Text("\($0) \(label)").tag($0) }
        }
        .pickerStyle(.wheel)
    }

    // MARK: Running

    private var runningView: some View {
        NavigationStack {
            VStack {
                Spacer()
                TimelineView(.animation(minimumInterval: showMilliseconds ? nil : 0.1, paused: pausedRemaining != nil)) { context in
                    let left = remaining(at: context.date)
                    VStack(spacing: 24) {
                        CountdownDisplay(
                            remaining: left,
                            milliseconds: showMilliseconds,
                            vertical: verticalSizeClass != .compact, // compact height = landscape
                            color: color
                        )
                        if showProgressBar {
                            // Fills up as time elapses, same bar as the Home tab
                            ProgressBarView(
                                progress: DayProgress(percentage: 1 - left / duration, timeRemainingSeconds: Int(left)),
                                displayMode: .percentageOnly,
                                color: color
                            )
                        }
                    }
                }
                Spacer()
                HStack(spacing: 16) {
                    Button(action: togglePause) {
                        Text(pausedRemaining == nil ? "Pause" : "Resume")
                            .font(.paperMono(.body, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(color)

                    Button(role: .destructive, action: stop) {
                        Text("Stop")
                            .font(.paperMono(.body, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
            }
            .padding()
            .toolbar(.hidden, for: .navigationBar)
            // Landscape: hide the tab bar for a full-screen timer
            .toolbar(verticalSizeClass == .compact ? .hidden : .visible, for: .tabBar)
        }
    }

    private func allowRotation(_ allowed: Bool) {
        AppDelegate.orientationLock = allowed ? .allButUpsideDown : .portrait
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        // Snap back to portrait if the timer stops while sideways
        if !allowed { scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) }
    }

    private func remaining(at date: Date) -> TimeInterval {
        pausedRemaining ?? max(0, (endDate ?? date).timeIntervalSince(date))
    }

    // MARK: Actions

    private func start() {
        let end = Date().addingTimeInterval(duration)
        endDate = end
        pausedRemaining = nil
        startActivity(endDate: end)
    }

    private func togglePause() {
        if let paused = pausedRemaining {
            endDate = Date().addingTimeInterval(paused)
            pausedRemaining = nil
        } else {
            pausedRemaining = remaining(at: Date())
            endDate = nil
        }
        updateActivity()
    }

    private func stop() {
        endDate = nil
        pausedRemaining = nil
        let finished = activity
        activity = nil
        Task { await finished?.end(nil, dismissalPolicy: .immediate) }
    }

    // MARK: Live Activity

    private var activityState: TimerActivityAttributes.ContentState {
        .init(endDate: endDate ?? Date().addingTimeInterval(pausedRemaining ?? 0), pausedRemaining: pausedRemaining)
    }

    private func startActivity(endDate: Date) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        let attributes = TimerActivityAttributes(
            red: r, green: g, blue: b, showMilliseconds: showMilliseconds,
            showProgressBar: showProgressBar, duration: duration
        )
        activity = try? Activity.request(
            attributes: attributes,
            content: .init(state: activityState, staleDate: endDate)
        )
    }

    private func updateActivity() {
        guard let activity else { return }
        let content = ActivityContent(state: activityState, staleDate: endDate)
        Task { await activity.update(content) }
    }
}

// MARK: - Countdown Display

/// Portrait: units stacked vertically. Landscape: one horizontal line.
struct CountdownDisplay: View {
    let remaining: TimeInterval
    let milliseconds: Bool
    let vertical: Bool
    let color: Color

    var body: some View {
        let parts = countdownUnits(remaining, milliseconds: milliseconds)
        Group {
            if vertical {
                VStack(spacing: -10) {
                    ForEach(Array(parts.units.enumerated()), id: \.offset) { _, unit in
                        Text(unit).font(.paperMono(size: 150, weight: .bold))
                    }
                    if let fraction = parts.fraction {
                        Text(fraction).font(.paperMono(size: 60, weight: .bold))
                    }
                }
            } else {
                Text(countdownString(remaining, milliseconds: milliseconds))
                    .font(.paperMono(size: 200, weight: .bold))
            }
        }
        .monospacedDigit()
        .foregroundStyle(color)
        .lineLimit(1)
        .minimumScaleFactor(0.2)
    }
}

#Preview {
    TimerView()
}
