import SwiftUI

struct FocusCompletionView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showFinalArtwork = false
    @State private var selectedBadge: FocusBadge?

    let session: FocusSession
    let history: FocusHistory
    let editTag: () -> Void
    let share: (FocusBadge?) -> Void

    private var badges: [FocusBadge] { store.awards.badges(for: session) }
    private var featured: FocusBadge? {
        if let selectedBadge, badges.contains(selectedBadge) { return selectedBadge }
        return badges.first
    }

    private var heading: String {
        guard let featured else { return String(localized: "Focus complete") }
        if featured.title != featured.defaultTitle { return featured.title }
        if case .sessions(let award) = featured {
            return award == .first
                ? String(localized: "Your first session")
                : String(localized: "\(award.rawValue) sessions complete")
        }
        if case .hours(let hours) = featured {
            return String(localized: "\(hours) hours of focus")
        }
        return featured.title
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let diameter = min(300, width * 0.61, max(128, height * 0.32))
            VStack(spacing: 0) {
                HStack {
                    Button("Done") {
                        store.tapFeedback()
                        store.dismissCompletion()
                    }
                    .timerButtonStyle()
                    .controlSize(.large)
                    .layoutPriority(1)
                    Spacer(minLength: 4)
                    let tag = store.tag(for: session.tagID)
                    Button {
                        store.tapFeedback()
                        editTag()
                    } label: {
                        Label(tag?.displayName ?? String(localized: "Add tag"), systemImage: "tag")
                            .font(.body)
                            .lineLimit(1)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Edit focus tag")
                    .accessibilityValue(tag?.displayName ?? String(localized: "Untagged"))
                    .accessibilityIdentifier("completedFocusTag")
                    Spacer(minLength: 4)
                    Button {
                        store.tapFeedback()
                        share(featured)
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Share session")
                    .timerButtonStyle(shape: .circle)
                    .layoutPriority(1)
                }
                .font(.headline)
                .padding(.horizontal, 22)
                .padding(.top, 10)

                // Never let a wrapped action pin the results into a tiny viewport.
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 0) {
                        result(diameter: diameter, geometry: geometry)
                            .frame(maxHeight: .infinity)
                        breakAction
                    }
                    ScrollView {
                        VStack(spacing: 12) {
                            result(diameter: diameter, geometry: geometry)
                            breakAction
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity)
            .coordinateSpace(name: "completion")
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
        .accessibilityAction(.escape, store.dismissCompletion)
    }

    private func result(diameter: CGFloat, geometry: GeometryProxy) -> some View {
        let width = geometry.size.width
        let faceWidth = min(width * 0.76, 460)
        let center = (geometry.size.height + geometry.safeAreaInsets.bottom - geometry.safeAreaInsets.top) / 2
        let duration = featured == nil ? 2.4 : 3.0
        // Resolve the cached texture before the keyframe closure starts interpolating.
        let image = featured?.image()
        let inset = featured?.insetRatio
        let setting = inset.flatMap { inset in image.map { KeepsakeSetting(image: $0, insetRatio: inset) } }
        let medal = inset == nil ? image : nil
        return VStack(spacing: 0) {
            GeometryReader { art in
                // Begin on the row of marks along the bottom of GlassCountdown.
                let origin = center + faceWidth * 0.1485 - art.frame(in: .named("completion")).midY
                CompletionAnimation(duration: duration, skip: reduceMotion || showFinalArtwork) { time in
                    FocusKeepsake(theme: session.theme, award: setting, medal: medal,
                                  size: diameter,
                                  lineWidth: faceWidth * 0.74, startY: min(origin, diameter * 0.75),
                                  time: time)
                }
                .id(featured)
                .transition(.opacity)
            }
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .onChange(of: reduceMotion, initial: true) {
                if reduceMotion { showFinalArtwork = true }
            }
            .task(id: inset) {
                // Prepare the first-use Metal pipeline while the orb rises.
                guard #available(iOS 18, *), let setting, !reduceMotion else { return }
                do {
                    try await setting.bloom(diameter: diameter, time: 0).compile(as: .layerEffect)
                } catch {
                    if !Task.isCancelled { showFinalArtwork = true }
                }
            }
            VStack(spacing: 10) {
                Text(heading)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                if badges.count > 1 {
                    badgePicker
                }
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
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var badgePicker: some View {
        HStack(spacing: 8) {
            ForEach(badges, id: \.self) { badge in
                Button {
                    if featured != badge { store.selectionFeedback() }
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.24)) {
                        showFinalArtwork = true
                        selectedBadge = badge
                    }
                } label: {
                    BadgeArtwork(badge: badge, session: session, earned: true, size: 32)
                        .frame(width: 46, height: 46)
                        .background(.primary.opacity(featured == badge ? 0.09 : 0), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(badge.title)
                .accessibilityAddTraits(featured == badge ? .isSelected : [])
            }
        }
    }

    private var breakAction: some View {
        let minutes = Int(store.suggestedBreak.duration(using: store.settings) / 60)
        return Button {
            store.tapFeedback(.medium)
            store.startSuggestedBreak()
        } label: {
            VStack(spacing: 3) {
                Group {
                    if typeSize.isAccessibilitySize {
                        Text("\(minutes) min break")
                    } else {
                        Text("Take a \(minutes)-minute break")
                    }
                }
                .font(.headline)
            }
            .foregroundStyle(scheme == .dark ? Color.black : .white)
            .padding(.horizontal, 24)
            .padding(.vertical, 15)
            .frame(maxWidth: 370, minHeight: 56)
            .fixedSize(horizontal: false, vertical: true)
            .background(scheme == .dark ? Color.white : .black,
                        in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 26)
        .padding(.bottom, 24)
    }
}

private struct DailyFocusSummary: View {
    let history: FocusHistory
    let date: Date

    var body: some View {
        let total = dailyTotal
        let today = Calendar.current.isDateInToday(date) ? String(localized: "Today") : date.formatted(.dateTime.month().day())
        let countText = String(localized: "\(total.count) sessions")
        VStack(spacing: 10) {
            HStack(spacing: 5) {
                let recent = total.sessions.suffix(total.count > 10 ? 9 : 10)
                if total.count > recent.count {
                    Text(verbatim: "+\(total.count - recent.count)").font(.caption.weight(.medium))
                }
                ForEach(recent) { item in
                    ThemeOrb(theme: item.theme, size: total.count > 7 ? 20 : 24)
                }
            }
            .accessibilityHidden(true)
            Text(verbatim: "\(today) · \(countText) · \(formattedFocusTime(total.duration))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary.opacity(0.68))
        }
    }

    private var dailyTotal: FocusBucket {
        let interval = Calendar.current.dateInterval(of: .day, for: date)
            ?? DateInterval(start: Calendar.current.startOfDay(for: date), duration: 86_400)
        return history.sessions.reduce(into: FocusBucket(interval: interval)) { $0.add($1) }
    }
}

private extension SolemTheme {
    var artworkColor: Color {
        let rgb = artwork.accent
        return Color(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                     blue: Double(rgb & 255) / 255)
    }
}

private struct KeepsakeSetting {
    let image: UIImage
    let insetRatio: CGFloat

    func bloom(diameter: CGFloat, time: Double) -> Shader {
        ShaderLibrary.solemBloom(.float(diameter), .float(insetRatio), .float(time))
    }
}

// A single finite clock keeps the dial, glass and orb in phase. Only the artwork
// interpolates on every frame, independent of the running break timer.
private struct CompletionAnimation: View {
    @State private var started = false
    let duration: Double
    let skip: Bool
    let artwork: (Double) -> FocusKeepsake

    var body: some View {
        if skip {
            artwork(duration)
        } else {
            KeyframeAnimator(initialValue: 0.0, trigger: started, content: artwork) { _ in
                LinearKeyframe(duration, duration: duration)
            }
            .onAppear { started = true }
        }
    }
}

private struct FocusKeepsake: View {
    @Environment(\.colorScheme) private var scheme
    let theme: SolemTheme
    let award: KeepsakeSetting?
    let medal: UIImage?
    let size: CGFloat
    let lineWidth: CGFloat
    let startY: CGFloat
    let time: Double

    private func phase(_ start: Double, _ end: Double) -> Double {
        let t = min(1, max(0, (time - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }

    var body: some View {
        if let medal {
            let lift = phase(0, 1.12)
            let turn = phase(0.10, 1.55)
            let rest = phase(1.36, 2.62)
            let gloss = phase(0.92, 2.92)
            let icon = Image(uiImage: medal).resizable().scaledToFit().frame(width: size, height: size)
                .accessibilityHidden(true)
            icon
                .overlay {
                    // Keep the travelling reflection inside the transparent silhouette.
                    if gloss > 0, gloss < 1 {
                        LinearGradient(colors: [.clear, .white.opacity(0.14), .white.opacity(0.55),
                                                .white.opacity(0.14), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: size * 0.42, height: size * 1.5)
                            .rotationEffect(.degrees(24))
                            .offset(x: size * (gloss * 2.3 - 1.15))
                            .frame(width: size, height: size)
                            .mask(icon)
                    }
                }
                .shadow(color: .black.opacity(0.09), radius: 14, y: 10)
                .rotation3DEffect(.degrees(-62 + 70 * turn - 8 * rest), axis: (x: 0.15, y: 1, z: 0))
                .scaleEffect(0.5 + 0.53 * lift - 0.03 * rest)
                .offset(y: size * 0.3 * (1 - lift))
                .opacity(phase(0.02, 0.48))
        } else {
            dialOrMedallion
        }
    }

    private var dialOrMedallion: some View {
        let rise = phase(0.04, award == nil ? 0.94 : 0.82)
        let settle = phase(0.86, 1.44)
        let orbSize = size * (award?.insetRatio ?? 0.66)
        let light = phase(0.18, 1.08) - phase(1.12, award == nil ? 2.35 : 2.9)
        return ZStack {
            Circle()
                .fill(RadialGradient(colors: [theme.artworkColor.opacity(0.58), .clear],
                                     center: .center, startRadius: 0, endRadius: size * 0.68))
                .frame(width: size * 1.36, height: size * 1.36)
                .opacity(light)

            if let award {
                let extent = size * (1 - award.insetRatio) * 0.5
                Image(uiImage: award.image)
                    .resizable()
                    .frame(width: size, height: size)
                    .layerEffect(award.bloom(diameter: size, time: time),
                                 maxSampleOffset: CGSize(width: extent, height: extent),
                                 isEnabled: time < 3)
                    .opacity(phase(0.78, 1.06))
            } else {
                dial
            }

            ThemeOrb(theme: theme, size: orbSize)
                .overlay {
                    // A curved reflection travels across the glass as the orb settles.
                    let sweep = phase(0.64, 2.24)
                    Circle().fill(RadialGradient(colors: [.white.opacity(0.52), .clear],
                                                 center: UnitPoint(x: -0.5 + 2 * sweep, y: 0.18 + 0.4 * sweep),
                                                 startRadius: 0, endRadius: orbSize * 0.4))
                        .opacity(light)
                }
                .shadow(color: theme.artworkColor.opacity(0.24), radius: 22, y: 10)
                .rotationEffect(.degrees(-18 * (1 - phase(0.08, 1.55))))
                .scaleEffect(0.31 + 0.73 * rise - 0.04 * settle)
                .offset(y: (startY - orbSize * 0.2) * (1 - rise) -
                        (award == nil ? size * 0.025 * (rise - settle) : 0))
                .opacity(phase(0.04, 0.38))
        }
        .frame(width: size, height: size)
    }

    private var dial: some View {
        let bend = phase(0.08, 1.24)
        let arc = max(0.0001, .pi * bend)
        let length = lineWidth / 2 + (.pi * size * 0.456 - lineWidth / 2) * bend
        let radius = length / arc
        let base = startY + (size * 0.456 - startY) * phase(0.06, 0.76)
        let sweep = phase(1.02, 2.37)
        let shine = phase(0.92, 1.23) - phase(2.06, 2.4)
        let tint = theme.artworkColor
        let ink = scheme == .dark ? Color.white : theme.accent

        return Canvas { context, bounds in
            // Bend the straight row around its midpoint. The two ends meet at twelve.
            context.translateBy(x: bounds.width / 2, y: bounds.height / 2)
            for index in 0..<40 {
                let u = (Double(index) + 0.5 * (1 - bend)) / 40
                let angle = (2 * u - 1) * arc
                let wave = shine * pow(max(0, cos((u + sweep) * 2 * .pi)), 12)
                let major = index.isMultiple(of: 5)
                let height = size * (0.029 + (major ? 0.043 : 0.007) * bend + 0.058 * wave)
                let width = size * (0.012 + 0.003 * wave)
                var mark = context
                mark.translateBy(x: radius * sin(angle), y: base + radius * (cos(angle) - 1))
                mark.rotate(by: .radians(-angle))
                let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
                let shape = Path(roundedRect: rect, cornerRadius: width / 2)
                mark.fill(shape, with: .color(tint.opacity(0.84)))
                mark.fill(shape, with: .color(ink.opacity(0.12 + 0.75 * wave)))
            }
        }
        // The open arc extends past both the original line and the final dial.
        .frame(width: lineWidth + size, height: max(size * 1.64, lineWidth + size * 0.5))
    }
}
