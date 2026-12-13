import SwiftUI

struct FocusCompletionView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var revealed = false

    let session: FocusSession
    let history: FocusHistory
    let share: () -> Void

    private var award: FocusMilestone? { FocusMilestone(rawValue: session.id) }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let diameter = min(300, width * 0.61, max(128, height * 0.32))
            VStack(spacing: 0) {
                HStack {
                    Button(action: store.dismissCompletion) {
                        Image(systemName: "xmark")
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Close")
                    Spacer()
                    Button(action: share) {
                        Image(systemName: "square.and.arrow.up")
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Share focus")
                }
                .timerButtonStyle(shape: .circle)
                .font(.headline)
                .padding(.horizontal, 22)
                .padding(.top, 10)
                .opacity(revealed ? 1 : 0)

                ViewThatFits(in: .vertical) {
                    result(diameter: diameter, width: width)
                    ScrollView { result(diameter: diameter, width: width) }
                }
                .frame(maxHeight: .infinity)

                breakAction
                    .padding(.horizontal, 26)
                    .padding(.bottom, 24)
                    .opacity(revealed ? 1 : 0)
                    .offset(y: revealed ? 0 : 16)
                    .animation(reduceMotion ? nil : .smooth.delay(0.33), value: revealed)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(.primary)
            .multilineTextAlignment(.center)
        }
        .background {
            if reduceTransparency {
                Color(uiColor: .systemBackground).ignoresSafeArea()
            } else {
                Rectangle().fill(.regularMaterial)
                    .overlay(Color(uiColor: .systemBackground).opacity(0.44))
                    .ignoresSafeArea()
            }
        }
        .onAppear { withAnimation(reduceMotion ? nil : .smooth) { revealed = true } }
        .accessibilityAction(.escape, store.dismissCompletion)
    }

    private func result(diameter: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: 0) {
            FocusKeepsake(session: session, award: award, size: diameter, width: width)
            VStack(spacing: 10) {
                Text(award.map { $0 == .first ? "Your first session" : "\($0.rawValue) sessions complete" } ?? "Focus complete")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(formattedFocusTime(session.duration))
                    .font(typeSize.isAccessibilitySize ? .largeTitle : .system(size: min(width * 0.17, 84), weight: .light))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                DailyFocusSummary(history: history, date: session.end)
                    .padding(.top, 14)
                if let error = store.historyError {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
            }
            .padding(.top, 24)
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed ? 0 : 20)
            .animation(reduceMotion ? nil : .smooth.delay(0.17), value: revealed)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var breakAction: some View {
        Button {
            store.refreshFromClock()
            if store.mode != .focus && !store.hasStarted { store.toggleRunning() }
            store.dismissCompletion()
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { breakLabel }
                VStack(spacing: 4) { breakLabel }
            }
            .font(.headline)
            .foregroundStyle(scheme == .dark ? Color.black : .white)
            .padding(.horizontal, 20)
            .padding(.vertical, 15)
            .frame(maxWidth: 370, minHeight: 56)
            .fixedSize(horizontal: false, vertical: true)
            .background(scheme == .dark ? Color.white : .black, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var breakLabel: some View {
        if store.mode == .focus {
            Text("Back to timer")
        } else {
            Text(store.hasStarted ? "View break" : "Start break")
                .fixedSize()
            let seconds = max(0, Int(ceil(store.remaining)))
            Text(verbatim: String(format: "%02d:%02d", seconds / 60, seconds % 60))
                .monospacedDigit()
                .opacity(0.75)
                .fixedSize()
        }
    }
}

private struct DailyFocusSummary: View {
    let history: FocusHistory
    let date: Date

    var body: some View {
        let total = dailyTotal
        let today = Calendar.current.isDateInToday(date) ? "Today" : date.formatted(.dateTime.month().day())
        VStack(spacing: 10) {
            HStack(spacing: 5) {
                let recent = total.sessions.suffix(total.count > 10 ? 9 : 10)
                if total.count > recent.count {
                    Text("+\(total.count - recent.count)").font(.caption.weight(.medium))
                }
                ForEach(recent) { item in
                    ThemeOrb(theme: item.theme, size: total.count > 7 ? 20 : 24)
                }
            }
            .accessibilityHidden(true)
            Text("\(today) · \(total.count) \(total.count == 1 ? "session" : "sessions") · \(formattedFocusTime(total.duration))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private var dailyTotal: FocusBucket {
        let interval = Calendar.current.dateInterval(of: .day, for: date)!
        return history.sessions.reduce(into: FocusBucket(interval: interval)) { $0.add($1) }
    }
}

private struct FocusKeepsake: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false
    @State private var opened = false
    let session: FocusSession
    let award: FocusMilestone?
    let size: CGFloat
    let width: CGFloat

    var body: some View {
        ZStack {
            if let award {
                Image(award.artwork.image)
                    .resizable()
                    .rotationEffect(.degrees(opened ? 0 : -36))
                    .scaleEffect(opened ? 1 : 0.42)
                    .opacity(opened ? 1 : 0)
            } else {
                // Echo the timer’s 40 marks around the theme captured for this session.
                ForEach(0..<40, id: \.self) { index in
                    Capsule()
                        .fill(session.theme.artworkColor)
                        .frame(width: size * 0.012, height: size * (index.isMultiple(of: 5) ? 0.072 : 0.036))
                        .offset(y: -size * (opened ? 0.456 : 0.29))
                        .rotationEffect(.degrees(Double(index) * 9))
                        .opacity(opened ? 0.8 : 0)
                        .animation(reduceMotion ? nil : .smooth(duration: 0.34).delay(Double(index) * 0.009), value: opened)
                }
            }
            ThemeOrb(theme: session.theme, size: size * (award?.artwork.insetRatio ?? 0.66))
                .shadow(color: session.theme.artworkColor.opacity(0.24), radius: 22, y: 10)
                .scaleEffect(arrived ? 1 : 0.04)
                .rotationEffect(.degrees(arrived ? 0 : -55))
                .offset(x: arrived ? 0 : -min(width * 0.76, 460) * 0.366, y: arrived ? 0 : size * 0.71)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.58, bounce: 0.23)) { arrived = true }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.62, bounce: 0.22).delay(0.25)) { opened = true }
        }
    }
}

private extension SolemTheme {
    var artworkColor: Color {
        let rgb = artwork.accent
        return Color(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                     blue: Double(rgb & 255) / 255)
    }
}
