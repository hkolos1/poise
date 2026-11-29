import Foundation
import os
import UserNotifications

/// Native macOS notifications. Respects whatever the user allows in System Settings.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationService()
    private let log = Logger(subsystem: "dev.hkolos.poise", category: "notifications")

    func setUp() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { [log] granted, error in
            log.notice("authorization granted=\(granted) error=\(String(describing: error), privacy: .public)")
        }
    }

    func sendPostureReminder() {
        let content = UNMutableNotificationContent()
        content.title = "Check your posture"
        content.body = "Your head has drifted from your neutral position."
        let request = UNNotificationRequest(identifier: "poise.posture", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { [log] error in
            log.notice("posture reminder sent error=\(String(describing: error), privacy: .public)")
        }
    }

    // Show the banner even though Poise counts as the active app while its popover is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner]
    }
}
