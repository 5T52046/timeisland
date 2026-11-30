import Foundation

/// Persistent user configuration. Backed by UserDefaults so it survives relaunch
/// and stays readable from both the island and the Settings window.
@MainActor
final class TimerPreferences: ObservableObject {
    static let shared = TimerPreferences()

    private enum Key {
        static let workMinutes = "workMinutes"
        static let restMinutes = "restMinutes"
        static let autoAdvance = "autoAdvance"
        static let playSound = "playSound"
        static let showMenuBarCountdown = "showMenuBarCountdown"
    }

    private let defaults: UserDefaults

    @Published var workMinutes: Double {
        didSet { defaults.set(workMinutes, forKey: Key.workMinutes) }
    }
    @Published var restMinutes: Double {
        didSet { defaults.set(restMinutes, forKey: Key.restMinutes) }
    }
    @Published var autoAdvance: Bool {
        didSet { defaults.set(autoAdvance, forKey: Key.autoAdvance) }
    }
    @Published var playSound: Bool {
        didSet { defaults.set(playSound, forKey: Key.playSound) }
    }
    @Published var showMenuBarCountdown: Bool {
        didSet { defaults.set(showMenuBarCountdown, forKey: Key.showMenuBarCountdown) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.workMinutes: 45.0,
            Key.restMinutes: 15.0,
            Key.autoAdvance: true,
            Key.playSound: true,
            Key.showMenuBarCountdown: true,
        ])
        workMinutes = defaults.double(forKey: Key.workMinutes)
        restMinutes = defaults.double(forKey: Key.restMinutes)
        autoAdvance = defaults.bool(forKey: Key.autoAdvance)
        playSound = defaults.bool(forKey: Key.playSound)
        showMenuBarCountdown = defaults.bool(forKey: Key.showMenuBarCountdown)
    }

    var workDuration: TimeInterval { max(60, workMinutes * 60) }
    var restDuration: TimeInterval { max(30, restMinutes * 60) }
}
