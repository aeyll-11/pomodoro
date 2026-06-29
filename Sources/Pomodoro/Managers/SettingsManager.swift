import Foundation

@Observable
final class SettingsManager {
    private let defaults: UserDefaults

    var selectedPreset: TimerPreset {
        didSet { save("selectedPreset", selectedPreset) }
    }

    var customPreset: TimerPreset {
        didSet { save("customPreset", customPreset) }
    }

    var autoAdvance: Bool {
        didSet { defaults.set(autoAdvance, forKey: "autoAdvance") }
    }

    var soundEnabled: Bool {
        didSet { defaults.set(soundEnabled, forKey: "soundEnabled") }
    }

    var notificationEnabled: Bool {
        didSet { defaults.set(notificationEnabled, forKey: "notificationEnabled") }
    }

    var flashEnabled: Bool {
        didSet { defaults.set(flashEnabled, forKey: "flashEnabled") }
    }

    var widgetImagePath: String? {
        didSet { defaults.set(widgetImagePath, forKey: "widgetImagePath") }
    }

    var activePreset: TimerPreset {
        if TimerPreset.allPresets.contains(selectedPreset) {
            return selectedPreset
        }
        return customPreset
    }

    init(suiteName: String? = nil) {
        let defaults = suiteName.flatMap { UserDefaults(suiteName: $0) } ?? .standard
        self.defaults = defaults

        self.selectedPreset = Self.load("selectedPreset", from: defaults) ?? .classic
        self.customPreset = Self.load("customPreset", from: defaults) ?? TimerPreset(
            name: "Custom",
            workDuration: 25 * 60,
            shortBreakDuration: 5 * 60,
            longBreakDuration: 15 * 60,
            cyclesBeforeLongBreak: 4
        )
        self.autoAdvance = defaults.object(forKey: "autoAdvance") as? Bool ?? true
        self.soundEnabled = defaults.object(forKey: "soundEnabled") as? Bool ?? true
        self.notificationEnabled = defaults.object(forKey: "notificationEnabled") as? Bool ?? true
        self.flashEnabled = defaults.object(forKey: "flashEnabled") as? Bool ?? true
        self.widgetImagePath = defaults.string(forKey: "widgetImagePath")
    }

    private func save(_ key: String, _ value: TimerPreset) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func load(_ key: String, from defaults: UserDefaults) -> TimerPreset? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(TimerPreset.self, from: data)
    }
}
