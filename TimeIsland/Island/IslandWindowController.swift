import AppKit
import SwiftUI
import Combine

/// Owns the panel, keeps it pinned to the notch, and forwards phase boundaries
/// into the island's presentation.
@MainActor
final class IslandWindowController {

    private let panel: IslandPanel
    private let model = IslandModel()
    private let timer: RestTimer
    private let prefs: TimerPreferences
    private var hosting: NSHostingView<IslandRootView>?
    private var cancellables = Set<AnyCancellable>()
    private var didLayoutOnce = false
    private var hoverTimer: Timer?
    private var forced = false
    private var lastInside = false

    init(timer: RestTimer, prefs: TimerPreferences = .shared) {
        self.timer = timer
        self.prefs = prefs

        let screen = NotchMetrics.targetScreen()
        let startSize = CGSize(
            width: NotchMetrics.notchWidth(for: screen),
            height: NotchMetrics.bandHeight(for: screen)
        )
        panel = IslandPanel(contentRect: NSRect(origin: .zero, size: startSize))

        let root = IslandRootView(model: model, timer: timer, prefs: prefs)
        let host = NSHostingView(rootView: root)
        host.wantsLayer = true
        host.layer?.backgroundColor = NSColor.clear.cgColor
        host.autoresizingMask = [.width, .height]
        hosting = host
        panel.contentView = host

        bind()
        layout()
        startHoverTracking()

        if let mode = ProcessInfo.processInfo.environment["TI_FORCE"] {
            switch mode {
            case "peek":  self.forced = true; model.presentation = .peek
            case "alert": self.forced = true; model.presentation = .alert(.focus)
            default: break
            }
            NSLog("[TI] forced presentation=%@ frame=%@", String(describing: model.presentation), NSStringFromRect(panel.frame))
        }
    }

    // MARK: - Hover

    /// Polling the cursor is more dependable than SwiftUI `onHover` for a
    /// non-activating borderless panel, and needs no accessibility permission.
    private func startHoverTracking() {
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.pollHover() }
        }
        RunLoop.main.add(t, forMode: .common)
        hoverTimer = t
    }

    private func pollHover() {
        guard !forced else { return }
        let cursor = NSEvent.mouseLocation
        let inside = panel.frame.insetBy(dx: -3, dy: 0).contains(cursor)
        guard inside != lastInside else { return }
        lastInside = inside
        NSLog("[TI] hover %@ cursor=%@ frame=%@", inside ? "IN" : "OUT", NSStringFromPoint(cursor), NSStringFromRect(panel.frame))
        model.hoverChanged(inside)
    }

    // MARK: - Lifecycle

    func show() {
        layout()
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }

    func presentGreeting() {
        model.showGreeting()
    }

    // MARK: - Wiring

    private func bind() {
        model.$presentation
            .removeDuplicates()
            // @Published fires in willSet; hop to the next runloop turn so the
            // stored property already reflects the new value.
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.layout() }
            .store(in: &cancellables)

        timer.onPhaseEnded = { [weak self] end in
            self?.model.showAlert(for: end)
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.layout() }
        }
    }

    // MARK: - Layout

    /// Pin the panel's top edge to the top of the screen, horizontally centred
    /// on the notch. Collapsed state matches the physical notch exactly so it is
    /// visually indistinguishable from the hardware cutout.
    private func layout() {
        let screen = NotchMetrics.targetScreen()
        var size = model.presentation.size
        if case .collapsed = model.presentation {
            size.width = NotchMetrics.notchWidth(for: screen)
            size.height = NotchMetrics.bandHeight(for: screen)
        }

        let frame = NSRect(
            x: (screen.frame.midX - size.width / 2).rounded(),
            y: (screen.frame.maxY - size.height).rounded(),
            width: size.width,
            height: size.height
        )

        NSLog("[TI] layout -> %@ cursor=%@", NSStringFromRect(frame), NSStringFromPoint(NSEvent.mouseLocation))
        guard panel.frame != frame else { return }

        // First placement: snap into position, never animate from the origin.
        if !didLayoutOnce {
            didLayoutOnce = true
            panel.setFrame(frame, display: false)
            return
        }

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.34
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 0.94, 0.22, 1.0)
            ctx.allowsImplicitAnimation = true
            panel.animator().setFrame(frame, display: true)
        }
    }
}
