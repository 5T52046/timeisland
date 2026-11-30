import SwiftUI
import Combine

/// How the island is currently presented.
enum IslandPresentation: Equatable {
    /// Exactly covers the notch: visually invisible.
    case collapsed
    /// Mouse is over the notch — small card with live countdown.
    case peek
    /// A phase boundary happened — full alert card.
    case alert(PhaseEnd)
    /// First screen wake of the day — morning greeting.
    case greeting

    var size: CGSize {
        switch self {
        case .collapsed: return CGSize(width: 185, height: 32)
        case .peek:      return CGSize(width: 344, height: 132)
        case .alert:     return CGSize(width: 396, height: 196)
        case .greeting:  return CGSize(width: 396, height: 196)
        }
    }

    /// Modal cards stay open until the user acts or the linger timer fires.
    var isModal: Bool {
        switch self {
        case .alert, .greeting: return true
        case .collapsed, .peek: return false
        }
    }
}

@MainActor
final class IslandModel: ObservableObject {

    /// An alert retreats on its own after this many idle seconds. Hovering the
    /// card pauses the timer; leaving it restarts the full window.
    static var alertLingerSeconds: Double {
        ProcessInfo.processInfo.environment["TI_LINGER"].flatMap(Double.init) ?? 30
    }

    @Published var presentation: IslandPresentation = .collapsed
    @Published var isHovering = false

    private var autoCollapse: Timer?

    /// One place decides every transition, so hover and the idle timer can
    /// never disagree (the old build could get stuck open after a brush).
    func hoverChanged(_ hovering: Bool) {
        guard hovering != isHovering else { return }
        isHovering = hovering

        if hovering {
            // Reading the card counts as "operating": freeze the countdown.
            autoCollapse?.invalidate()
            autoCollapse = nil
            if !presentation.isModal { presentation = .peek }
        } else if presentation.isModal {
            scheduleCollapse(after: Self.alertLingerSeconds)
        } else {
            scheduleCollapse(after: 0.35)
        }
    }

    func showAlert(for end: PhaseEnd) {
        autoCollapse?.invalidate()
        autoCollapse = nil
        presentation = .alert(end)
        if !isHovering {
            scheduleCollapse(after: Self.alertLingerSeconds)
        }
    }

    func showGreeting() {
        autoCollapse?.invalidate()
        autoCollapse = nil
        presentation = .greeting
        if !isHovering {
            scheduleCollapse(after: Self.alertLingerSeconds)
        }
    }

    func dismissAlert() {
        autoCollapse?.invalidate()
        autoCollapse = nil
        presentation = isHovering ? .peek : .collapsed
    }

    func collapse() {
        autoCollapse?.invalidate()
        autoCollapse = nil
        presentation = .collapsed
    }

    private func scheduleCollapse(after seconds: Double) {
        autoCollapse?.invalidate()
        autoCollapse = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isHovering else { return }
                self.presentation = .collapsed
            }
        }
    }
}
