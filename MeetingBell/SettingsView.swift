import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var settings: MeetingBellSettings
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var eventMonitor: EventMonitor

    @State private var reminderLeadInput = ""
    @State private var soundDurationInput = ""
    @State private var isImportingSound = false

    var body: some View {
        Form {
            Section("Reminder Settings") {
                HStack {
                    Text("Reminder time")
                    Spacer()
                    TextField("Minutes", text: $reminderLeadInput)
                        .frame(width: 56)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { commitReminderLeadInput() }
                    Stepper("", value: $settings.reminderLeadMinutes, in: MeetingBellSettings.minReminderLeadMinutes...MeetingBellSettings.maxReminderLeadMinutes)
                        .labelsHidden()
                        .onChange(of: settings.reminderLeadMinutes) { _, newValue in
                            reminderLeadInput = String(newValue)
                        }
                    Text("min")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Refresh cadence")
                    Spacer()
                    Picker("Refresh cadence", selection: $settings.refreshIntervalHours) {
                        ForEach(MeetingBellSettings.allowedRefreshIntervals, id: \.self) { hours in
                            Text(hours == 1 ? "Every 1 hour" : "Every 2 hours")
                                .tag(hours)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }
            }

            Section("Sound") {
                Toggle("Enable reminder sound", isOn: $settings.soundEnabled)

                HStack {
                    Text("Sound duration")
                    Spacer()
                    TextField("Seconds", text: $soundDurationInput)
                        .frame(width: 56)
                        .multilineTextAlignment(.trailing)
                        .onSubmit { commitSoundDurationInput() }
                    Stepper("", value: $settings.soundDurationSeconds, in: MeetingBellSettings.minSoundDurationSeconds...MeetingBellSettings.maxSoundDurationSeconds)
                        .labelsHidden()
                        .onChange(of: settings.soundDurationSeconds) { _, newValue in
                            soundDurationInput = String(newValue)
                        }
                    Text("sec")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Reminder sound")
                    Spacer()
                    if let name = settings.customSoundDisplayName {
                        Text(name)
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("System sound")
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Button("Choose Sound File") {
                        isImportingSound = true
                    }

                    if settings.customSoundDisplayName != nil {
                        Button("Clear Sound") {
                            settings.clearCustomSound()
                        }
                    }

                    Spacer()

                    Button("Test Alert") {
                        notificationManager.previewAlert(using: settings)
                    }
                }
            }

            Section("Permissions & Status") {
                statusRow(
                    title: "Calendar",
                    value: eventMonitor.calendarAccessGranted ? "Allowed" : "Needs access"
                ) {
                    eventMonitor.requestCalendarAccess()
                }

                statusRow(
                    title: "Notifications",
                    value: notificationStatusText
                ) {
                    notificationManager.requestNotificationAuthorization()
                }

                HStack {
                    Text("Upcoming meetings")
                    Spacer()
                    Text("\(eventMonitor.upcomingEvents.count)")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Monitoring")
                    Spacer()
                    Text(eventMonitor.monitoringStatusText())
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                }

                if let lastRefreshDate = eventMonitor.lastRefreshDate {
                    HStack {
                        Text("Last refresh")
                        Spacer()
                        Text(lastRefreshDate.formatted(date: .omitted, time: .shortened))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .fileImporter(
            isPresented: $isImportingSound,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            handleSelectedSound(result)
        }
        .onAppear {
            reminderLeadInput = String(settings.reminderLeadMinutes)
            soundDurationInput = String(settings.soundDurationSeconds)
            eventMonitor.start()
        }
        .onChange(of: settings.reminderLeadMinutes) { _, newValue in
            reminderLeadInput = String(newValue)
        }
        .onChange(of: settings.soundDurationSeconds) { _, newValue in
            soundDurationInput = String(newValue)
        }
    }

    private var notificationStatusText: String {
        switch notificationManager.authorizationStatus {
        case .authorized:
            return "Allowed"
        case .denied:
            return "Denied"
        case .notDetermined:
            return "Needs access"
        case .provisional:
            return "Provisional"
        @unknown default:
            return "Unknown"
        }
    }

    @ViewBuilder
    private func statusRow(title: String, value: String, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
            Button("Grant Access", action: action)
        }
    }

    private func commitReminderLeadInput() {
        settings.reminderLeadMinutes = Int(reminderLeadInput) ?? settings.reminderLeadMinutes
        reminderLeadInput = String(settings.reminderLeadMinutes)
    }

    private func commitSoundDurationInput() {
        settings.soundDurationSeconds = Int(soundDurationInput) ?? settings.soundDurationSeconds
        soundDurationInput = String(settings.soundDurationSeconds)
    }

    private func handleSelectedSound(_ result: Result<[URL], Error>) {
        guard case let .success(urls) = result, let url = urls.first else {
            return
        }

        do {
            let bookmark = try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            settings.saveCustomSound(bookmark: bookmark, displayName: url.lastPathComponent)
        } catch {
            settings.clearCustomSound()
        }
    }
}

#Preview {
    let settings = MeetingBellSettings()
    let notificationManager = NotificationManager()
    let eventMonitor = EventMonitor(settings: settings, notificationManager: notificationManager)
    return SettingsView()
        .environmentObject(settings)
        .environmentObject(notificationManager)
        .environmentObject(eventMonitor)
}
