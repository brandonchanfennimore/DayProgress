import SwiftUI
import ActivityKit
import UserNotifications

// MARK: - Timer View

struct TimerView: View {
    // Setup, remembered between launches
    @AppStorage("timer.hours") private var hours = 0
    @AppStorage("timer.minutes") private var minutes = 5
    @AppStorage("timer.seconds") private var seconds = 0
    @AppStorage("timer.themeID") private var themeID = Theme.system.id
    @AppStorage("timer.showMilliseconds") private var showMilliseconds = false
    @AppStorage("timer.showProgressBar") private var showProgressBar = true

    // Running state: endDate while counting, pausedRemaining while paused, both nil when idle
    @State private var endDate: Date?
    @State private var pausedRemaining: TimeInterval?
    @State private var activity: Activity<TimerActivityAttributes>?

    // Pause/Stop stay hidden until a tap, then hide again after 3s without touches
    @State private var controlsVisible = false
    @State private var lastTouch = Date()

    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.appTheme) private var appTheme
    @State private var notificationsDenied = false
    // Auto-hiding controls would be unreachable for VoiceOver / Switch Control users, so keep them shown
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    private var showControls: Bool { controlsVisible || voiceOverEnabled || switchControlEnabled }

    private var isActive: Bool { endDate != nil || pausedRemaining != nil }
    private var theme: Theme { Theme.named(themeID) }
    private var color: Color { theme.accent }
    private var duration: TimeInterval { TimeInterval(hours * 3600 + minutes * 60 + seconds) }

    var body: some View {
        Group {
            if isActive { runningView } else { setupView }
        }
        // Cross-fade between setup and countdown instead of a hard cut (fine with Reduce Motion too)
        .animation(.easeOut(duration: 0.25), value: isActive)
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
                .listRowBackground(appTheme.rowBackground)

                Section {
                    ThemePicker(title: "Theme", selection: $themeID)
                }
                .listRowBackground(appTheme.rowBackground)

                Section {
                    Toggle("Show Hundredths", isOn: $showMilliseconds)
                    Toggle("Show Progress Bar", isOn: $showProgressBar)
                }
                .listRowBackground(appTheme.rowBackground)

                Section {
                    Button(action: start) {
                        Text("Start")
                            .font(.paperMono(.body, weight: .semibold))
                            .foregroundStyle(labelColor(onFill: color))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(color)
                    .controlSize(.large)
                    .disabled(duration == 0)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } footer: {
                    if notificationsDenied {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notifications are off, so you won't be alerted when a timer ends in the background.")
                            Link("Turn On in Settings", destination: URL(string: UIApplication.openNotificationSettingsURLString)!)
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .themedList(appTheme)
            .navigationTitle("Timer")
            .toolbarTitleDisplayMode(.inlineLarge) // title sits in the bar, no empty band above it
            // Re-check on every return to the app (e.g. back from Settings)
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                notificationsDenied = settings.authorizationStatus == .denied
            }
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
            ZStack(alignment: .bottom) {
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
                // Centered; nudges up to make room while the controls are showing
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .offset(y: showControls ? -40 : 0)
                .animation(.easeInOut(duration: 0.25), value: showControls)
                // Destructive Stop on the left, primary Pause on the right, kept apart (Clock app layout)
                HStack(spacing: 48) {
                    Button(role: .destructive) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        stop()
                    } label: {
                        Text("Stop")
                            .font(.paperMono(.body, weight: .semibold))
                            .foregroundStyle(readableAccent(.red, for: theme.scheme ?? colorScheme, minContrast: 4.5))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(action: togglePause) {
                        Text(pausedRemaining == nil ? "Pause" : "Resume")
                            .font(.paperMono(.body, weight: .semibold))
                            .foregroundStyle(labelColor(onFill: color))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(color)
                }
                .controlSize(.large)
                .opacity(showControls ? 1 : 0)
                .allowsHitTesting(showControls)
                .animation(.easeOut(duration: showControls ? 0.25 : 0.2), value: showControls)
            }
            .padding()
            .background(theme.screenBackground.ignoresSafeArea())
            .themed(theme)
            .contentShape(Rectangle())
            // Any tap (buttons included) shows the controls and restarts the 3s countdown
            .simultaneousGesture(TapGesture().onEnded {
                controlsVisible = true
                lastTouch = Date()
            })
            .task(id: lastTouch) {
                try? await Task.sleep(for: .seconds(3))
                if !Task.isCancelled { controlsVisible = false }
            }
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
        controlsVisible = false
        // Haptics only on meaningful commits (start, stop, pause/resume); reaching zero has its own success haptic
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        startActivity(endDate: end)
        scheduleDoneNotification(in: duration)
    }

    private func togglePause() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if let paused = pausedRemaining {
            endDate = Date().addingTimeInterval(paused)
            pausedRemaining = nil
            scheduleDoneNotification(in: paused)
        } else {
            pausedRemaining = remaining(at: Date())
            endDate = nil
            cancelDoneNotification()
        }
        updateActivity()
    }

    private func stop() {
        cancelDoneNotification()
        endDate = nil
        pausedRemaining = nil
        let finished = activity
        activity = nil
        Task { await finished?.end(nil, dismissalPolicy: .immediate) }
    }

    // MARK: Notification

    private static let doneNotificationID = "timer.done"

    private func scheduleDoneNotification(in seconds: TimeInterval) {
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Timer done"
        content.body = "Your \(countdownString(duration, milliseconds: false)) timer has finished."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: Self.doneNotificationID,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        )
        let center = UNUserNotificationCenter.current()
        // Asks for permission on the first Start; later calls return the saved answer
        Task {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            try? await center.add(request)
        }
    }

    private func cancelDoneNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.doneNotificationID])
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
    @Environment(\.colorScheme) private var colorScheme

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
        .foregroundStyle(readableAccent(color, for: colorScheme))
        .lineLimit(1)
        .minimumScaleFactor(0.2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((Self.spoken.string(from: remaining.rounded(.up)) ?? "") + " remaining")
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// "5 minutes, 9 seconds"
    private static let spoken: DateComponentsFormatter = {
        let f = DateComponentsFormatter()
        f.unitsStyle = .full
        f.allowedUnits = [.hour, .minute, .second]
        return f
    }()
}

#Preview {
    TimerView()
}
