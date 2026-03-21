import Foundation
import Combine
import EventKit
import UserNotifications

@MainActor
final class EventMonitor: ObservableObject {
    @Published private(set) var upcomingEvents: [EKEvent] = []
    @Published private(set) var calendarAccessGranted = false
    @Published private(set) var calendarAuthorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastRefreshDate: Date?
    @Published private(set) var nextRefreshDate: Date?

    private let eventStore = EKEventStore()
    private let notificationManager: NotificationManager
    private let settings: MeetingBellSettings
    private var refreshTimer: Timer?
    private var scheduledAudioTimers: [String: Timer] = [:]
    private var cancellables: Set<AnyCancellable> = []

    init(settings: MeetingBellSettings, notificationManager: NotificationManager) {
        self.settings = settings
        self.notificationManager = notificationManager

        NotificationCenter.default.publisher(for: .EKEventStoreChanged)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.refreshEvents(reason: "calendar-changed")
                }
            }
            .store(in: &cancellables)

        settings.objectWillChangeRelay
            .debounce(for: .milliseconds(150), scheduler: RunLoop.main)
            .sink { [weak self] in
                self?.handleSettingsChanged()
            }
            .store(in: &cancellables)

        refreshAuthorizationStatus()
        Task {
            await notificationManager.refreshAuthorizationStatus()
        }
    }

    deinit {
        refreshTimer?.invalidate()
        scheduledAudioTimers.values.forEach { $0.invalidate() }
    }

    func start() {
        refreshAuthorizationStatus()
        if calendarAccessGranted {
            refreshEvents(reason: "startup")
            configureRefreshTimer()
        }
        Task {
            await notificationManager.refreshAuthorizationStatus()
        }
    }

    func requestCalendarAccess() {
        if #available(macOS 14.0, *) {
            eventStore.requestFullAccessToEvents { [weak self] granted, _ in
                Task { @MainActor in
                    self?.calendarAccessGranted = granted
                    self?.refreshAuthorizationStatus()
                    if granted {
                        self?.refreshEvents(reason: "calendar-access-granted")
                        self?.configureRefreshTimer()
                    }
                }
            }
        } else {
            eventStore.requestAccess(to: .event) { [weak self] granted, _ in
                Task { @MainActor in
                    self?.calendarAccessGranted = granted
                    self?.refreshAuthorizationStatus()
                    if granted {
                        self?.refreshEvents(reason: "calendar-access-granted")
                        self?.configureRefreshTimer()
                    }
                }
            }
        }
    }

    func refreshEvents(reason: String = "manual") {
        refreshAuthorizationStatus()
        guard calendarAccessGranted else {
            upcomingEvents = []
            cancelScheduledAudioTimers()
            notificationManager.removeManagedPendingNotifications()
            return
        }

        isRefreshing = true
        let now = Date()
        let endDate = now.addingTimeInterval(24 * 60 * 60)
        let calendars = eventStore.calendars(for: .event)
        let predicate = eventStore.predicateForEvents(withStart: now, end: endDate, calendars: calendars)
        let events = eventStore.events(matching: predicate)
            .filter { $0.startDate > now }
            .sorted { $0.startDate < $1.startDate }

        upcomingEvents = events
        lastRefreshDate = now
        isRefreshing = false

        rescheduleAllReminders()
        configureRefreshTimer()
        _ = reason
    }

    func monitoringStatusText() -> String {
        if isRefreshing {
            return "Refreshing calendar..."
        }
        if !calendarAccessGranted {
            return "Calendar access needed"
        }
        if upcomingEvents.isEmpty {
            return "No upcoming meetings"
        }
        guard let nextEvent = upcomingEvents.first else {
            return "Monitoring active"
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        let relative = formatter.localizedString(for: nextEvent.startDate, relativeTo: Date())
        return "Next: \(nextEvent.title ?? "Meeting") \(relative)"
    }

    private func refreshAuthorizationStatus() {
        if #available(macOS 14.0, *) {
            calendarAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
        } else {
            calendarAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
        }
        calendarAccessGranted = calendarAuthorizationStatus == .fullAccess || calendarAuthorizationStatus == .authorized
    }

    private func handleSettingsChanged() {
        configureRefreshTimer()
        rescheduleAllReminders()
    }

    private func configureRefreshTimer() {
        refreshTimer?.invalidate()
        guard calendarAccessGranted else {
            nextRefreshDate = nil
            return
        }

        let interval = TimeInterval(settings.refreshIntervalHours * 60 * 60)
        let nextDate = Date().addingTimeInterval(interval)
        nextRefreshDate = nextDate
        refreshTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshEvents(reason: "periodic")
            }
        }
        if let refreshTimer {
            RunLoop.main.add(refreshTimer, forMode: .common)
        }
    }

    private func rescheduleAllReminders() {
        notificationManager.removeManagedPendingNotifications()
        cancelScheduledAudioTimers()

        let now = Date()

        for event in upcomingEvents {
            let triggerDate = event.startDate.addingTimeInterval(TimeInterval(-settings.reminderLeadMinutes * 60))
            guard triggerDate > now else {
                continue
            }

            scheduleNotification(for: event, triggerDate: triggerDate)
            scheduleAudioTimer(for: event, triggerDate: triggerDate)
        }
    }

    private func scheduleNotification(for event: EKEvent, triggerDate: Date) {
        let content = UNMutableNotificationContent()
        content.title = "Upcoming Meeting"
        content.body = "\"\(event.title ?? "Meeting")\" starts in \(settings.reminderLeadMinutes) minute\(settings.reminderLeadMinutes == 1 ? "" : "s")."
        content.sound = .default

        let interval = max(triggerDate.timeIntervalSinceNow, 1)
        let request = UNNotificationRequest(
            identifier: notificationIdentifier(for: event),
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        )

        UNUserNotificationCenter.current().add(request)
    }

    private func scheduleAudioTimer(for event: EKEvent, triggerDate: Date) {
        guard triggerDate.timeIntervalSinceNow > 0 else { return }

        let identifier = notificationIdentifier(for: event)
        let timer = Timer(fire: triggerDate, interval: 0, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.notificationManager.playReminderSound(using: self.settings)
            self.scheduledAudioTimers.removeValue(forKey: identifier)
        }

        scheduledAudioTimers[identifier] = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func cancelScheduledAudioTimers() {
        scheduledAudioTimers.values.forEach { $0.invalidate() }
        scheduledAudioTimers.removeAll()
    }

    private func notificationIdentifier(for event: EKEvent) -> String {
        let eventID = event.eventIdentifier ?? UUID().uuidString
        return "meetingbell.\(eventID).\(settings.reminderLeadMinutes)"
    }
}
