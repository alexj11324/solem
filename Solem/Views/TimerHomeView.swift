import StoreKit
import SwiftUI
import UIKit

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @EnvironmentObject private var reviewPrompt: ReviewPromptManager
    @EnvironmentObject private var promoOffer: PromoOfferManager
    @ObservedObject private var appleMusic = AppleMusicService.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview
    @State private var isShowingSettings = false
    @State private var isShowingSounds = false
    @State private var isShowingPricing = false
    @State private var isShowingWidgetGuide = false
    @AppStorage("solem.widgetGuide.shown.v1") private var hasShownWidgetGuide = false
    @State private var isShowingUpdatesInvite = false
    @AppStorage("solem.updatesInvite.shown.v1") private var hasShownUpdatesInvite = false
    @AppStorage("solem.onboarding.paywallShown.v1") private var hasShownOnboardingPaywall = false
    @State private var activePromoOffer: ProStore.PromoOffering?
    @State private var engagementTask: Task<Void, Never>?
    @State private var handledForegroundToken = 0
    @AppStorage("solem.proWelcome.completed.v1") private var hasSeenProWelcome = false
    @State private var tagSheet: FocusTagSheet.Target?
    @State private var sharedSession: FocusSession?
    @State private var preferredBadge: FocusBadge?
    @State private var exitPrompt: FocusExitPrompt?
    @State private var isEditingFocus = false
    @State private var showImmersiveControls = false
    @State private var autoHideControlsTask: Task<Void, Never>?
    @State private var scrolledThemeID: SolemTheme.ID?
    @State private var themeToastText: String?
    @State private var themeToastTask: Task<Void, Never>?
    @State private var rulerPosition: CGFloat = 25
    @State private var dragOrigin: Int?
    @GestureState private var isDraggingCountdown = false

    private var theme: SolemTheme { store.effectiveTheme }
    private var availableThemes: [SolemTheme] {
        let unlocked = SolemTheme.allCases.filter { store.canUse($0) }
        return unlocked.isEmpty ? [theme] : unlocked
    }
    private var focusMinutes: Int { FocusRulerScrollView.minutes(at: rulerPosition) }
    private var hideFocusChrome: Bool {
        store.mode == .focus && store.isRunning && !isEditingFocus && !showImmersiveControls
    }
    var body: some View {
        ZStack {
            // Native iOS horizontal paging between curated Metal themes with 1:1 finger tracking.
            backgroundPager

            Group {
                if store.mode != .focus && store.completedSession == nil {
                    let last = store.breakSession
                    BreakTimerView(
                        title: status ?? store.mode.title,
                        secondsRemaining: max(0, Int(store.remaining.rounded(.up))),
                        isRunning: store.isRunning,
                        hasStarted: store.hasStarted,
                        onToggle: store.toggleRunning,
                        onSkip: {
                            store.tapFeedback()
                            store.finishBreak()
                        },
                        onShare: last.map { session in
                            {
                                store.tapFeedback()
                                preferredBadge = nil
                                sharedSession = session
                            }
                        },
                        onSettings: openSettings
                    )
                    .transition(.opacity)
                } else if store.completedSession == nil {
                    Group {
                        if #available(iOS 26.0, *) {
                            GlassEffectContainer(spacing: 0) { timerFace }
                        } else {
                            timerFace
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.72), value: store.mode)
        }
        .overlay(alignment: .top) {
            if store.mode == .focus && !isEditingFocus && store.completedSession == nil {
                VStack(spacing: 12) {
                    if !hideFocusChrome {
                        focusToolbar
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                    if let themeToastText {
                        Text(themeToastText)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .solemGlassEffect(in: Capsule(), theme: theme)
                            .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.95), value: hideFocusChrome)
            }
        }
        .overlay(alignment: .bottom) {
            if store.mode == .focus && !isEditingFocus && store.completedSession == nil {
                ZStack {
                    if !hideFocusChrome {
                        soundscapePill
                            .padding(.bottom, 18)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.95), value: hideFocusChrome)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.48), value: isEditingFocus)
        .foregroundStyle(theme.timerForeground)
        .overlay {
            if let session = store.completedSession {
                FocusCompletionView(session: session, history: store.history, editTag: {
                    tagSheet = .session(session.id)
                }) { badge in
                    preferredBadge = badge
                    sharedSession = session
                }
                .id(session.id)
                .transition(.opacity)
            }
        }
        // Remove the result before the break's dark appearance can recolor it.
        .animation(reduceMotion || store.mode != .focus ? nil : .easeInOut(duration: 0.68),
                   value: store.completedSession?.id)
        .overlay {
            FocusExitSheet(prompt: exitPrompt) {
                exitPrompt = nil
            }
        }
        .onAppear {
            if scrolledThemeID == nil {
                scrolledThemeID = store.effectiveTheme.id
            }
            if isActivelyFocusing {
                syncFocusSound()
            }
            if promoOffer.foregroundEvaluationToken != handledForegroundToken {
                handledForegroundToken = promoOffer.foregroundEvaluationToken
                scheduleForegroundPromoEvaluation()
            }
        }
        .onChange(of: scrolledThemeID) { _, newID in
            guard let newID, newID != store.effectiveTheme.id,
                  let nextTheme = availableThemes.first(where: { $0.id == newID }) else { return }
            store.selectionFeedback()
            store.settings.theme = nextTheme
            showThemeToast(nextTheme.displayName)
        }
        .onChange(of: store.effectiveTheme.id) { _, newID in
            if scrolledThemeID != newID {
                scrolledThemeID = newID
            }
        }
        .onChange(of: store.mode) { oldMode, newMode in
            exitPrompt = nil
            showImmersiveControls = false
            syncFocusSound()
            if oldMode != .focus && newMode == .focus && !store.isRunning && !store.hasStarted
                && store.completedSession == nil && store.completedFocusSessions > 0 {
                scheduleAfterSessionEngagement()
            }
        }
        .onChange(of: store.isRunning) { _, running in
            if running { engagementTask?.cancel() }
            autoHideControlsTask?.cancel()
            showImmersiveControls = false
            syncFocusSound()
        }
        .onChange(of: store.completedSession?.id) { oldID, newID in
            if newID != nil {
                engagementTask?.cancel()
                exitPrompt = nil
                isShowingSounds = false
            } else if oldID != nil && store.mode == .focus && !store.isRunning && !store.hasStarted {
                scheduleAfterSessionEngagement()
            }
            syncFocusSound()
        }
        .onChange(of: promoOffer.foregroundEvaluationToken) { _, newToken in
            guard newToken != handledForegroundToken else { return }
            handledForegroundToken = newToken
            scheduleForegroundPromoEvaluation()
        }
        .onChange(of: store.settings.soundscape) {
            if !isShowingSounds {
                syncFocusSound()
            }
        }
        .onChange(of: isDraggingCountdown) { _, isDragging in
            if !isDragging { snap() }
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .sheet(isPresented: $isShowingSounds) {
            FocusSoundSheet(isFocusing: isActivelyFocusing)
        }
        .sheet(isPresented: $isShowingWidgetGuide) {
            WidgetGuideSheet()
        }
        .sheet(isPresented: $isShowingUpdatesInvite) {
            ProductUpdatesInviteSheet()
        }
        .fullScreenCover(isPresented: $isShowingPricing) {
            PricingView(catalogRevision: store.catalogRevision)
        }
        .sheet(item: $activePromoOffer) { offer in
            PromoOfferView(offer: offer)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $tagSheet) { target in
            FocusTagSheet(target: target)
        }
        .sheet(item: $sharedSession) { session in
            FocusShareView(session: session, history: store.history,
                           badges: store.awards.badges(for: session), preferred: preferredBadge)
        }
        .onOpenURL { url in
            engagementTask?.cancel()
            sharedSession = nil
            tagSheet = nil
            isShowingSettings = false
            isShowingSounds = false
            isShowingWidgetGuide = false
            isShowingUpdatesInvite = false
            if !pro.isTransacting { activePromoOffer = nil }
            exitPrompt = nil
            isEditingFocus = false
            store.openTimerURL(url)
        }
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            if newPhase != .active { engagementTask?.cancel() }
            store.updateSceneActivity(isActive: newPhase == .active)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            // An idle timer has no ticks to refresh daily streaks and limited editions at midnight.
            store.objectWillChange.send()
        }
    }

    private func openSettings() {
        store.tapFeedback()
        isShowingSettings = true
    }

    private var isActivelyFocusing: Bool {
        store.mode == .focus && store.isRunning && store.completedSession == nil
    }

    private var isIdleForEngagement: Bool {
        scenePhase == .active
            && store.mode == .focus
            && !store.isRunning
            && !store.hasStarted
            && store.completedSession == nil
            && !isShowingSettings
            && !isShowingSounds
            && !isShowingPricing
            && !isShowingWidgetGuide
            && !isShowingUpdatesInvite
            && !pro.isPricingVisible
            && !(pro.isPro && !hasSeenProWelcome)
            && activePromoOffer == nil
            && tagSheet == nil
            && sharedSession == nil
            && exitPrompt == nil
            && !isEditingFocus
    }

    private func scheduleAfterSessionEngagement() {
        engagementTask?.cancel()
        engagementTask = Task {
            try? await Task.sleep(for: .milliseconds(750))
            guard !Task.isCancelled, isIdleForEngagement else { return }

            if await presentPromoOfferIfEligible(moment: .afterSession) {
                return
            }

            guard !Task.isCancelled, isIdleForEngagement else { return }
            if !hasShownOnboardingPaywall && !pro.isPro && pro.isConfigured
                && ContentCatalog.hasProContent(in: ContentCatalog.current)
                && store.completedFocusSessions >= 1 {
                hasShownOnboardingPaywall = true
                promoOffer.markEngagementShownThisCycle()
                isShowingPricing = true
                return
            }

            if !hasShownWidgetGuide && store.completedFocusSessions >= 1 {
                hasShownWidgetGuide = true
                isShowingWidgetGuide = true
                return
            }

            if !hasShownUpdatesInvite && !PushTokenManager.shared.marketingOptIn && store.completedFocusSessions >= 1 {
                hasShownUpdatesInvite = true
                isShowingUpdatesInvite = true
                return
            }

            guard !Task.isCancelled, isIdleForEngagement else { return }
            let reviewConfig = ContentCatalog.effectiveReviewPrompt(in: ContentCatalog.current)
            if reviewPrompt.shouldPrompt(completedSessions: store.completedFocusSessions, config: reviewConfig) {
                reviewPrompt.recordPrompt()
                promoOffer.markEngagementShownThisCycle()
                requestReview()
            }
        }
    }

    private func scheduleForegroundPromoEvaluation() {
        engagementTask?.cancel()
        engagementTask = Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, isIdleForEngagement else { return }
            if await presentPromoOfferIfEligible(moment: .onForeground) {
                return
            }
            guard !Task.isCancelled, isIdleForEngagement else { return }
            if !hasShownUpdatesInvite && !PushTokenManager.shared.marketingOptIn
                && (store.completedFocusSessions >= 1 || hasShownWidgetGuide) {
                hasShownUpdatesInvite = true
                isShowingUpdatesInvite = true
            }
        }
    }

    private func presentPromoOfferIfEligible(moment: CatalogPromoOffer.TriggerMoment) async -> Bool {
        let catalog = ContentCatalog.current
        guard let config = catalog?.promoOffer else { return false }
        let shouldAttempt = promoOffer.shouldAttempt(
            config: config,
            moment: moment,
            completedSessions: store.completedFocusSessions,
            isPro: pro.isPro,
            isPurchasesConfigured: pro.isConfigured,
            hasProContent: ContentCatalog.hasProContent(in: catalog)
        )
        guard shouldAttempt else { return false }

        guard let offer = await pro.loadPromoOffering(for: config) else { return false }
        guard !Task.isCancelled, isIdleForEngagement, !pro.isPro else { return false }

        promoOffer.recordDisplay(campaignID: config.campaignID)
        activePromoOffer = offer
        return true
    }

    private func syncFocusSound() {
        FocusSoundPlayer.shared.sync(soundscape: store.settings.soundscape, isFocusing: isActivelyFocusing)
        appleMusic.sync(isFocusing: isActivelyFocusing)
    }

    private var backgroundPager: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 0) {
                ForEach(availableThemes) { candidate in
                    MetalThemeBackground(
                        theme: candidate,
                        reduceMotion: reduceMotion,
                        isAnimating: store.mode == .focus && scenePhase == .active
                            && !isShowingSettings && !isShowingSounds && !isShowingPricing
                            && !isShowingWidgetGuide && !isShowingUpdatesInvite
                            && activePromoOffer == nil && sharedSession == nil && tagSheet == nil
                            && store.completedSession == nil
                            && (scrolledThemeID == nil || scrolledThemeID == candidate.id)
                    )
                    .containerRelativeFrame([.horizontal, .vertical])
                    .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                        content
                            .opacity(phase.isIdentity ? 1.0 : 0.88)
                    }
                    .id(candidate.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $scrolledThemeID)
        .scrollDisabled(store.mode != .focus || store.isRunning || isEditingFocus || store.completedSession != nil)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .contentShape(Rectangle())
        .onTapGesture {
            if isEditingFocus {
                store.tapFeedback()
                isEditingFocus = false
                return
            }
            guard store.mode == .focus && store.isRunning else { return }
            toggleImmersiveControls()
        }
    }

    private func toggleImmersiveControls() {
        autoHideControlsTask?.cancel()
        let nextVisible = !showImmersiveControls
        withAnimation(reduceMotion ? nil : .easeInOut(duration: nextVisible ? 0.85 : 1.05)) {
            showImmersiveControls = nextVisible
        }
        if nextVisible {
            autoHideControlsTask = Task {
                try? await Task.sleep(for: .seconds(5))
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.15)) {
                    showImmersiveControls = false
                }
            }
        }
    }

    private func showThemeToast(_ title: String) {
        themeToastTask?.cancel()
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.55)) {
            themeToastText = title
        }
        themeToastTask = Task {
            try? await Task.sleep(for: .milliseconds(1600))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.75)) {
                themeToastText = nil
            }
        }
    }

    private var soundscapePill: some View {
        let current = store.settings.soundscape
        let musicName = appleMusic.selectedPlaylistName
        let symbol = musicName != nil ? "music.note" : current.symbolName
        let label = musicName ?? (current == .off ? String(localized: "Sound") : current.displayName)
        return Button {
            store.tapFeedback()
            isShowingSounds = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.medium))
                Text(label)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .frame(maxWidth: 190)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .opacity(0.55)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .solemGlassEffect(in: Capsule(), theme: theme)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Focus soundscape")
        .accessibilityValue(label)
        .accessibilityHint("Opens the soundscape and Apple Music picker.")
    }

    private var showsProToolbarButton: Bool {
        !pro.isPro && pro.isConfigured && ContentCatalog.hasProContent(in: ContentCatalog.current)
    }

    private var proToolbarButton: some View {
        Button {
            store.tapFeedback()
            isShowingPricing = true
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "sun.max.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.isDark ? solemProGold : Color(red: 0.85, green: 0.36, blue: 0.21))
                Text("Pro")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(minHeight: 30)
            .contentShape(Rectangle())
        }
        .timerButtonStyle(shape: .capsule, theme: theme)
        .accessibilityLabel("Solem Pro pricing")
        .accessibilityIdentifier("toolbarPro")
    }

    private var focusToolbar: some View {
        HStack(spacing: 10) {
            if !store.hasStarted {
                tagButton.frame(maxWidth: 180, alignment: .leading)
            } else if let tag = store.tag(for: store.selectedTagID) {
                HStack(spacing: 7) {
                    Image(systemName: "tag")
                    Text(tag.displayName).lineLimit(1)
                }
                .font(.body.weight(.medium))
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .solemGlassEffect(in: Capsule(), theme: theme)
                .frame(maxWidth: 180, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Focus tag")
                .accessibilityValue(tag.displayName)
            }
            Spacer(minLength: 0)
            if showsProToolbarButton {
                proToolbarButton
                    .layoutPriority(1)
            }
            repeatButton
                .layoutPriority(1)
            Button(action: openSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.title3.weight(.medium))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .timerButtonStyle(shape: .circle, theme: theme)
            .accessibilityLabel("Settings")
            .layoutPriority(1)
        }
        .controlSize(.large)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 22)
        .padding(.top, 10)
    }

    private var repeatButton: some View {
        let repeating = Binding(get: { store.repeats }, set: { enabled in
            let previous = store.repeats
            store.setRepeating(enabled)
            if store.repeats != previous { store.selectionFeedback() }
        })
        let button = Button {
            if !store.canUse(.intervals) {
                store.tapFeedback()
                isShowingPricing = true
            } else {
                repeating.wrappedValue.toggle()
            }
        } label: {
            Image(systemName: "repeat")
                .font(.title3.weight(.medium))
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        return Group {
            if store.repeats && store.canUse(.intervals) {
                button
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.circle)
                    .tint(theme.timerForeground)
                    .foregroundStyle(theme.timerBackground)
            } else {
                button.timerButtonStyle(shape: .circle, theme: theme)
            }
        }
        .accessibilityRepresentation {
            if store.canUse(.intervals) {
                Toggle("Auto-Repeat", isOn: repeating)
                    .accessibilityIdentifier("autoRepeat")
                    .accessibilityHint("Auto-Repeat only runs for timed sessions. Your choice is saved for later.")
            } else {
                Button("Auto-Repeat") {
                    store.tapFeedback()
                    isShowingPricing = true
                }
                .accessibilityIdentifier("autoRepeat")
                .accessibilityValue("Solem Pro required")
                .accessibilityHint("Upgrade to Solem Pro to enable Auto-Repeat.")
            }
        }
    }

    private var timerFace: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.76, geometry.size.height * 0.62, 460)
            let center = (geometry.size.height + geometry.safeAreaInsets.bottom - geometry.safeAreaInsets.top) / 2
            if let status {
                let title = Text(status)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                Group {
                    if theme.needsTimerContrast {
                        title.padding(.vertical, 6)
                            .solemGlassEffect(in: Capsule(), theme: theme)
                            .padding(.vertical, -6)
                    } else {
                        title.shadow(color: .black.opacity(theme.isDark ? 0.3 : 0), radius: 3, y: 1)
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .frame(height: max(0, center - width * 0.20 - 22))
                .frame(maxWidth: .infinity)
            }
            countdown(width: width)
                .position(x: geometry.size.width / 2, y: center)
            let controlTop = center + width * 0.20
            if isEditingFocus {
                durationEditor
                    .frame(width: width)
                    .position(x: geometry.size.width / 2, y: controlTop + 98)
            } else {
                controls
                    .font(.title2.weight(.semibold))
                    .position(x: geometry.size.width / 2, y: controlTop + 64)
            }
        }
    }

    private var status: String? {
        if isEditingFocus {
            return focusMinutes == FocusSettings.unlimited
                ? String(localized: "Unlimited focus")
                : String(localized: "Focus duration")
        }
        if store.countUpStart != nil { return String(localized: "Unlimited focus") }
        if store.hasStarted && !store.isRunning { return String(localized: "\(store.mode.title) · Paused") }
        if store.mode == .focus && !store.hasStarted { return nil }
        return store.mode.title
    }

    private var tagButton: some View {
        let tag = store.tag(for: store.selectedTagID)
        return Button {
            store.tapFeedback()
            tagSheet = .next
        } label: {
            if let tag {
                HStack(spacing: 7) {
                    Image(systemName: "tag")
                    Text(tag.displayName).lineLimit(1)
                }
                .font(.body.weight(.medium))
                .frame(minHeight: 30)
                .contentShape(Rectangle())
            } else {
                Image(systemName: "tag")
                    .font(.title3.weight(.medium))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
        }
        .timerButtonStyle(shape: tag == nil ? .circle : .capsule, theme: theme)
        .accessibilityLabel("Focus tag")
        .accessibilityValue(tag?.displayName ?? String(localized: "Untagged"))
        .accessibilityIdentifier("focusTag")
    }

    @ViewBuilder
    private func countdown(width: CGFloat) -> some View {
        if let start = store.countUpStart {
            TimelineView(.periodic(from: start, by: 1)) { context in
                GlassCountdown(seconds: max(0, Int(context.date.timeIntervalSince(start))),
                               isElapsed: true, width: width, theme: theme)
            }
        } else if store.mode == .focus && !store.hasStarted {
            let minutes = isEditingFocus ? focusMinutes : store.settings.focusMinutes
            GlassCountdown(seconds: minutes * 60, isUnlimited: minutes == FocusSettings.unlimited,
                           width: width, theme: theme)
                .contentShape(Rectangle())
                .onTapGesture { beginEditing() }
                .gesture(LongPressGesture(minimumDuration: 0.3)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .updating($isDraggingCountdown) { phase, isDragging, _ in
                        if case .second(true, let drag) = phase {
                            isDragging = drag != nil
                        }
                    }
                    .onChanged { phase in
                        if case .second(true, let drag) = phase {
                            beginEditing()
                            if let drag { scrub(drag.translation.width) }
                        }
                    }
                    .onEnded { _ in snap() })
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Focus duration")
                .accessibilityValue(durationLabel(minutes))
                .accessibilityAction { beginEditing() }
                .accessibilityHidden(isEditingFocus)
        } else {
            GlassCountdown(seconds: max(Int(store.remaining.rounded(.up)), 0),
                           remainingFraction: store.remainingFraction, width: width, theme: theme)
        }
    }

    private func beginEditing() {
        guard !isEditingFocus else { return }
        store.tapFeedback()
        rulerPosition = CGFloat(store.settings.focusMinutes)
        dragOrigin = nil
        isEditingFocus = true
    }

    private func durationLabel(_ minutes: Int) -> String {
        minutes == FocusSettings.unlimited ? String(localized: "Unlimited") : String(localized: "\(minutes) minutes")
    }

    private func scrub(_ translation: CGFloat) {
        let origin = dragOrigin ?? focusMinutes
        dragOrigin = origin
        rulerPosition = min(CGFloat(FocusSettings.focusRange.upperBound),
                            max(0, CGFloat(origin) - translation / FocusRulerScrollView.tickSpacing))
    }

    private func snap() {
        guard dragOrigin != nil else { return }
        dragOrigin = nil
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
            rulerPosition = CGFloat(focusMinutes)
        }
    }

    private func step(_ delta: Int) {
        rulerPosition = CGFloat(FocusSettings.adjustedFocus(focusMinutes, by: delta))
    }

    private var minuteRuler: some View {
        Canvas { context, size in
            let tickSpacing = FocusRulerScrollView.tickSpacing
            let ink = theme.timerForeground
            let minorOpacity = theme.needsTimerContrast ? 0.60 : 0.40
            let center = size.width / 2
            let ticks = Int(ceil(center / tickSpacing)) + 3
            let lower = max(0, focusMinutes - ticks)
            let upper = min(FocusSettings.focusRange.upperBound, focusMinutes + ticks)
            for minute in lower...upper {
                if minute > 0 && minute < FocusSettings.focusRange.lowerBound { continue }
                let x = center + (CGFloat(minute) - rulerPosition) * tickSpacing
                let major = minute.isMultiple(of: 5)
                let rect = CGRect(x: x - 0.75, y: 6, width: 1.5, height: major ? 20 : 10)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.75),
                             with: .color(ink.opacity(major ? 0.82 : minorOpacity)))
                if major {
                    let label = minute == FocusSettings.unlimited ? "∞" : String(minute)
                    let text = Text(label).font(.system(size: minute == 0 ? 19 : 13, weight: .medium))
                        .foregroundColor(ink)
                    context.draw(text, at: CGPoint(x: x, y: 40))
                }
            }
            let pointer = CGRect(x: center - 1.75, y: 2, width: 3.5, height: 27)
            context.fill(Path(roundedRect: pointer, cornerRadius: 2), with: .color(ink))
        }
        .frame(height: 52)
        .mask(LinearGradient(colors: [.clear, .black, .black, .black, .black, .black, .clear],
                             startPoint: .leading, endPoint: .trailing))
        .overlay {
            GeometryReader { geometry in
                FocusRulerScrollView(position: $rulerPosition, viewportSize: geometry.size, reduceMotion: reduceMotion)
            }
        }
        .accessibilityRepresentation {
            // The first stop is unlimited. The next stop is the shortest timed session.
            let range = FocusSettings.focusRange
            let position = Binding<Double>(
                get: { focusMinutes == FocusSettings.unlimited ? 0 : Double(focusMinutes - range.lowerBound + 1) },
                set: { value in
                    let stop = Int(value.rounded())
                    rulerPosition = CGFloat(stop == 0 ? FocusSettings.unlimited : range.lowerBound + stop - 1)
                }
            )
            Slider(value: position, in: 0...Double(range.count), step: 1) {
                Text("Focus duration")
            }
            .accessibilityValue(durationLabel(focusMinutes))
        }
    }

    private var durationEditor: some View {
        VStack(spacing: 18) {
            HStack(spacing: 2) {
                Button {
                    step(-1)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes == FocusSettings.unlimited)
                .accessibilityLabel(focusMinutes == FocusSettings.focusRange.lowerBound
                                    ? "Unlimited focus" : "Subtract one minute")

                minuteRuler

                Button {
                    step(1)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes >= FocusSettings.focusRange.upperBound)
                .accessibilityLabel(focusMinutes == FocusSettings.unlimited
                                    ? "Set to 5 minutes" : "Add one minute")
            }
            .buttonStyle(.plain)
            .padding(8)
            .solemGlassEffect(in: Capsule(), theme: theme)
            .sensoryFeedback(.selection, trigger: focusMinutes) { _, _ in store.settings.soundAndHaptics }

            HStack(spacing: 18) {
                Button {
                    store.tapFeedback()
                    isEditingFocus = false
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Cancel")
                Button {
                    store.tapFeedback()
                    store.settings.focusMinutes = focusMinutes
                    isEditingFocus = false
                } label: {
                    Image(systemName: "checkmark")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Save duration")
            }
            .font(.title2.weight(.semibold))
            .timerButtonStyle(theme: theme)
        }
        .accessibilityAction(.escape) { isEditingFocus = false }
    }

    @ViewBuilder
    private var controls: some View {
        ZStack {
            if store.countUpStart != nil {
                if !hideFocusChrome {
                    HStack(spacing: 18) {
                        stopButton
                        Button {
                            if !store.finishCountUp() {
                                store.tapFeedback()
                                exitPrompt = .minimum
                            }
                        } label: {
                            Image(systemName: "checkmark")
                                .frame(width: 44, height: 44)
                                .contentShape(Circle())
                        }
                        .accessibilityLabel("Finish session")
                    }
                    .timerButtonStyle(shape: .circle, theme: theme)
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                }
            } else if store.mode == .focus && store.isRunning {
                // During active focus: hidden until screen tap, then reveals a clean Pause button.
                if !hideFocusChrome {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.65)) {
                            store.toggleRunning()
                        }
                    } label: {
                        Image(systemName: "pause.fill")
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .timerButtonStyle(shape: .circle, theme: theme)
                    .accessibilityLabel("Pause focus")
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                }
            } else if store.mode == .focus && store.hasStarted && !store.isRunning {
                // Once paused: reveal Resume (Play) and Stop (square) side by side.
                HStack(spacing: 18) {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.72)) {
                            store.toggleRunning()
                        }
                    } label: {
                        Image(systemName: "play.fill")
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("Resume focus")

                    stopButton
                }
                .timerButtonStyle(shape: .circle, theme: theme)
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            } else {
                HStack(spacing: 18) {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.72)) {
                            store.toggleRunning()
                        }
                    } label: {
                        Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel(store.isRunning ? "Pause timer" : store.hasStarted ? "Resume timer" : "Start timer")
                }
                .timerButtonStyle(shape: .circle, theme: theme)
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.95), value: hideFocusChrome)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.72), value: store.isRunning)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.72), value: store.hasStarted)
    }

    private var stopButton: some View {
        Button {
            store.refreshFromClock()
            if store.mode == .focus && store.hasStarted {
                store.tapFeedback()
                exitPrompt = .giveUp(for: store)
            }
        } label: {
            Image(systemName: "stop.fill")
                .font(.title3.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .accessibilityLabel("End session")
    }
}

private struct FocusRulerScrollView: UIViewRepresentable {
    static let tickSpacing: CGFloat = 10

    @Binding var position: CGFloat
    var viewportSize: CGSize
    var reduceMotion: Bool

    static func minutes(at position: CGFloat) -> Int {
        let range = FocusSettings.focusRange
        if position < CGFloat(range.lowerBound) / 2 {
            return FocusSettings.unlimited
        }
        return min(range.upperBound, max(range.lowerBound, Int(position.rounded())))
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(position: $position)
    }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = UIScrollView()
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.scrollsToTop = false
        scrollView.decelerationRate = .fast
        scrollView.semanticContentAttribute = .forceLeftToRight
        scrollView.accessibilityElementsHidden = true
        scrollView.addGestureRecognizer(UITapGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.settleAfterTap(_:))
        ))
        scrollView.delegate = context.coordinator
        return scrollView
    }

    func updateUIView(_ scrollView: UIScrollView, context: Context) {
        context.coordinator.update(scrollView, position: $position, viewportSize: viewportSize, reduceMotion: reduceMotion)
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        private var position: Binding<CGFloat>
        private var lastPublishedPosition: CGFloat?
        private var isUpdating = false
        private var reduceMotion = false

        init(position: Binding<CGFloat>) {
            self.position = position
        }

        func update(_ scrollView: UIScrollView, position: Binding<CGFloat>, viewportSize: CGSize, reduceMotion: Bool) {
            self.position = position
            self.reduceMotion = reduceMotion
            let requestedPosition = position.wrappedValue
            let contentSize = CGSize(
                width: viewportSize.width + CGFloat(FocusSettings.focusRange.upperBound) * FocusRulerScrollView.tickSpacing,
                height: viewportSize.height
            )

            // A scroll update already rendered by SwiftUI must leave UIKit's momentum alone.
            isUpdating = true
            defer { isUpdating = false }
            let allowsBounce = !reduceMotion
            if scrollView.bounces != allowsBounce {
                scrollView.bounces = allowsBounce
            }
            let isResize = scrollView.contentSize != contentSize
            if isResize {
                scrollView.contentSize = contentSize
            }
            let hasNewPosition = requestedPosition != lastPublishedPosition
            if hasNewPosition {
                if #available(iOS 17.4, *), scrollView.isDecelerating {
                    scrollView.stopScrollingAndZooming()
                }
            }
            if hasNewPosition || isResize {
                scrollView.setContentOffset(offset(for: requestedPosition), animated: false)
                lastPublishedPosition = requestedPosition
            }
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            // A step or countdown scrub can arrive before SwiftUI updates the scroll view.
            guard !isUpdating, position.wrappedValue == lastPublishedPosition else { return }
            let currentPosition = scrollView.contentOffset.x / FocusRulerScrollView.tickSpacing
            guard currentPosition != lastPublishedPosition else { return }
            lastPublishedPosition = currentPosition
            position.wrappedValue = currentPosition
        }

        func scrollViewWillEndDragging(
            _ scrollView: UIScrollView,
            withVelocity velocity: CGPoint,
            targetContentOffset: UnsafeMutablePointer<CGPoint>
        ) {
            let projected = reduceMotion ? scrollView.contentOffset : targetContentOffset.pointee
            targetContentOffset.pointee = snappedOffset(for: projected)
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if reduceMotion || !decelerate {
                settle(scrollView, animated: !reduceMotion)
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            guard !isUpdating, !scrollView.isTracking else { return }
            settle(scrollView, animated: false)
        }

        @objc func settleAfterTap(_ gesture: UITapGestureRecognizer) {
            // A tap can catch the ruler between ticks without starting a second drag.
            guard let scrollView = gesture.view as? UIScrollView else { return }
            settle(scrollView, animated: !reduceMotion)
        }

        private func settle(_ scrollView: UIScrollView, animated: Bool) {
            let target = snappedOffset(for: scrollView.contentOffset)
            guard target != scrollView.contentOffset else { return }
            scrollView.setContentOffset(target, animated: animated)
        }

        private func snappedOffset(for offset: CGPoint) -> CGPoint {
            let position = offset.x / FocusRulerScrollView.tickSpacing
            return self.offset(for: CGFloat(FocusRulerScrollView.minutes(at: position)))
        }

        private func offset(for position: CGFloat) -> CGPoint {
            CGPoint(x: position * FocusRulerScrollView.tickSpacing, y: 0)
        }
    }
}
