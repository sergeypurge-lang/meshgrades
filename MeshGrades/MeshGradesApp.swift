import SwiftUI
import UIKit
import BackgroundTasks
import UserNotifications

// MARK: - App delegate (background fetch + notification delegate)

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationManager.shared

        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.meshgrades.sync", using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor in
                GradeStore.shared.handleBackgroundTask(refreshTask)
            }
        }
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        GradeStore.shared.scheduleBackgroundSync()
    }
}

// MARK: - App entry

@main
struct MeshGradesApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var theme = ThemeManager()
    @StateObject private var store = GradeStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(theme)
                .environmentObject(store)
                .tint(theme.current.accent)
                .preferredColorScheme(theme.current.isDark ? .dark : .light)
        }
    }
}
