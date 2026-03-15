import Foundation
import UserNotifications
import AVFoundation

class NotificationManager: ObservableObject {
    private var player: AVAudioPlayer?

    func playSound(duration: TimeInterval) {
        let soundURL = Bundle.main.url(forResource: "alert", withExtension: "mp3")
        guard let url = soundURL else { return }
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                self.player?.stop()
            }
        } catch {
            print("Error playing sound: \(error)")
        }
    }

    func requestNotificationAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    func sendNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound.default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Notification error: \(error)")
            }
        }
    }
}
