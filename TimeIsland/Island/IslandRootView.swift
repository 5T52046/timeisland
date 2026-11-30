import SwiftUI

/// The island itself. Sizes come from the hosting window, which the controller
/// animates, so layout follows the same spring the window uses.
struct IslandRootView: View {
    @ObservedObject var model: IslandModel
    @ObservedObject var timer: RestTimer
    @ObservedObject var prefs: TimerPreferences
    var bandHeight: CGFloat = 32

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                cardBackground(size: geo.size)
                content(size: geo.size)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .contentShape(Rectangle())
        .environment(\.colorScheme, .dark)
        .environment(\.controlActiveState, .active)
    }

    // MARK: - Background

    private var bottomRadius: CGFloat {
        switch model.presentation {
        case .collapsed: return 9
        default:        return 28
        }
    }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: bottomRadius,
            bottomTrailingRadius: bottomRadius,
            topTrailingRadius: 0,
            style: .continuous
        )
    }

    private func cardBackground(size: CGSize) -> some View {
        let split = size.height > 0 ? min(1, bandHeight / size.height) : 0
        return shape
            .fill(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: split),
                        .init(color: .black.opacity(0.94), location: split),
                        .init(color: .black.opacity(0.94), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.0), location: 0),
                            .init(color: .white.opacity(0.0), location: split),
                            .init(color: .white.opacity(0.16), location: min(1, split + 0.35)),
                            .init(color: .white.opacity(0.05), location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            }
            .overlay(alignment: .top) {
                // Soft Glass-like sheen under the notch band.
                LinearGradient(
                    colors: [.white.opacity(0.06), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: max(0, size.height - bandHeight) * 0.6)
                .offset(y: bandHeight - 1)
                .clipShape(shape)
                .allowsHitTesting(false)
            }
    }

    // MARK: - Content

    @ViewBuilder
    private func content(size: CGSize) -> some View {
        switch model.presentation {
        case .collapsed:
            Color.clear
        case .peek:
            peek.padding(.top, bandHeight + 2)
        case .alert(let end):
            alert(for: end).padding(.top, bandHeight + 4)
        case .greeting:
            greeting.padding(.top, bandHeight + 4)
        }
    }

    // MARK: Peek

    private var peek: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                progressRing
                VStack(alignment: .leading, spacing: 0) {
                    Text(timer.phase.title)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.52))
                    Text(timeText)
                        .font(.system(size: 27, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy(duration: 0.18), value: timeText)
                }
                Spacer(minLength: 10)
                HStack(spacing: 7) {
                    Button {
                        timer.togglePause()
                    } label: {
                        Image(systemName: timer.isPaused ? "play.fill" : "pause.fill")
                            .font(.system(size: 11, weight: .bold))
                            .frame(width: 15, height: 15)
                    }
                    .buttonStyle(.glass)
                    .help(timer.isPaused ? "继续计时" : "暂停计时")

                    Button {
                        model.collapse()
                        timer.skip()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 11, weight: .bold))
                            .frame(width: 15, height: 15)
                    }
                    .buttonStyle(.glass)
                    .help("跳到下一阶段")
                }
            }
            .padding(.horizontal, 18)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                Circle()
                    .fill(accent.opacity(0.85))
                    .frame(width: 4, height: 4)
                Text(nextStageHint)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                Spacer(minLength: 0)
                if timer.isPaused {
                    Text("已暂停")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 11)
        }
    }

    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.12), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(accent, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.5), value: progress)
            Image(systemName: timer.isPaused ? "pause.fill" : phaseGlyph)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(accent)
        }
        .frame(width: 44, height: 44)
    }

    // MARK: Greeting

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.16))
                        .overlay(Circle().strokeBorder(Color.orange.opacity(0.28), lineWidth: 1))
                    Image(systemName: "sun.horizon.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 4) {
                    Text("新的一天")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("要不要开始今天第一轮专注？")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Spacer(minLength: 10)

            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Button {
                        model.dismissAlert()
                    } label: {
                        Text("稍后")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 20)
                    }
                    .buttonStyle(.glass)

                    Button {
                        timer.startFocus()
                        model.dismissAlert()
                    } label: {
                        Text("开始 \(Int(prefs.workMinutes)) 分钟")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 20)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.orange)
                }
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Alert

    private func alert(for end: PhaseEnd) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(alertAccent.opacity(0.16))
                        .overlay(Circle().strokeBorder(alertAccent.opacity(0.28), lineWidth: 1))
                    Image(systemName: end == .focus ? "figure.walk" : "sparkles")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(alertAccent)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 4) {
                    Text(end == .focus ? "专注结束" : "休息结束")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(end == .focus
                         ? "起身走动一下,看看 6 米外的东西"
                         : "准备好开始下一轮了吗?")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Spacer(minLength: 10)

            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Button {
                        if end == .rest { timer.extend(by: 300) }
                        model.dismissAlert()
                    } label: {
                        Text(end == .focus ? "稍后" : "再 5 分钟")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 20)
                    }
                    .buttonStyle(.glass)

                    Button {
                        timer.startFocus()
                        model.dismissAlert()
                    } label: {
                        Text("开始专注")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 20)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(alertAccent)
                }
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Derived

    private var accent: Color {
        timer.phase == .rest ? .teal : .orange
    }

    private var alertAccent: Color {
        .teal
    }

    private var phaseGlyph: String {
        timer.phase == .rest ? "cup.and.saucer.fill" : "brain.head.profile"
    }

    private var progress: Double {
        guard timer.total > 0 else { return 0 }
        return max(0, min(1, 1 - timer.remaining / timer.total))
    }

    private var timeText: String {
        let total = max(0, Int(timer.remaining.rounded(.up)))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    private var nextStageHint: String {
        if timer.isPaused { return "暂停中" }
        switch timer.phase {
        case .focus: return "之后休息 \(Int(prefs.restMinutes)) 分钟"
        case .rest:  return "之后专注 \(Int(prefs.workMinutes)) 分钟"
        case .idle:  return "点击开始"
        }
    }
}
