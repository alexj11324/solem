import SwiftUI

struct FocusShareView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let session: FocusSession
    let history: FocusHistory
    let badges: [FocusBadge]
    @State private var badge: FocusBadge?
    @State private var rendered: (input: CardInput, image: UIImage?)?

    private struct CardInput: Equatable {
        let badge: FocusBadge?
        let revision: String?
    }

    private var cardInput: CardInput {
        CardInput(badge: badge, revision: ContentCatalog.current?.revision)
    }

    init(session: FocusSession, history: FocusHistory, badges: [FocusBadge],
         preferred: FocusBadge? = nil, defaultsToBadge: Bool = true) {
        self.session = session
        self.history = history
        self.badges = badges
        let initialBadge = preferred.flatMap { badges.contains($0) ? $0 : nil }
        _badge = State(initialValue: initialBadge ?? (defaultsToBadge ? badges.first : nil))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if usesSegments {
                        cardPicker.pickerStyle(.segmented)
                    } else if !badges.isEmpty {
                        cardPicker.pickerStyle(.menu)
                    }
                    cardPreview
                    if let rendered, rendered.input == cardInput, let image = rendered.image {
                        let preview = Image(uiImage: image)
                        ShareLink(item: preview, preview: SharePreview("Solem", image: preview)) {
                            Label("Share Image", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .controlSize(.large)
                        .tint(Color(uiColor: .label))
                        .foregroundStyle(Color(uiColor: .systemBackground))
                    }
                }
                .frame(maxWidth: 420)
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Share Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
            }
            .onChange(of: cardInput, initial: true) {
                renderCard(cardInput)
            }
        }
    }

    private var usesSegments: Bool {
        badges.count == 1 && !typeSize.isAccessibilitySize
    }

    private var cardPicker: some View {
        let selection = Binding(get: { badge }, set: { newBadge in
            if badge != newBadge { store.selectionFeedback() }
            badge = newBadge
            renderCard(CardInput(badge: newBadge, revision: ContentCatalog.current?.revision))
        })
        return Picker("Card", selection: selection) {
            ForEach(badges, id: \.self) { item in
                Group {
                    if item.insetRatio != nil, usesSegments {
                        Text("Milestone")
                    } else {
                        Text(item.title)
                    }
                }
                .tag(Optional(item))
            }
            Text("Session").tag(nil as FocusBadge?)
        }
    }

    private var cardPreview: some View {
        Rectangle()
            .fill(.clear)
            .aspectRatio(4.0 / 5, contentMode: .fit)
            .overlay {
                if let rendered, rendered.input == cardInput {
                    if let image = rendered.image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .accessibilityLabel(FocusCard(session: session, history: history, badge: badge).description)
                    } else {
                        ContentUnavailableView("Couldn’t create card", systemImage: "photo")
                    }
                } else {
                    ProgressView()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func renderCard(_ input: CardInput) {
        guard rendered?.input != input else { return }
        let renderer = ImageRenderer(content: FocusCard(session: session, history: history, badge: input.badge))
        renderer.scale = 3
        rendered = (input: input, image: renderer.uiImage)
    }
}

private struct FocusCard: View {
    let session: FocusSession
    let history: FocusHistory
    let badge: FocusBadge?

    private var milestone: Bool {
        badge?.insetRatio != nil
    }

    private var showsMedal: Bool {
        badge != nil && !milestone
    }

    private var sessions: [FocusSession] {
        milestone ? Array(history.sessions.prefix { $0.number <= session.number }) : [session]
    }

    private var title: String {
        guard milestone else { return String(localized: "Focus session") }
        if let badge, badge.title != badge.defaultTitle { return badge.title }
        return session.number == 1
            ? String(localized: "First focus session")
            : String(localized: "\(session.number) focus sessions")
    }

    private var date: String {
        badge == nil ? session.end.formatted(date: .abbreviated, time: .omitted) : session.awardDate(.abbreviated)
    }

    var description: String {
        if let badge, showsMedal {
            return String(localized: "\(badge.title), earned \(date)")
        }
        return "\(title), \(sessions.focusTime), \(date)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(.solemMark)
                    .resizable()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                Text("Solem").font(.system(size: 22, weight: .semibold))
                Spacer()
                Text(showsMedal ? String(localized: "Earned \(date)") : date)
                    .font(.system(size: 15, weight: .medium))
            }
            if let badge, showsMedal {
                Spacer(minLength: 0)
                VStack(spacing: 8) {
                    BadgeArtwork(badge: badge, session: session, earned: true, size: 264)
                    Text(badge.title).font(.system(size: 36, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                sessionContent
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.42)
        .foregroundStyle(Color(red: 0.103, green: 0.099, blue: 0.092))
        .padding(36)
        .frame(width: 420, height: 525)
        .background {
            Color(red: 0.961, green: 0.956, blue: 0.938)
            if badge == nil {
                if session.theme == .amberSun {
                    Image(.amberCard).resizable()
                } else {
                    ThemeOrb(theme: session.theme, size: 132)
                        .offset(x: 108, y: -120)
                }
            }
        }
    }

    @ViewBuilder
    private var sessionContent: some View {
        if milestone {
            Spacer()
        } else {
            Spacer().frame(height: 150)
        }
        VStack(alignment: .leading, spacing: 5) {
            Text(timeLabel)
            Text(title).font(.system(size: 23, weight: .medium))
            if milestone && sessions.count < session.number {
                Text("Time recorded for \(sessions.count) of \(session.number) sessions")
                    .font(.system(size: 15))
            }
        }
        Spacer()
        if milestone {
            collection
        } else {
            let sameDay = Calendar.current.isDate(session.start, inSameDayAs: session.end)
            let format = Date.IntervalFormatStyle().hour().minute()
            Text((session.start..<session.end).formatted(sameDay ? format : format.month().day()))
                .font(.system(size: 16, weight: .medium))
        }
    }

    private var timeLabel: AttributedString {
        let seconds = Int(sessions.reduce(0) { $0 + $1.duration })
        func component(_ value: Int, _ unit: String) -> AttributedString {
            var number = AttributedString(String(value))
            number.font = .system(size: 94, weight: .light)
            number.tracking = -4
            var suffix = AttributedString(" " + unit)
            suffix.font = .system(size: 42)
            return number + suffix
        }
        if seconds < 60 { return component(seconds, String(localized: "sec")) }
        let minutes = seconds / 60 % 60
        if seconds < 3600 { return component(minutes, String(localized: "min")) }
        let hours = component(seconds / 3600, String(localized: "hr"))
        if minutes == 0 { return hours }
        return hours + AttributedString("   ") + component(minutes, String(localized: "min"))
    }

    private var collection: some View {
        let sessions = sessions
        let columns = sessions.count <= 10 ? 5 : sessions.count <= 50 ? 10 : 15
        let gap: CGFloat = columns == 5 ? 12 : 4
        let size = (348 + gap) / CGFloat(columns) - gap
        return Grid(horizontalSpacing: gap, verticalSpacing: gap) {
            ForEach(Array(stride(from: 0, to: sessions.count, by: columns)), id: \.self) { start in
                GridRow {
                    ForEach(sessions[start...].prefix(columns)) { item in
                        ThemeOrb(theme: item.theme, size: size)
                    }
                }
            }
        }
        .padding(.bottom, 12)
    }
}
