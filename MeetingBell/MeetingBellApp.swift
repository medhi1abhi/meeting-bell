import SwiftUI

@main
struct MeetingBellApp: App {
    @StateObject private var settings = MeetingBellSettings()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var eventMonitor: EventMonitor

    init() {
        let settings = MeetingBellSettings()
        let notificationManager = NotificationManager()
        _settings = StateObject(wrappedValue: settings)
        _notificationManager = StateObject(wrappedValue: notificationManager)
        _eventMonitor = StateObject(wrappedValue: EventMonitor(settings: settings, notificationManager: notificationManager))
    }

    var body: some Scene {
        MenuBarExtra("MeetingBell", systemImage: "bell.badge") {
            Button("Refresh Now") {
                eventMonitor.refreshEvents(reason: "menu")
            }

            SettingsLink {
                Label("Open Settings", systemImage: "gearshape")
            }

            Divider()
            Text(eventMonitor.monitoringStatusText())
                .font(.caption)
                .foregroundStyle(.secondary)

            if let nextRefreshDate = eventMonitor.nextRefreshDate {
                Text("Next refresh: \(nextRefreshDate, style: .time)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Divider()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(notificationManager)
                .environmentObject(eventMonitor)
                .frame(minWidth: 520, minHeight: 460)
        }
    }
}
