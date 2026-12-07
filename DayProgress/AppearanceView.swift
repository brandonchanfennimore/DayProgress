import SwiftUI

struct AppearanceView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                Section("App Appearance") {
                    Picker("Appearance", selection: $appState.appearance) {
                        ForEach(AppAppearance.allCases, id: \.self) { a in
                            Text(a.label).tag(a)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("How to Add Widgets") {
                    Label("Long-press your home screen", systemImage: "hand.tap")
                    Label("Tap the + button (top left)", systemImage: "plus.circle")
                    Label("Search \"Day Progress\"", systemImage: "magnifyingglass")
                    Label("Choose a widget size", systemImage: "rectangle.grid.2x2")
                    Label("For lock screen: Settings → Wallpaper → Customize", systemImage: "lock")
                }
                .font(.paperMono(.subheadline))
                .foregroundColor(.secondary)
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    AppearanceView()
        .environmentObject(AppState())
}//
//  AppearanceView.swift
//  DayProgress
//
//  Created by Brandon Chan Fennimore on 6/13/26.
//

