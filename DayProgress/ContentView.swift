import SwiftUI
import Combine

// MARK: - App State

class AppState: ObservableObject {
    @Published var themeID: String {
        didSet { SharedSettings.shared.appThemeID = themeID }
    }
    var theme: Theme { Theme.named(themeID) }

    init() {
        themeID = SharedSettings.shared.appThemeID
    }
}

extension EnvironmentValues {
    /// The app-wide theme chosen in Settings
    @Entry var appTheme: Theme = .system
}

// MARK: - Content View

struct ContentView: View {
    @StateObject private var appState = AppState()
    // Explicit selection so the Timer tab swapping setup/running views doesn't bounce back to Home
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Progress", systemImage: "chart.bar.fill")
                }
                .tag(0)

            TimerView()
                .tabItem {
                    Label("Timer", systemImage: "stopwatch.fill")
                }
                .tag(1)

            AppearanceView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .font(.paperMono(.body)) // default for any Text without its own font
        .environmentObject(appState)
        .environment(\.appTheme, appState.theme)
        .preferredColorScheme(appState.theme.scheme)
        .tint(appState.theme.tint)
    }
}//
//  ContentView.swift
//  DayProgress
//
//  Created by Brandon Chan Fennimore on 6/13/26.
//

