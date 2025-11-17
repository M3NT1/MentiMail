import Foundation
import UserNotifications

class NotificationManager {
    static let shared = NotificationManager()
    
    private init() {
        requestAuthorization()
    }
    
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            } else if let error = error {
                print("Notification permission error: \(error.localizedDescription)")
            }
        }
    }
    
    func notifyNewEmail(_ email: EmailMessage) {
        let content = UNMutableNotificationContent()
        content.title = email.sender.displayName
        content.subtitle = email.subject
        content.body = email.body.truncated(to: 100)
        content.sound = .default
        
        // Add priority badge
        if email.priority == .azonnali || email.priority == .surgos {
            content.badge = 1
        }
        
        let request = UNNotificationRequest(
            identifier: email.id.uuidString,
            content: content,
            trigger: nil // Immediate
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error.localizedDescription)")
            }
        }
    }
    
    func scheduleSnoozedEmailReminder(_ email: EmailMessage, at date: Date) {
        guard let snoozedUntil = email.snoozedUntil else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "Snooze lejárt"
        content.subtitle = email.subject
        content.body = "Email feladó: \(email.sender.displayName)"
        content.sound = .default
        
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: snoozedUntil)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: "snooze-\(email.id.uuidString)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule snooze reminder: \(error.localizedDescription)")
            }
        }
    }
    
    func cancelSnoozedReminder(for email: EmailMessage) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["snooze-\(email.id.uuidString)"]
        )
    }
}
