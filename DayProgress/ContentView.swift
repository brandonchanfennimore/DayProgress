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

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            TimerView()
                .tabItem {
                    Label("Timer", systemImage: "timer")
                }

            AppearanceView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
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

