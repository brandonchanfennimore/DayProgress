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
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: PaperMono.uiFont(.bold, size: 34)]
        UINavigationBar.appearance().titleTextAttributes = [.font: PaperMono.uiFont(.semibold, size: 17)]
        let tabBar = UITabBarAppearance()
        tabBar.configureWithDefaultBackground()
        for item in [tabBar.stackedLayoutAppearance, tabBar.inlineLayoutAppearance, tabBar.compactInlineLayoutAppearance] {
            item.normal.titleTextAttributes = [.font: PaperMono.uiFont(.medium, size: 10)]
            item.selected.titleTextAttributes = [.font: PaperMono.uiFont(.medium, size: 10)]
        }
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar
        UISegmentedControl.appearance().setTitleTextAttributes([.font: PaperMono.uiFont(.medium, size: 13)], for: .normal)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
