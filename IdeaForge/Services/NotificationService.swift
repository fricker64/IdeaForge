import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        return granted ?? false
    }

    // MARK: - Daily Review

    func scheduleDailyReview(hour: Int = 20, minute: Int = 0) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["ideaforge.daily.review"])

        let content = UNMutableNotificationContent()
        content.title = "Time to review your ideas"
        content.body = "Open IdeaForge to explore what you can build next."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "ideaforge.daily.review", content: content, trigger: trigger)
        center.add(request)
    }

    // MARK: - Priority Idea Reminder

    func schedulePriorityReminder(for idea: Idea, intervalHours: Int = 8) {
        let center = UNUserNotificationCenter.current()
        let id = "ideaforge.priority.\(idea.id.uuidString)"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "Priority idea: \(idea.title)"
        content.body = "You marked this as a priority. Ready to make progress?"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(intervalHours * 3600),
            repeats: true
        )
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelPriorityReminder(for idea: Idea) {
        let id = "ideaforge.priority.\(idea.id.uuidString)"
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
