import Foundation
import AppKit
import Combine

/// Which half of the cycle the user is in.
enum Phase: String {
    case idle
    case focus
    case rest

    var title: String {
        switch self {
        case .idle:  return "待开始"
        case .focus: return "专注中"
        case .rest:  return "休息中"
        }
    }
}

/// The phase that just finished, used to drive the island's alert.
enum PhaseEnd: String {
    case focus
    case rest
}

/// Drives the work/rest cycle.
///
/// Timing is anchored to an absolute `endDate` rather than accumulated ticks, so
/// sleep/wake and clock changes can never make the countdown drift. A 0.5 s timer
/// only refreshes the display; correctness comes from `endDate`.
@MainActor
final class RestTimer: ObservableObject {

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var remaining: TimeInterval = 0
    @Published private(set) var total: TimeInterval = 1
    @Published private(set) var isPaused = false

    /// Fired exactly once per phase boundary.
    var onPhaseEnded: ((PhaseEnd) -> Void)?

    private let prefs: TimerPreferences
    private var endDate: Date?
    private var ticker: Timer?
    private var observers: [NSObjectProtocol] = []
    /// Remaining time captured when the user pauses.
    private var pausedRemaining: TimeInterval = 0

    init(prefs: TimerPreferences = .shared) {
        self.prefs = prefs
        observeSystemEvents()
    }

    deinit {
        ticker?.invalidate()
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    // MARK: - Public control

    /// Start (or restart) a focus phase from the full configured duration.
    func startFocus() {
        start(.focus, duration: prefs.workDuration)
    }

    func startRest() {
        start(.rest, duration: prefs.restDuration)
    }

    /// Begin where we left off, or start a focus phase when idle.
    func resume() {
        guard phase != .idle else { startFocus(); return }
        if isPaused {
            endDate = Date().addingTimeInterval(max(1, pausedRemaining))
            isPaused = false
            startTicker()
        }
    }

    func pause() {
        guard phase != .idle, !isPaused else { return }
        pausedRemaining = max(0, endDate?.timeIntervalSinceNow ?? remaining)
        endDate = nil
        isPaused = true
        stopTicker()
    }

    func togglePause() {
        isPaused ? resume() : pause()
    }

    /// Abandon the current phase and jump to the next one without an alert.
    func skip() {
        switch phase {
        case .focus: start(.rest, duration: prefs.restDuration)
        case .rest:  start(.focus, duration: prefs.workDuration)
        case .idle:  startFocus()
        }
    }

    /// Push the current phase out by `seconds` (used by "再休息 5 分钟").
    func extend(by seconds: TimeInterval) {
        guard phase != .idle else { return }
        if isPaused {
            pausedRemaining += seconds
            remaining = pausedRemaining
        } else {
            endDate = (endDate ?? Date()).addingTimeInterval(seconds)
        }
        total = max(total, remaining)
    }

    /// Re-apply durations after the user edits settings mid-phase.
    func applyPreferenceChanges() {
        guard phase != .idle, !isPaused, let end = endDate else { return }
        let full = phase == .focus ? prefs.workDuration : prefs.restDuration
        // Only stretch the phase if the new duration is longer than what is left.
        let left = end.timeIntervalSinceNow
        if full > left {
            endDate = Date().addingTimeInterval(full)
            total = full
        }
    }

    // MARK: - Core

    private func start(_ newPhase: Phase, duration: TimeInterval) {
        stopTicker()
        phase = newPhase
        total = duration
        remaining = duration
        isPaused = false
        endDate = Date().addingTimeInterval(duration)
        startTicker()
    }

    private func startTicker() {
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
        tick()
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func tick() {
        guard let endDate, !isPaused else { return }
        let left = endDate.timeIntervalSinceNow
        if left <= 0 {
            finishCurrentPhase()
        } else {
            remaining = left
        }
    }

    private func finishCurrentPhase() {
        stopTicker()
        remaining = 0
        let finished: PhaseEnd = (phase == .focus) ? .focus : .rest
        endDate = nil

        // Enter the next phase immediately so the cycle keeps its rhythm, unless
        // the user turned off auto-advance.
        let next: Phase = (finished == .focus) ? .rest : .focus
        let nextDuration = (next == .focus) ? prefs.workDuration : prefs.restDuration

        if prefs.autoAdvance {
            phase = next
            total = nextDuration
            remaining = nextDuration
            endDate = Date().addingTimeInterval(nextDuration)
            startTicker()
        } else {
            phase = .idle
            total = max(1, nextDuration)
            remaining = nextDuration
        }

        NSLog("[TI] phase ended: %@ -> %@", finished.rawValue, phase.rawValue)
        if prefs.playSound { Self.playChime(finished: finished) }
        onPhaseEnded?(finished)
    }

    private static func playChime(finished: PhaseEnd) {
        let file = finished == .focus
            ? "/System/Library/Sounds/Glass.aiff"
            : "/System/Library/Sounds/Hero.aiff"
        NSSound(contentsOfFile: file, byReference: true)?.play()
    }

    // MARK: - Sleep / clock

    private func observeSystemEvents() {
        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(workspace.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reconcileAfterSystemSleep() }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: .NSSystemClockDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        })
    }

    private func reconcileAfterSystemSleep() {
        guard !isPaused, let end = endDate else { return }
        if end.timeIntervalSinceNow <= 0 {
            // The phase expired while asleep: roll over exactly once and restart
            // the new phase from full length so the user is not ambushed.
            finishCurrentPhase()
        } else {
            remaining = end.timeIntervalSinceNow
        }
    }
}
