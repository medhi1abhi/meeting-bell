import Foundation
import Combine

@MainActor
final class MeetingBellSettings: ObservableObject {
    static let minReminderLeadMinutes = 1
    static let maxReminderLeadMinutes = 30
    static let minSoundDurationSeconds = 1
    static let maxSoundDurationSeconds = 60
    static let allowedRefreshIntervals = [1, 2]

    private enum Keys {
        static let reminderLeadMinutes = "settings.reminderLeadMinutes"
        static let soundEnabled = "settings.soundEnabled"
        static let soundDurationSeconds = "settings.soundDurationSeconds"
        static let refreshIntervalHours = "settings.refreshIntervalHours"
        static let customSoundBookmark = "settings.customSoundBookmark"
        static let customSoundName = "settings.customSoundName"
    }

    @Published var reminderLeadMinutes: Int {
        didSet {
            let clamped = Self.clampReminderLead(reminderLeadMinutes)
            if reminderLeadMinutes != clamped {
                reminderLeadMinutes = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: Keys.reminderLeadMinutes)
        }
    }

    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
        }
    }

    @Published var soundDurationSeconds: Int {
        didSet {
            let clamped = Self.clampSoundDuration(soundDurationSeconds)
            if soundDurationSeconds != clamped {
                soundDurationSeconds = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: Keys.soundDurationSeconds)
        }
    }

    @Published var refreshIntervalHours: Int {
        didSet {
            let normalized = Self.normalizeRefreshInterval(refreshIntervalHours)
            if refreshIntervalHours != normalized {
                refreshIntervalHours = normalized
                return
            }
            UserDefaults.standard.set(normalized, forKey: Keys.refreshIntervalHours)
        }
    }

    @Published private(set) var customSoundDisplayName: String?
    private(set) var customSoundBookmark: Data? {
        didSet {
            UserDefaults.standard.set(customSoundBookmark, forKey: Keys.customSoundBookmark)
        }
    }

    let objectWillChangeRelay = PassthroughSubject<Void, Never>()
    private var cancellables: Set<AnyCancellable> = []

    init(defaults: UserDefaults = .standard) {
        let storedLead = defaults.object(forKey: Keys.reminderLeadMinutes) as? Int ?? 1
        let storedSoundEnabled = defaults.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let storedDuration = defaults.object(forKey: Keys.soundDurationSeconds) as? Int ?? 20
        let storedRefresh = defaults.object(forKey: Keys.refreshIntervalHours) as? Int ?? 1

        reminderLeadMinutes = Self.clampReminderLead(storedLead)
        soundEnabled = storedSoundEnabled
        soundDurationSeconds = Self.clampSoundDuration(storedDuration)
        refreshIntervalHours = Self.normalizeRefreshInterval(storedRefresh)
        customSoundBookmark = defaults.data(forKey: Keys.customSoundBookmark)
        customSoundDisplayName = defaults.string(forKey: Keys.customSoundName)

        Publishers.Merge4(
            $reminderLeadMinutes.map { _ in () }.eraseToAnyPublisher(),
            $soundEnabled.map { _ in () }.eraseToAnyPublisher(),
            $soundDurationSeconds.map { _ in () }.eraseToAnyPublisher(),
            $refreshIntervalHours.map { _ in () }.eraseToAnyPublisher()
        )
        .sink { [weak self] in
            self?.objectWillChangeRelay.send(())
        }
        .store(in: &cancellables)
    }

    func saveCustomSound(bookmark: Data, displayName: String) {
        customSoundBookmark = bookmark
        customSoundDisplayName = displayName
        UserDefaults.standard.set(displayName, forKey: Keys.customSoundName)
        objectWillChangeRelay.send(())
    }

    func clearCustomSound() {
        customSoundBookmark = nil
        customSoundDisplayName = nil
        UserDefaults.standard.removeObject(forKey: Keys.customSoundName)
        objectWillChangeRelay.send(())
    }

    func resolveCustomSoundURL() -> URL? {
        guard let customSoundBookmark else {
            return nil
        }

        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: customSoundBookmark,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            if isStale {
                let refreshedBookmark = try url.bookmarkData(
                    options: [.withSecurityScope],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                saveCustomSound(bookmark: refreshedBookmark, displayName: customSoundDisplayName ?? url.lastPathComponent)
            }

            return url
        } catch {
            clearCustomSound()
            return nil
        }
    }

    private static func clampReminderLead(_ value: Int) -> Int {
        min(max(value, minReminderLeadMinutes), maxReminderLeadMinutes)
    }

    private static func clampSoundDuration(_ value: Int) -> Int {
        min(max(value, minSoundDurationSeconds), maxSoundDurationSeconds)
    }

    private static func normalizeRefreshInterval(_ value: Int) -> Int {
        allowedRefreshIntervals.contains(value) ? value : 1
    }
}
