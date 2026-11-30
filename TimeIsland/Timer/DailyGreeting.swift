import Foundation

/// Remembers the last calendar day the user was greeted, so the "good morning"
/// card appears at most once per day — on the first screen wake.
@MainActor
final class DailyGreeting {

    private let defaults: UserDefaults
    private let key = "lastGreetedDay"
    private let formatter: DateFormatter

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
    }

    var shouldGreetToday: Bool {
        defaults.string(forKey: key) != dayKey(Date())
    }

    func markGreeted() {
        defaults.set(dayKey(Date()), forKey: key)
    }

    private func dayKey(_ date: Date) -> String {
        formatter.string(from: date)
    }
}
