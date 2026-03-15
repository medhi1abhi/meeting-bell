import Foundation
import EventKit
import UserNotifications

class EventMonitor: ObservableObject {
    private let eventStore = EKEventStore()
    @Published var upcomingEvents: [EKEvent] = []

    func requestAccess(completion: @escaping (Bool) -> Void) {
        eventStore.requestAccess(to: .event) { granted, error in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    func fetchUpcomingEvents() {
        let calendars = eventStore.calendars(for: .event)
        let oneDayAhead = Date().addingTimeInterval(24 * 60 * 60)
        let predicate = eventStore.predicateForEvents(withStart: Date(), end: oneDayAhead, calendars: calendars)

        let events = eventStore.events(matching: predicate)
        DispatchQueue.main.async {
            self.upcomingEvents = events.filter { $0.startDate > Date() }
        }
    }

    func scheduleNotification(for event: EKEvent, minutesBefore: Int) {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "Upcoming Meeting"
        content.body = "Meeting \(event.title ?? "") starts in \(minutesBefore) minutes."
        content.sound = UNNotificationSound.default

        let triggerDate = Calendar.current.date(byAdding: .minute, value: -minutesBefore, to: event.startDate) ?? Date()
        let triggerComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)

        let request = UNNotificationRequest(identifier: event.eventIdentifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
