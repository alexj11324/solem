import SwiftUI

struct AwardDetailView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sharing = false

    let badge: FocusBadge
    let history: FocusHistory
    let awards: FocusAwards
    let goal: AwardGoal?

    private var session: FocusSession? { awards.session(for: badge) }
    private var earned: Bool { awards.isEarned(badge) }

    var body: some View {
        NavigationStack {
            GeometryReader { bounds in
                let height = bounds.size.height
                let side = min(440, bounds.size.width * 0.77, height * (typeSize.isAccessibilitySize ? 0.36 : 0.52))
                VStack(spacing: 0) {
                    Spacer().frame(height: height * (typeSize.isAccessibilitySize ? 0.025 : 0.035))
                    TurnableAward(badge: badge, session: session, earned: earned, side: side)
                    ViewThatFits(in: .vertical) {
                        description
                        ScrollView { description }
                    }
                    .padding(.top, min(54, height * (typeSize.isAccessibilitySize ? 0.035 : 0.073)))
                    Spacer(minLength: 10)
                }
                .frame(maxWidth: .infinity)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
                if session != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Share badge", systemImage: "square.and.arrow.up") {
                            store.tapFeedback()
                            sharing = true
                        }
                    }
                }
            }
            .sheet(isPresented: $sharing) {
                if let session {
                    FocusShareView(session: session, history: history, badges: awards.badges(for: session),
                                   preferred: badge)
                }
            }
        }
        .preferredColorScheme(.dark)
        .accessibilityAction(.escape) { dismiss() }
    }

    private var description: some View {
        VStack(spacing: 8) {
            Text(badge.title).font(.title.bold()).accessibilityAddTraits(.isHeader)
            Text(explanation).font(.body).foregroundStyle(.secondary)
                .lineSpacing(1.5)
                .frame(maxWidth: 326)
            if let goal {
                VStack(spacing: 8) {
                    ProgressView(value: goal.fraction).tint(.mint).accessibilityHidden(true)
                    Text(goal.label).font(.subheadline.weight(.medium))
                }
                .frame(maxWidth: 240)
                .padding(.top, 14)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 350)
        .padding(.horizontal, 26)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var explanation: String {
        let entry = badge.catalogEntry
        if let customText = earned ? entry?.earnedText : entry?.lockedText { return customText }
        let target = badge.target
        switch badge.rule {
        case .sessions where target == 1:
            return earned
                ? String(localized: "You finished your first focus session.")
                : String(localized: "Complete your first focus session to earn this award.")
        case .sessions:
            return earned
                ? String(localized: "You earned this award by completing \(target) focus sessions.")
                : String(localized: "Complete \(target) focus sessions to earn this award.")
        case .hours:
            return earned
                ? String(localized: "Your focus sessions added up to \(target) hours.")
                : String(localized: "Reach \(target) hours of focus across as many sessions as you like.")
        case .streak:
            return earned
                ? String(localized: "You earned this award by focusing for \(target) days in a row.")
                : String(localized: "Complete a focus session each day for \(target) days in a row.")
        case .date:
            if badge == .christmas2026, earned { return String(localized: "You made time for yourself on Christmas Day.") }
            let date = badge.limitedDateLabel(.long) ?? ""
            return earned
                ? String(localized: "You earned this award by completing a focus session on \(date).")
                : String(localized: "Finish one focus session on \(date) to earn this limited edition award.")
        }
    }
}

private struct TurnableAward: View {
    let badge: FocusBadge
    let session: FocusSession?
    let earned: Bool
    let side: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var faces: (front: UIImage, back: UIImage, relief: UIImage?)?
    @State private var pose = CGPoint.zero
    @State private var origin: CGPoint?
    @State private var returnStart: Date?
    @GestureState private var touching = false

    private var showsEnamel: Bool { earned || badge.rule == .date }

    private struct FaceInput: Equatable {
        let badge: FocusBadge
        let earned: Bool
        let sessionID: String?
        let revision: String?
    }

    var body: some View {
        ZStack {
            if let faces {
                TimelineView(.animation(paused: returnStart == nil)) { timeline in
                    let angle = presentation(at: timeline.date)
                    MedalSurface(front: faces.front, back: faces.back, relief: faces.relief,
                                 yaw: angle.x, pitch: angle.y)
                        .onChange(of: angle == restingPose) {
                            if returnStart != nil, angle == restingPose { finishTurn() }
                        }
                }
            } else {
                BadgeArtwork(badge: badge, session: session, earned: showsEnamel, size: side)
            }
        }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
        .gesture(drag)
        .transaction { $0.animation = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(badge.title) award")
        .accessibilityValue(faceDescription)
        .accessibilityAddTraits(.isImage)
        .accessibilityAction(named: "Turn over") {
            pose = CGPoint(x: restingPose.x + 180, y: 0)
            finishTurn()
        }
        .onChange(of: FaceInput(badge: badge, earned: earned, sessionID: session?.id,
                                revision: ContentCatalog.current?.revision), initial: true) {
            guard let image = badge.image(), let front = render(obverse(image)), let back = render(reverse(image)) else {
                faces = nil
                return
            }
            let relief = showsEnamel ? badge.image(outline: true) : nil
            faces = (front, back, relief)
        }
        .onChange(of: touching) {
            guard !touching else { return }
            origin = nil
            if reduceMotion || pose == restingPose {
                finishTurn()
            } else {
                returnStart = .now
            }
        }
    }

    // The visible face wins, independent of swipe velocity. Keep a half-turn on the back.
    private var restingPose: CGPoint {
        CGPoint(x: (pose.x / 180).rounded() * 180, y: 0)
    }

    private var faceDescription: String {
        if faces == nil || restingPose.x.truncatingRemainder(dividingBy: 360) == 0 {
            return String(localized: "Front")
        }
        return String(localized: "Back. \(inscription.replacingOccurrences(of: "\n", with: " "))")
    }

    private func presentation(at date: Date) -> CGPoint {
        guard let returnStart else { return pose }
        let target = restingPose
        let t = max(0, date.timeIntervalSince(returnStart) / 0.42)
        if t >= 1 { return target }
        let remaining = (1 - t) * (1 - t) * (1 + 2 * t)
        return CGPoint(x: target.x + (pose.x - target.x) * remaining, y: pose.y * remaining)
    }

    private func finishTurn() {
        pose = CGPoint(x: restingPose.x.truncatingRemainder(dividingBy: 360), y: 0)
        returnStart = nil
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($touching) { _, active, _ in active = true }
            .onChanged { value in
                // Pick up the visible angle if a second drag interrupts the return.
                let start = origin ?? presentation(at: .now)
                origin = start
                returnStart = nil
                pose = CGPoint(x: start.x + 240 * value.translation.width / side,
                               y: min(70, max(-70, start.y + 145 * value.translation.height / side)))
            }
    }

    private func render(_ content: some View) -> UIImage? {
        let renderer = ImageRenderer(content: content.frame(width: 320, height: 320)
            .environment(\.colorScheme, .dark))
        renderer.scale = 2.5
        return renderer.uiImage
    }

    private func silhouette(_ image: UIImage) -> some View {
        Image(uiImage: image).resizable()
            .frame(width: 320, height: 320)
    }

    private func obverse(_ image: UIImage) -> some View {
        ZStack {
            if !showsEnamel {
                Color(white: 0.07).mask(silhouette(image))
            }
            BadgeArtwork(badge: badge, session: session, earned: showsEnamel, size: 320)
        }
    }

    private func reverse(_ image: UIImage) -> some View {
        let metal = [Color(red: 0.62, green: 0.51, blue: 0.25),
                     Color(red: 0.76, green: 0.65, blue: 0.33),
                     Color(red: 0.66, green: 0.55, blue: 0.28)]
        return ZStack {
            Color(red: 1, green: 0.9, blue: 0.55)
            LinearGradient(colors: metal, startPoint: .topLeading, endPoint: .bottomTrailing)
                .mask(silhouette(image).scaleEffect(0.994))
            VStack(spacing: 16) {
                Text(inscription.uppercased())
                    .tracking(0.65)
                    .font(.system(size: 17, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .lineSpacing(1)
                // Echo the curved grooves of Solem’s mark in the same metal as the lettering.
                Path { path in
                    for offset in stride(from: -9, through: 9, by: 4.5) {
                        path.move(to: CGPoint(x: 6 + offset, y: 22))
                        path.addCurve(to: CGPoint(x: 16 + offset, y: 0),
                                      control1: CGPoint(x: 5 + offset, y: 9),
                                      control2: CGPoint(x: 17 + offset, y: 13))
                    }
                }
                .stroke(lineWidth: 3.3)
                .frame(width: 22, height: 22)
                .clipShape(Circle())
            }
            .frame(width: 194)
            .foregroundStyle(Color(red: 0.12, green: 0.07, blue: 0.025))
            .shadow(color: .white.opacity(0.3), radius: 0.5, y: 0.6)
        }
        .mask(silhouette(image))
    }

    private var inscription: String {
        if let session {
            return String(localized: "Earned on\n\(session.awardDate(.long))")
        }
        if badge.rule == .date {
            return String(localized: "Limited Edition\n\(badge.title)")
        }
        return earned ? String(localized: "Solem\n\(badge.title)") : String(localized: "Locked\n\(badge.title)")
    }
}
