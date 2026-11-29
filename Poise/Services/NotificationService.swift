import Foundation
import UserNotifications

/// Native macOS notifications. Respects whatever the user allows in System Settings.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationService()

    func setUp() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    func sendPostureReminder() {
        let content = UNMutableNotificationContent()
        content.title = "Check your posture"
        content.body = "Your head has drifted from your neutral position."
        let request = UNNotificationRequest(identifier: "poise.posture", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    // Show the banner even though Poise counts as the active app while its popover is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner]
    }
}
