import SwiftUI

struct SettingsView: View {
    @ObservedObject var prefs: TimerPreferences
    @ObservedObject var timer: RestTimer

    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        Form {
            Section {
                LabeledContent("专注时长") {
                    durationStepper(value: $prefs.workMinutes, range: 1...180)
                }
                LabeledContent("休息时长") {
                    durationStepper(value: $prefs.restMinutes, range: 1...60)
                }
            } header: {
                Text("节奏")
            } footer: {
                Text("默认 45 分钟专注 + 15 分钟休息。修改后即时生效,不会打断当前阶段。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("行为") {
                Toggle("到点后自动进入下一阶段", isOn: $prefs.autoAdvance)
                Toggle("提醒时播放音效", isOn: $prefs.playSound)
            }

            Section("启动") {
                Toggle("登录时自动启动", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        LaunchAtLogin.setEnabled(newValue)
                        let actual = LaunchAtLogin.isEnabled
                        if actual != newValue { launchAtLogin = actual }
                    }
                HStack {
                    Text("状态")
                    Spacer()
                    Text(LaunchAtLogin.statusText)
                        .foregroundStyle(.secondary)
                }
                Text("每天第一次亮屏时,刘海会弹出提醒,问你今天要不要开始专注。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                HStack {
                    Text("当前阶段")
                    Spacer()
                    Text(timer.phase.title)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("剩余时间")
                    Spacer()
                    Text(clockText)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("状态")
            }

            Section {
                Text("灵动岛常驻在屏幕顶部刘海的边缘。鼠标移到刘海上即可展开查看剩余时间,点击可暂停或跳过。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 430)
    }

    private func durationStepper(value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack(spacing: 8) {
            Text("\(Int(value.wrappedValue)) 分钟")
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Stepper("", value: value, in: range, step: 1)
                .labelsHidden()
        }
    }

    private var clockText: String {
        let total = max(0, Int(timer.remaining.rounded(.up)))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }
}
