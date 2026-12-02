import Foundation
import SwiftData
import UIKit
import UserNotifications
import WidgetKit

@MainActor
enum BillActions {
    /// Save, then bring reminders and the widget in line with the store.
    static func changed(_ context: ModelContext) {
        try? context.save()
        let items = (try? context.fetch(FetchDescriptor<BillItem>())) ?? []
        Reminders.reschedule(items)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func togglePaid(_ item: BillItem, today: Date, context: ModelContext) {
        item.paidDueDate = item.isPaid(today: today) ? nil : item.currentDue(today: today)
        changed(context)
    }

    static func markPaid(itemID: UUID, due: Date) {
        let context = Store.shared.mainContext
        let descriptor = FetchDescriptor<BillItem>(predicate: #Predicate { $0.id == itemID })
        guard let item = try? context.fetch(descriptor).first else { return }
        item.paidDueDate = due
        changed(context)
    }
}

enum Reminders {
    static let categoryID = "BILL_DUE"
    static let markPaidAction = "MARK_PAID"

    static func registerCategories() {
        let markPaid = UNNotificationAction(identifier: markPaidAction, title: "Mark paid", options: [])
        let category = UNNotificationCategory(identifier: categoryID, actions: [markPaid], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func requestAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// One reminder per item, at 9:00 the day before its next unpaid due date. Replaces all pending reminders.
    @MainActor
    static func reschedule(_ items: [BillItem], now: Date = .now, calendar: Calendar = .current) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for item in items {
            let due = Schedule.nextUnpaidDue(item.dueItem, today: now, calendar: calendar)
            let fire = Schedule.reminderDate(forDue: due, calendar: calendar)
            guard fire > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = "\(item.name) is due tomorrow"
            content.body = "\(item.amount.currency) · \(item.category.label)"
            content.sound = .default
            content.categoryIdentifier = categoryID
            content.userInfo = ["itemID": item.id.uuidString, "due": due.timeIntervalSince1970]
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: item.id.uuidString, content: content, trigger: trigger))
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        Reminders.registerCategories()
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        guard response.actionIdentifier == Reminders.markPaidAction,
              let idString = info["itemID"] as? String, let id = UUID(uuidString: idString),
              let dueSeconds = info["due"] as? TimeInterval else {
            completionHandler()
            return
        }
        Task { @MainActor in
            BillActions.markPaid(itemID: id, due: Date(timeIntervalSince1970: dueSeconds))
            completionHandler()
        }
    }
}
