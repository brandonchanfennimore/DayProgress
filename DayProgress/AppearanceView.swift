import SwiftUI

struct AppearanceView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ThemePicker(title: "App Theme", selection: $appState.themeID)
                }
                .listRowBackground(appState.theme.rowBackground)

                Section("How to Add Widgets") {
                    Label("Long-press your home screen", systemImage: "hand.tap")
                    Label("Tap the + button (top left)", systemImage: "plus.circle")
                    Label("Search “Day Progress”", systemImage: "magnifyingglass")
                    Label("Choose a widget size", systemImage: "rectangle.grid.2x2")
                    Label("For lock screen: Settings → Wallpaper → Customize", systemImage: "lock")
                }
                .font(.paperMono(.subheadline))
                .foregroundStyle(.secondary)
                .listRowBackground(appState.theme.rowBackground)
            }
            .themedList(appState.theme)
            .navigationTitle("Settings")
            .toolbarTitleDisplayMode(.inlineLarge) // title sits in the bar, no empty band above it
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

