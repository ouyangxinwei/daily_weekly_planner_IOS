import Foundation
import UserNotifications

enum ReminderAuthorization: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
}

/// Local reminders for plan `dueAt`. One pending notification per plan (identifier = plan ID).
/// `dueAt` is reminder / deadline time only; it never decides period membership.
@MainActor
protocol ReminderScheduling {
    func authorizationStatus() async -> ReminderAuthorization
    func requestAuthorization() async -> ReminderAuthorization
    func sync(_ plan: TaskItem) async
    func cancel(planID: UUID)
}

@MainActor
final class LocalReminderScheduler: ReminderScheduling {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> ReminderAuthorization {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return .authorized
        case .denied: return .denied
        default: return .notDetermined
        }
    }

    func requestAuthorization() async -> ReminderAuthorization {
        let current = await authorizationStatus()
        guard current == .notDetermined else { return current }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        return granted ? .authorized : .denied
    }

    /// Schedules, replaces or removes the reminder so it matches the plan's current state.
    func sync(_ plan: TaskItem) async {
        let identifier = plan.id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let dueAt = plan.dueAt, dueAt > .now, !plan.isArchived else { return }
        guard await authorizationStatus() == .authorized else { return }

        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.notes.isEmpty ? "Plan reminder" : plan.notes
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: dueAt)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    func cancel(planID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [planID.uuidString])
    }
}

/// No-op scheduler for tests and previews.
@MainActor
final class NoopReminderScheduler: ReminderScheduling {
    func authorizationStatus() async -> ReminderAuthorization { .notDetermined }
    func requestAuthorization() async -> ReminderAuthorization { .notDetermined }
    func sync(_ plan: TaskItem) async {}
    func cancel(planID: UUID) {}
}
