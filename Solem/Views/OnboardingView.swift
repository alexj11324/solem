import SwiftUI
import UserNotifications

struct OnboardingView: View {
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var health: FocusHealth
    @ObservedObject private var appleMusic = AppleMusicService.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    let onFinish: () -> Void

    private enum Step: Int, CaseIterable {
        case welcome
        case focusIntent
        case duration
        case atmosphere
        case connect
    }

    private struct IntentChoice: Identifiable {
        let id: String
        let tagID: String?
        let title: String
        let symbol: String
    }

    @State private var currentStep: Step = .welcome
    @State private var hasAppeared = false
    @State private var selectedIntentID: String?
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var requestingNotifications = false

    private let steps = Step.allCases

    private let intentChoices: [IntentChoice] = [
        IntentChoice(id: "work", tagID: "work", title: String(localized: "Work"), symbol: "briefcase"),
        IntentChoice(id: "study", tagID: "study", title: String(localized: "Study"), symbol: "book"),
        IntentChoice(id: "reading", tagID: "reading", title: String(localized: "Reading"), symbol: "text.book.closed"),
        IntentChoice(id: "present", tagID: nil, title: String(localized: "Staying present"), symbol: "sparkles"),
    ]

    private let durationChoices = [15, 25, 45, 60]

    private let featuredThemes: [SolemTheme] = [
        .nocturneGrain,
        .curlInk,
        .tidalDots,
        .eclipseMist,
    ]

    private var stepIndex: Int {
        currentStep.rawValue
    }

