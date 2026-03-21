import Foundation
import Combine
import AppKit
import AVFoundation
import UserNotifications

@MainActor
final class NotificationManager: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private var player: AVAudioPlayer?

    override init() {
        super.init()
        Task {
            await refreshAuthorizationStatus()
        }
    }

    func requestNotificationAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] _, _ in
            Task { @MainActor in
                await self?.refreshAuthorizationStatus()
            }
        }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func sendReminderNotification(for title: String, minutesBefore: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Upcoming Meeting"
        content.body = "\"\(title)\" starts in \(minutesBefore) minute\(minutesBefore == 1 ? "" : "s")."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        UNUserNotificationCenter.current().add(request)
    }

    func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "MeetingBell Test Alert"
        content.body = "This is a preview of your current reminder settings."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        UNUserNotificationCenter.current().add(request)
    }

    func removeManagedPendingNotifications() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let identifiers = requests
                .map(\.identifier)
                .filter { $0.hasPrefix("meetingbell.") }
            guard !identifiers.isEmpty else { return }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
        }
    }

    func playReminderSound(using settings: MeetingBellSettings) {
        guard settings.soundEnabled else {
            stopPlayback()
            return
        }

        if let url = settings.resolveCustomSoundURL(), playAudioFile(at: url, duration: settings.soundDurationSeconds) {
            return
        }

        playSystemSound(duration: settings.soundDurationSeconds)
    }

    func previewAlert(using settings: MeetingBellSettings) {
        Task {
            await refreshAuthorizationStatus()
            if authorizationStatus == .authorized || authorizationStatus == .provisional {
                sendTestNotification()
            }
        }

        playReminderSound(using: settings)
    }

    func stopPlayback() {
        player?.stop()
        player = nil
    }

    private func playAudioFile(at url: URL, duration: Int) -> Bool {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.play()
            self.player = player
            stopPlayback(after: duration)
            return true
        } catch {
            self.player = nil
            return false
        }
    }

    private func playSystemSound(duration: Int) {
        stopPlayback()

        guard let sound = NSSound(named: NSSound.Name("Glass")) ?? NSSound(named: NSSound.Name("Ping")) else {
            return
        }

        sound.play()
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(duration)) {
            sound.stop()
        }
    }

    private func stopPlayback(after duration: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(duration)) { [weak self] in
            self?.stopPlayback()
        }
    }
}
