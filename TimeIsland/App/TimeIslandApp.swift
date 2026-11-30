import SwiftUI
import AppKit
import Combine

@main
struct TimeIslandApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(timer: appDelegate.timer, prefs: appDelegate.prefs, island: appDelegate.island)
        } label: {
            MenuBarLabel(timer: appDelegate.timer)
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(prefs: appDelegate.prefs, timer: appDelegate.timer)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    let prefs = TimerPreferences.shared
    lazy var timer = RestTimer(prefs: prefs)
    private(set) var island: IslandWindowController?

    private let daily = DailyGreeting()
    private var cancellables = Set<AnyCancellable>()
    private var wakeObservers: [NSObjectProtocol] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        island = IslandWindowController(timer: timer, prefs: prefs)
        island?.show()

        // Reflect duration edits in the running phase without restarting it.
        prefs.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in self?.timer.applyPreferenceChanges() }
            }
            .store(in: &cancellables)

        configureLaunchAtLogin()

        observeScreenWake()

        // Greet on the first launch of the day. The timer is never started
        // automatically; the greeting card asks first.
        if daily.shouldGreetToday {
            presentGreeting()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        wakeObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        island?.hide()
    }

    /// Only the installed copy may own the login item. A dev build running out
    /// of `build/` would otherwise leave a dead path in System Settings.
    private func configureLaunchAtLogin() {
        let isInstalled = Bundle.main.bundlePath.hasPrefix("/Applications/")
        if isInstalled {
            _ = LaunchAtLogin.setEnabled(true)
        } else if LaunchAtLogin.isRegistered {
            _ = LaunchAtLogin.setEnabled(false)
        }
    }

    // MARK: - Daily greeting

    /// `screensDidWake` is the accurate "screen lit up" signal; `didWake` is a
    /// fallback for machines where the screen event does not fire alone.
    private func observeScreenWake() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.handleScreenWake() }
            }
            wakeObservers.append(token)
        }
    }

    private func handleScreenWake() {
        guard daily.shouldGreetToday else { return }
        presentGreeting()
    }

    private func presentGreeting() {
        daily.markGreeted()
        island?.presentGreeting()
    }
}