    private var isLastStep: Bool {
        currentStep == .connect
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                ViewThatFits(in: .vertical) {
                    VStack(spacing: 0) {
                        Spacer(minLength: 20)
                        stepContent
                        Spacer(minLength: 20)
                    }
                    ScrollView(showsIndicators: false) {
                        stepContent
                            .padding(.vertical, 20)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomActions
                    .frame(maxWidth: 420)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 16)
            }
            .foregroundStyle(.primary)
            .opacity(hasAppeared ? 1 : 0)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            if selectedIntentID == nil {
                selectedIntentID = store.selectedTagID ?? "work"
            }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.75)) {
                hasAppeared = true
            }
        }
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationStatus = settings.authorizationStatus
            await appleMusic.refreshIfAuthorized()
        }
    }

    // MARK: - Step Container

    private var stepContent: some View {
        Group {
            switch currentStep {
            case .welcome:
                welcomeStep
            case .focusIntent:
                focusIntentStep
            case .duration:
                durationStep
            case .atmosphere:
                atmosphereStep
            case .connect:
                connectStep
            }
        }
        .id(currentStep)
        .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 8)))
        .frame(maxWidth: 420, alignment: .leading)
        .padding(.horizontal, 28)
    }

    // MARK: - Top Bar (Equal leading/trailing slots for dead-center progress bar + 44pt targets)

    private var topBar: some View {
        HStack(spacing: 12) {
            Group {
                if stepIndex > 0 {
                    Button {
                        store.tapFeedback()
                        goToStep(Step(rawValue: stepIndex - 1) ?? .welcome)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                            .onboardingGlass(in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back")
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(width: 68, alignment: .leading)

            Group {
                if stepIndex > 0 {
                    GeometryReader { proxy in
                        let progress = CGFloat(stepIndex) / CGFloat(max(1, steps.count - 1))
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.10))
                            Capsule()
                                .fill(Color.primary.opacity(0.82))
                                .frame(width: proxy.size.width * progress)
                                .animation(reduceMotion ? nil : .easeInOut(duration: 0.55), value: stepIndex)
                        }
                    }
                    .frame(maxWidth: 120, maxHeight: 3)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Onboarding progress")
                    .accessibilityValue("Step \(stepIndex) of \(steps.count - 1)")
                } else {
                    Color.clear.frame(height: 3)
                }
            }
            .frame(maxWidth: .infinity)

            Group {
                if stepIndex > 0 && !isLastStep {
                    Button {
                        store.tapFeedback()
                        onFinish()
                    } label: {
                        Text("Skip")
                            .font(.subheadline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Skip setup")
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }
            .frame(width: 68, alignment: .trailing)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    // MARK: - Step 1: Welcome (Serene, single-promise opening — TIDE / stoic. restraint)

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(colorScheme == .dark ? 0.22 : 0.16))
                    .frame(width: 156, height: 156)
                    .blur(radius: 36)
                ThemeOrb(theme: .amberSun, size: 80)
                    .shadow(color: Color.orange.opacity(colorScheme == .dark ? 0.32 : 0.24), radius: 22, y: 10)
            }
            .accessibilityHidden(true)

            VStack(spacing: 12) {
                Text(verbatim: "SOLEM")
                    .font(.caption.weight(.semibold))
                    .tracking(4)
                    .foregroundStyle(.secondary)

                Text("One thing at a time.")
                    .font(.largeTitle.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text("A quiet space to reclaim your attention.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Step 2: Focus Intent (Sets default Focus Tag)

    private var focusIntentStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("What are you focusing on most?")
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 12) {
                ForEach(intentChoices) { choice in
                    let isSelected = selectedIntentID == choice.id
                    selectionCapsule(symbol: choice.symbol, title: choice.title, isSelected: isSelected) {
                        store.selectionFeedback()
                        selectedIntentID = choice.id
                        store.selectTag(choice.tagID)
                    }
                }
            }
        }
    }

    // MARK: - Step 3: Focus Duration (No repetitive icons)

    private var durationStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("How long do you like to focus?")
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 12) {
                ForEach(durationChoices, id: \.self) { minutes in
                    let isSelected = store.settings.focusMinutes == minutes
                    selectionCapsule(symbol: nil, title: String(localized: "\(minutes) minutes"), isSelected: isSelected) {
                        store.selectionFeedback()
                        store.settings.focusMinutes = minutes
                    }
                }
            }
        }
    }

    // MARK: - Step 4: Atmosphere (Show, don't tell)

    private var atmosphereStep: some View {
        let choices = featuredThemes.filter { store.canUse($0) }
        let items = choices.isEmpty ? Array(SolemTheme.allCases.prefix(4)) : choices

        return VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Pick a space that calms you")
                    .font(.title2.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text("Swipe anytime on the timer to switch.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                ForEach(items) { candidate in
                    let isSelected = store.effectiveTheme.id == candidate.id
                    Button {
                        store.selectionFeedback()
                        store.settings.theme = candidate
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            MetalThemeBackground(
                                theme: candidate,
                                reduceMotion: reduceMotion,
                                isAnimating: scenePhase == .active && currentStep == .atmosphere,
                                isPreview: true
                            )
                            .allowsHitTesting(false)
                            .frame(height: 112)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.12), radius: 10, y: 4)
                            .overlay {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(isSelected ? Color.primary : Color.primary.opacity(0.08),
                                                  lineWidth: isSelected ? 2 : 0.5)
                            }

                            HStack(spacing: 6) {
                                Text(candidate.displayName)
                                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                                    .foregroundStyle(isSelected ? .primary : .secondary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                }
                            }
                            .padding(.horizontal, 4)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(candidate.displayName)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    // MARK: - Step 5: Optional Integrations (Single unified, airy card — zero permission wall fatigue)

    private var connectStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Optional connections")
                    .font(.title2.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text("Connect what you’d like now, or anytime in Settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                let musicDenied = appleMusic.authorizationStatus == .denied || appleMusic.authorizationStatus == .restricted
                integrationRow(
                    title: String(localized: "Apple Music"),
                    subtitle: musicDenied
                        ? String(localized: "Turn on Media & Apple Music in Settings.")
                        : String(localized: "Play curated playlists while you focus."),
                    actionLabel: appleMusic.isAuthorized
                        ? String(localized: "Connected")
                        : (musicDenied ? String(localized: "Settings") : String(localized: "Connect")),
                    isConnected: appleMusic.isAuthorized,
                    isBusy: appleMusic.isLoading
                ) {
                    AppleMusicIcon(size: 38)
                } action: {
                    guard !appleMusic.isAuthorized, !appleMusic.isLoading else { return }
                    store.tapFeedback()
                    if musicDenied {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } else {
                        Task { await appleMusic.connect() }
                    }
                }

                if health.isAvailable {
                    Divider().padding(.leading, 68)
                    integrationRow(
                        title: String(localized: "Apple Health"),
                        subtitle: String(localized: "Save completed sessions as Mindful Minutes."),
                        actionLabel: health.isEnabled ? String(localized: "Connected") : String(localized: "Connect"),
                        isConnected: health.isEnabled,
                        isBusy: health.isRequesting
                    ) {
                        AppleHealthIcon(size: 38)
                    } action: {
                        guard !health.isEnabled, !health.isRequesting else { return }
                        store.tapFeedback()
                        Task { await health.enableForOnboarding() }
                    }
                }

                Divider().padding(.leading, 68)
                integrationRow(
                    title: String(localized: "Notifications"),
                    subtitle: String(localized: "A gentle alert when your session ends."),
                    actionLabel: notificationStatus == .authorized ? String(localized: "Enabled") : String(localized: "Allow"),
                    isConnected: notificationStatus == .authorized,
                    isBusy: requestingNotifications
                ) {
                    notificationBadgeIcon(size: 38)
                } action: {
                    guard notificationStatus != .authorized, !requestingNotifications else { return }
                    requestNotifications()
                }
            }
            .background(
                Color(uiColor: colorScheme == .dark ? .secondarySystemBackground : .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.06), lineWidth: 1)
            }
        }
    }

    private func notificationBadgeIcon(size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.62, blue: 0.22),
                            Color(red: 0.96, green: 0.42, blue: 0.16),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            Image(systemName: "bell.badge.fill")
                .font(.system(size: size * 0.46, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func integrationRow<Icon: View>(
        title: String,
        subtitle: String,
        actionLabel: String,
        isConnected: Bool,
        isBusy: Bool,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 14) {
            icon()

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button(action: action) {
                Group {
                    if isBusy {
                        ProgressView()
                            .controlSize(.small)
                            .frame(minWidth: 64)
                    } else if isConnected {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark")
                                .font(.caption2.weight(.bold))
                            Text(actionLabel)
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.green)
                    } else {
                        Text(actionLabel)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isConnected || isBusy)
            .accessibilityLabel("\(actionLabel) \(title)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Shared Liquid Glass Selection Capsule

    private func selectionCapsule(
        symbol: String?,
        title: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                }

                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .monospacedDigit()

                Spacer(minLength: 10)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .onboardingGlass(in: Capsule(), emphasized: isSelected)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Bottom Actions (Zero vertical layout shift across steps)

    private var bottomActions: some View {
        Button {
            handlePrimaryAction()
        } label: {
            Text(primaryButtonTitle)
                .font(.headline)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Color.primary, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.bottom, 8)
    }

    private var primaryButtonTitle: LocalizedStringKey {
        switch currentStep {
        case .welcome: return "Begin"
        case .connect: return "Start Focusing"
        default: return "Continue"
        }
    }

    // MARK: - Navigation & Permissions

    private func handlePrimaryAction() {
        store.tapFeedback(.medium)
        switch currentStep {
        case .focusIntent:
            if let choice = intentChoices.first(where: { $0.id == selectedIntentID }) {
                store.selectTag(choice.tagID)
            }
            advance()
        case .connect:
            onFinish()
        default:
            advance()
        }
    }

    private func advance() {
        if let next = Step(rawValue: stepIndex + 1) {
            goToStep(next)
        } else {
            onFinish()
        }
    }

    private func goToStep(_ next: Step) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.55)) {
            currentStep = next
        }
    }

    private func requestNotifications() {
        store.tapFeedback()
        requestingNotifications = true
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationStatus = settings.authorizationStatus
            requestingNotifications = false
        }
    }
}

private extension View {
    @ViewBuilder
    func onboardingGlass(in shape: some InsettableShape, emphasized: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if emphasized {
                self.glassEffect(.regular.tint(.primary.opacity(0.12)).interactive(), in: shape)
            } else {
                self.glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            self
                .background(Color(uiColor: emphasized ? .tertiarySystemFill : .secondarySystemBackground), in: shape)
                .overlay {
                    shape.strokeBorder(Color.primary.opacity(emphasized ? 0.25 : 0.08), lineWidth: 0.75)
                }
        }
    }
}
