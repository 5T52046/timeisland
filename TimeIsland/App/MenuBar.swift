import SwiftUI
import AppKit

/// Status-bar glyph. Kept to a single SF Symbol so the system can render it as a
/// proper template image in the menu bar.
struct MenuBarLabel: View {
    @ObservedObject var timer: RestTimer

    var body: some View {
        Image(systemName: symbol)
    }

    private var symbol: String {
        if timer.isPaused { return "pause.circle" }
        switch timer.phase {
        case .focus: return "timer"
        case .rest:  return "cup.and.saucer"
        case .idle:  return "timer"
        }
    }
}

struct MenuContent: View {
    @ObservedObject var timer: RestTimer
    @ObservedObject var prefs: TimerPreferences
    let island: IslandWindowController?

    var body: some View {
        Group {
            Button(statusLine) {}
                .disabled(true)

            Divider()

            Button(timer.isPaused ? "继续计时" : "暂停计时") {
                timer.togglePause()
            }
            .disabled(timer.phase == .idle)

            Button("跳到下一阶段") {
                timer.skip()
            }

            Button("现在开始专注") {
                timer.startFocus()
            }

            Divider()

            SettingsLink {
                Text("设置…")
            }
            .keyboardShortcut(",", modifiers: .command)

            Button("退出时间提醒") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private var statusLine: String {
        let state: String
        if timer.isPaused {
            state = "已暂停"
        } else {
            state = timer.phase.title
        }
        let total = max(0, Int(timer.remaining.rounded(.up)))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        let clock = h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
        return "\(state) · \(clock)"
    }
}
