import SwiftUI

/// Supplies the allowed orientations. Portrait everywhere, except
/// TimerView unlocks landscape while a timer is running.
final class AppDelegate: NSObject, UIApplicationDelegate {
    static var orientationLock: UIInterfaceOrientationMask = .portrait

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.orientationLock
    }
}

@main
struct DayProgressApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        PaperMono.register()
        // System bars ignore SwiftUI's .font, so style them through UIKit
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: PaperMono.uiFont(.bold, size: 34, relativeTo: .largeTitle, maxSize: 44)] // "Day Progress" still fits at the largest sizes
        UINavigationBar.appearance().titleTextAttributes = [.font: PaperMono.uiFont(.semibold, size: 17, relativeTo: .headline)]
        let tabBar = UITabBarAppearance()
        tabBar.configureWithDefaultBackground()
        for item in [tabBar.stackedLayoutAppearance, tabBar.inlineLayoutAppearance, tabBar.compactInlineLayoutAppearance] {
            item.normal.titleTextAttributes = [.font: PaperMono.uiFont(.medium, size: 10)]
            item.selected.titleTextAttributes = [.font: PaperMono.uiFont(.medium, size: 10)]
        }
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar
        UISegmentedControl.appearance().setTitleTextAttributes([.font: PaperMono.uiFont(.medium, size: 13, relativeTo: .footnote)], for: .normal)
        // Tab labels stay fixed like the system's; iOS shows the Large Content Viewer on long-press instead
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
