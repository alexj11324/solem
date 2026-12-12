import SwiftUI
import WidgetKit

@main
struct SolemWidgets: WidgetBundle {
    var body: some Widget {
        TimerWidget()
        TimerLiveActivity()
    }
}

private struct TimerEntry: TimelineEntry {
    let date: Date
    let display: TimerDisplay
}

private struct TimerProvider: TimelineProvider {
    func placeholder(in context: Context) -> TimerEntry {
        TimerEntry(date: .now, display: .initial)
    }

    func getSnapshot(in context: Context, completion: @escaping (TimerEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TimerEntry>) -> Void) {
        let entry = current()
        var entries = [entry]
        if let end = entry.display.deadline {
            entries.append(TimerEntry(date: end, display: entry.display.completed))
        }
        completion(Timeline(entries: entries, policy: .never))
    }

    private func current() -> TimerEntry {
        let now = Date()
        guard let url = TimerDisplay.sharedURL, let data = try? Data(contentsOf: url),
              let display = try? JSONDecoder().decode(TimerDisplay.self, from: data) else {
            return TimerEntry(date: now, display: .initial)
        }
        if let end = display.deadline, end <= now {
            return TimerEntry(date: now, display: display.completed)
        }
        return TimerEntry(date: now, display: display)
    }
}

private struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: TimerDisplay.kind, provider: TimerProvider()) { entry in
            TimerWidgetView(display: entry.display)
                .widgetURL(entry.display.tapURL)
        }
        .configurationDisplayName("Solem Timer")
        .description("Start a focus session or check your current timer.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

extension TimerDisplay {
    // Pair each pre-rendered orb with a lighter accent for text against the dark background.
    private var artwork: (image: ImageResource, accent: UInt32) {
        switch theme ?? .dusk {
        case .dusk: return (.focusOrb, 0xFFA646)
        case .amberSun: return (.amberSunOrb, 0xFFBC54)
        case .paperTexture: return (.paperTextureOrb, 0xFFC469)
        case .flutedGlass: return (.flutedGlassOrb, 0xFFCD77)
        case .water: return (.waterOrb, 0xAEE5FF)
        case .imageDithering: return (.imageDitheringOrb, 0xC2FF90)
        case .halftoneDots: return (.halftoneDotsOrb, 0xE8E3D5)
        case .halftoneCmyk: return (.halftoneCmykOrb, 0xFFCA57)
        case .lensDistortion: return (.lensDistortionOrb, 0xFFACAC)
        case .heatmap: return (.heatmapOrb, 0xFFA55C)
        case .liquidMetal: return (.liquidMetalOrb, 0xC7D3F9)
        case .gemSmoke: return (.gemSmokeOrb, 0xE9E6E0)
        case .meshGradient: return (.meshGradientOrb, 0xE6B5FF)
        case .staticMeshGradient: return (.staticMeshGradientOrb, 0xFBB1E4)
        case .staticRadialGradient: return (.staticRadialGradientOrb, 0x6AFBFF)
        case .dithering: return (.ditheringOrb, 0x55C8FF)
        case .grainGradient: return (.grainGradientOrb, 0xCE9CFF)
        case .dotOrbit: return (.dotOrbitOrb, 0xFF894D)
        case .dotGrid: return (.dotGridOrb, 0xC7CBD4)
        case .warp: return (.warpOrb, 0xB298FF)
        case .spiral: return (.spiralOrb, 0x70D8FF)
        case .swirl: return (.swirlOrb, 0xFF9CA6)
        case .waves: return (.wavesOrb, 0xFFDE42)
        case .neuroNoise: return (.neuroNoiseOrb, 0x94CDFF)
        case .perlinNoise: return (.perlinNoiseOrb, 0xB59AFF)
        case .simplexNoise: return (.simplexNoiseOrb, 0xFF9C81)
        case .voronoi: return (.voronoiOrb, 0xFFC967)
        case .pulsingBorder: return (.pulsingBorderOrb, 0xC0B6FF)
        case .metaballs: return (.metaballsOrb, 0xFFB040)
        case .colorPanels: return (.colorPanelsOrb, 0xFAA9DC)
        case .smokeRing: return (.smokeRingOrb, 0xEDEDED)
        case .godRays: return (.godRaysOrb, 0xA89AFF)
        }
    }

    var tint: Color {
        guard mode == .focus else { return .mint }
        let rgb = artwork.accent
        return Color(
            red: Double(rgb >> 16) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }

    var orb: Image { Image(artwork.image) }
}

struct RemainingTicks: View {
    let interval: ClosedRange<Date>

    var body: some View {
        ProgressView(timerInterval: interval, countsDown: true)
            .labelsHidden()
            .scaleEffect(x: 1, y: 2.5)
            .frame(height: 12)
            .mask {
                HStack(spacing: 3) {
                    ForEach(0..<40) { _ in Capsule() }
                }
            }
    }
}

struct ClockText: View {
    let display: TimerDisplay

    var body: some View {
        clock
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.55)
    }

    var clock: Text {
        switch display.clock {
        case .countdown(let start, let end):
            Text(timerInterval: start...end, countsDown: true)
        case .elapsed(let since):
            Text(since, style: .timer)
        case .paused(let seconds), .ready(let seconds):
            Text(verbatim: seconds == 0 ? "∞" : String(format: "%02d:%02d", seconds / 60, seconds % 60))
        case .complete:
            Text("00:00")
        }
    }
}

private struct TimerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var margins
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let display: TimerDisplay

    var body: some View {
        switch family {
        case .accessoryInline:
            Label {
                Text("\(display.title) \(ClockText(display: display).clock)")
            } icon: {
                Image(systemName: display.symbol)
            }
            .containerBackground(.clear, for: .widget)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(display.title, systemImage: display.symbol).font(.caption.weight(.semibold))
                ClockText(display: display).font(.title2.weight(.semibold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(.clear, for: .widget)
        case .systemMedium:
            mediumWidget
                .foregroundStyle(fullColor ? Color.white : Color.primary)
                .background {
                    // iOS 26 shades the container. Extend the black content layer to its edges.
                    if fullColor {
                        Color.black
                            .padding(.horizontal, -max(margins.leading, margins.trailing))
                            .padding(.vertical, -max(margins.top, margins.bottom))
                    }
                }
                .containerBackground(.black, for: .widget)
        default:
            smallWidget
                .foregroundStyle(fullColor ? Color.white : Color.primary)
                .containerBackground(for: .widget) {
                    Color(red: 0.16, green: 0.11, blue: 0.17)
                        .overlay {
                            Image(.dusk)
                                .resizable()
                                .scaledToFill()
                        }
                        .overlay {
                            LinearGradient(
                                colors: [Color(red: 0.13, green: 0.08, blue: 0.15).opacity(0.84), .clear],
                                startPoint: .leading, endPoint: .trailing
                            )
                        }
                        .overlay {
                            LinearGradient(colors: [.clear, .black.opacity(0.48)],
                                           startPoint: .center, endPoint: .bottom)
                        }
                        .clipped()
                }
        }
    }

    private var fullColor: Bool { showsBackground && renderingMode == .fullColor }

    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(display.title, systemImage: display.symbol)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            ClockText(display: display)
                .font(.system(size: 46, weight: .medium, design: .rounded))
            Spacer(minLength: 2)
            footer
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var mediumWidget: some View {
        let accent = fullColor ? display.tint : Color.primary
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                display.orb
                    .resizable()
                    .frame(width: 72, height: 72)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(display.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    ClockText(display: display)
                        .font(.system(size: 46, weight: .medium, design: .rounded))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if case .ready = display.clock {
                    Image(systemName: "play.fill")
                        .font(.title3.bold())
                        .foregroundStyle(fullColor ? Color.black : Color.primary)
                        .frame(width: 48, height: 48)
                        .background(fullColor ? display.tint : Color.primary.opacity(0.18), in: Circle())
                        .accessibilityLabel("Start \(display.mode.title)")
                }
            }
            .frame(maxHeight: .infinity)
            switch display.clock {
            case .ready where display.mode == .focus:
                quickStarts
            case .ready:
                EmptyView()
            case .countdown(let start, let end):
                RemainingTicks(interval: start...end)
                    .tint(accent)
                    .padding(.bottom, 10)
            default:
                footer
                    .padding(.leading, 8)
            }
        }
    }

    @ViewBuilder private var footer: some View {
        switch display.clock {
        case .ready:
            Label("Start", systemImage: "play.fill")
                .font(.subheadline.bold())
                .foregroundStyle(fullColor ? Color.black : Color.primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(.white.opacity(fullColor ? 0.94 : 0.22), in: Capsule())
        case .countdown(let start, let end):
            ProgressView(timerInterval: start...end, countsDown: false)
                .labelsHidden()
                .tint(fullColor ? .white : .primary)
        case .elapsed(let since):
            Text("Since \(since, style: .time)").font(.caption)
        case .paused, .complete:
            Label("Open Solem", systemImage: "arrow.up.right").font(.caption.weight(.medium))
        }
    }

    private var quickStarts: some View {
        HStack(spacing: 8) {
            ForEach(TimerDisplay.presets, id: \.self) { minutes in
                if let url = URL(string: "solem://focus/\(minutes)") {
                    Link(destination: url) {
                        Group {
                            if minutes == PomodoroSettings.unlimited {
                                Image(systemName: "infinity")
                            } else {
                                Text(verbatim: "\(minutes)m")
                            }
                        }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(fullColor ? Color(white: 0.18) : Color.primary.opacity(0.14), in: Capsule())
                        .frame(height: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel(minutes == 0 ? "Start unlimited focus" : "Start \(minutes) minutes")
                }
            }
        }
    }
}
