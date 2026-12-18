import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        Task { @MainActor in Scheduler.shared.registerCategories() }
        return true
    }

    // Mostra a notificação mesmo com o app aberto.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    // Botão "Tomei" da notificação (ou toque nela).
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        guard response.actionIdentifier == Scheduler.takenAction,
              let medString = info["medID"] as? String,
              let medID = UUID(uuidString: medString) else { return }
        let doseKey = info["doseKey"] as? String
        await MainActor.run {
            Store.shared.markTaken(medID: medID, doseKey: doseKey)
        }
    }
}

@main
struct RemedioApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = Store.shared
    @StateObject private var scheduler = Scheduler.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(scheduler)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await scheduler.refreshAuthorizationState()
                    scheduler.rescheduleAll()
                    await scheduler.updateBadge()
                }
            }
        }
    }
}
