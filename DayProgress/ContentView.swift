import SwiftUI
import Combine

// MARK: - App State

class AppState: ObservableObject {
    @Published var appearance: AppAppearance {
        didSet { SharedSettings.shared.appearance = appearance }
    }

    init() {
        appearance = SharedSettings.shared.appearance
    }
}

// ... rest of the file stays the same
// MARK: - Color Scheme helper

extension AppAppearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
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
        .preferredColorScheme(appState.appearance.colorScheme)
    }
}//
//  ContentView.swift
//  DayProgress
//
//  Created by Brandon Chan Fennimore on 6/13/26.
//

