import ActivityKit
import SwiftUI
import WidgetKit

struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SolemActivity.self) { context in
            LockScreenTimer(display: context.currentDisplay)
                .widgetURL(context.currentDisplay.tapURL)
        } dynamicIsland: { context in
            let display = context.currentDisplay
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PhaseIcon(display: display).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ClockText(display: display)
                        .font(.system(size: 28, weight: .medium, design: .rounded))
                        .multilineTextAlignment(.trailing)
                        .frame(width: 114, alignment: .trailing)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(display.title).font(.headline)
                        SessionProgress(display: display)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                }
            } compactLeading: {
                Image(systemName: display.symbol).foregroundStyle(display.tint)
            } compactTrailing: {
                ClockText(display: display)
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(display.tint)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 56)
            } minimal: {
                Image(systemName: display.symbol).foregroundStyle(display.tint)
            }
            .keylineTint(display.tint)
            .widgetURL(display.tapURL)
        }
    }
}

private struct LockScreenTimer: View {
    let display: TimerDisplay

    private var isFocus: Bool { display.mode == .focus }

    private var paper: Color {
        isFocus ? Color(red: 1, green: 0.957, blue: 0.89) : Color(red: 0.886, green: 0.973, blue: 0.949)
    }

    private var ink: Color {
        isFocus ? Color(red: 0.22, green: 0.12, blue: 0.06) : Color(red: 0.03, green: 0.21, blue: 0.20)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(display.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink.opacity(0.78))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                ClockText(display: display)
                    .font(.system(size: 42, weight: .medium, design: .rounded))
                    .foregroundStyle(ink)
                if case .countdown(let start, let end) = display.clock {
                    ProgressView(timerInterval: start...end, countsDown: false)
                        .labelsHidden()
                        .tint(isFocus ? Color(red: 0.91, green: 0.39, blue: 0.03) : Color.teal)
                        .environment(\.colorScheme, .light)
                        .padding(.top, 9)
                }
            }
            .padding(.leading, 21)
            Spacer(minLength: 0)
                .frame(maxWidth: 162)
        }
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
        .background(alignment: .trailing) {
            Image(isFocus ? .focusSun : .restSun)
                .resizable()
                .frame(width: 174)
                .accessibilityHidden(true)
        }
        .background(paper)
        .activityBackgroundTint(paper)
        .activitySystemActionForegroundColor(ink)
    }
}

private extension ActivityViewContext where Attributes == SolemActivity {
    var currentDisplay: TimerDisplay {
        isStale ? TimerDisplay(mode: state.mode, clock: .complete) : state
    }
}

private extension TimerDisplay {
    var tint: Color {
        mode == .focus ? Color(red: 1, green: 0.69, blue: 0.46) : .mint
    }
}

private struct PhaseIcon: View {
    let display: TimerDisplay

    var body: some View {
        Image(systemName: display.symbol)
            .font(.title3.weight(.semibold))
            .foregroundStyle(display.tint)
            .frame(width: 40, height: 40)
            .background(display.tint.opacity(0.17), in: Circle())
    }
}

private struct SessionProgress: View {
    let display: TimerDisplay

    var body: some View {
        if case .countdown(let start, let end) = display.clock {
            ProgressView(timerInterval: start...end, countsDown: false)
                .labelsHidden()
                .tint(display.tint)
        }
    }
}
