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
                    Text(display.sessionTitle)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.leading, 14)
                        .dynamicIsland(verticalPlacement: .belowIfTooWide)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Group {
                        switch display.clock {
                        case .countdown: Text("Ends at")
                        case .elapsed: Text("Started at")
                        default: EmptyView()
                        }
                    }
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.trailing, 14)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    // The lower region spans the island below the TrueDepth camera.
                    HStack(spacing: 5) {
                        IslandSymbol(display: display, size: 36)
                            .accessibilityHidden(true)
                        ClockText(display: display)
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .foregroundStyle(display.tint)
                            .frame(maxWidth: 124, alignment: .leading)
                        Spacer(minLength: 8)
                        IslandTimingDetail(display: display)
                            .fixedSize()
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
                    if case .countdown(let start, let end) = display.clock {
                        RemainingTicks(interval: start...end)
                            .tint(display.tint)
                            .padding(.horizontal, 12)
                            .padding(.bottom, 4)
                    }
                }
            } compactLeading: {
                IslandSymbol(display: display, size: 24)
            } compactTrailing: {
                ClockText(display: display)
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(display.tint)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 56)
            } minimal: {
                IslandSymbol(display: display, size: 24)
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
        state.loadCatalogIfNeeded()
        return isStale ? state.completed : state
    }
}

private struct IslandSymbol: View {
    let display: TimerDisplay
    let size: CGFloat

    @ViewBuilder var body: some View {
        switch display.clock {
        case .paused, .complete, .elapsed:
            Image(systemName: display.symbol)
                .foregroundStyle(display.tint)
                .frame(width: size, height: size)
        case .ready, .countdown:
            display.orb
                .resizable()
                .frame(width: size, height: size)
                .accessibilityLabel(display.sessionTitle)
        }
    }
}

private struct IslandTimingDetail: View {
    let display: TimerDisplay

    var body: some View {
        Group {
            switch display.clock {
            case .countdown(_, let end):
                Text(end, style: .time)
            case .elapsed(let start):
                Text(start, style: .time)
            case .paused:
                Text("Paused").foregroundStyle(display.tint)
            case .complete:
                if display.mode == .focus {
                    Text("Complete").foregroundStyle(display.tint)
                }
            case .ready:
                EmptyView()
            }
        }
        .font(.headline)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }
}
