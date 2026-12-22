import SwiftUI

private struct DurationField: Identifiable {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let key: WritableKeyPath<FocusSettings, Int>
    let range: ClosedRange<Int>
    let presets: [Int]

    var id: WritableKeyPath<FocusSettings, Int> { key }

    static let fields = [
        DurationField(
            title: "Focus Session",
            detail: "Choose how long each session lasts, or pick Unlimited to count up. 25 minutes is an easy place to start.",
            key: \.focusMinutes,
            range: FocusSettings.focusRange,
            presets: [FocusSettings.unlimited, 15, 25, 45, 60]
        ),
        DurationField(
            title: "Pomodoro Cycle",
            detail: "How many focus sessions you complete before a long break. Four sessions is the classic Pomodoro cycle.",
            key: \.sessionsBeforeLongBreak,
            range: 1...12,
            presets: [2, 4, 6, 8]
        ),
        DurationField(
            title: "Short Break",
            detail: "A brief pause after each session to step away and reset.",
            key: \.shortBreakMinutes,
            range: 1...60,
            presets: [3, 5, 10, 15]
        ),
        DurationField(
            title: "Long Break",
            detail: "Take a longer break after a full cycle to recharge.",
            key: \.longBreakMinutes,
            range: 1...120,
            presets: [10, 15, 20, 30]
        )
    ]

    func formatted(_ value: Int) -> String {
        if key == \.focusMinutes && value == FocusSettings.unlimited { return String(localized: "Unlimited") }
        if key == \.sessionsBeforeLongBreak {
            return String(localized: "\(value) sessions")
        }
        return String(localized: "\(value) min")
    }
}

struct SettingsView: View {
    private enum Destination: Hashable { case stats, achievements, benefits }

    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @EnvironmentObject private var sync: FocusSync
    @EnvironmentObject private var health: FocusHealth
    @EnvironmentObject private var dailyReminder: DailyFocusReminder
    @ObservedObject private var alarmManager = FocusAlarmManager.shared
    @ObservedObject private var pushTokens = PushTokenManager.shared
    @Environment(\.self) private var environment
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @AppStorage("solem.onboarding.completed.v10") private var hasCompletedOnboarding = true
    @State private var destination: Destination?
    @State private var editingDuration: DurationField?
    @State private var showingThemes = false
    @State private var showingPricing = false
    @State private var showingWidgetGuide = false

    private var theme: SolemTheme { store.effectiveTheme }
    private var switchTint: Color { .blue }

    private var isAutoRepeatUnavailable: Bool {
        store.countUpStart != nil || (!store.hasStarted && store.settings.focusMinutes == 0)
    }

    private var appVersionLabel: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return "Solem \(version)"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if pro.isConfigured && !pro.isPro {
                    proBanner
                }

                themeBanner

                settingsGroup("Progress") {
                    Button { open(.stats) } label: {
                        navigationRow(
                            "Stats",
                            detail: "See your focus trends, time by tag, and peak hours.",
                            showsProBadge: !store.canUse(.focusStats)
                        )
                    }
                    Button { open(.achievements) } label: {
                        let badges = store.awards.collection
                        navigationRow(
                            "Achievements",
                            detail: "Track milestones for completed sessions, hours, and daily streaks.",
                            value: "\(badges.filter(store.awards.isEarned).count) / \(badges.count)"
                        )
                    }
                    if pro.isPro {
                        Button { open(.benefits) } label: {
                            navigationRow(
                                "Solem Pro",
                                detail: "Your membership is active. See what’s included."
                            )
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    settingsGroup("Pomodoro") {
                        ForEach(DurationField.fields) { field in
                            durationRow(field)
                        }
                        autoRepeatRow
                    }
                    if store.hasStarted {
                        Text("Duration changes apply to your next session.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14)
                    }
                }

                settingsGroup("Experience") {
                    preferenceRow(
                        "Sound & Haptics",
                        detail: "Gentle chimes and haptics when sessions start and end.",
                        value: $store.settings.soundAndHaptics
                    )
                    preferenceRow(
                        "Keep Screen On",
                        detail: "Prevent Auto-Lock so your timer stays visible while you focus.",
                        value: $store.settings.keepScreenOnDuringFocus
                    )
                    if alarmManager.isSupported {
                        systemAlarmRow
                    }
                    dailyReminderRows
                    preferenceRow(
                        "Product Updates & Offers",
                        detail: "Occasional alerts for new themes, features, and special offers.",
                        value: Binding(
                            get: { pushTokens.marketingOptIn },
                            set: { enabled in Task { await pushTokens.setMarketingOptIn(enabled) } }
                        )
                    )
                    Button {
                        store.tapFeedback()
                        showingWidgetGuide = true
                    } label: {
                        navigationRow(
                            "Home Screen Widget",
                            detail: "Keep your timer and daily streak one glance away."
                        )
                    }
                }

                syncSection

                settingsGroup("About & Support") {
                    Button {
                        store.tapFeedback()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            hasCompletedOnboarding = false
                        }
                    } label: {
                        navigationRow(
                            "Welcome Guide",
                            detail: "View the Solem intro again."
                        )
                    }
                    resourceLink(
                        "Rate Solem",
                        detail: "Enjoying Solem? Leave a quick rating on the App Store.",
                        url: ReviewPromptManager.appStoreReviewURL.absoluteString
                    )
                    resourceLink(
                        "Support",
                        detail: "Questions, feedback, or bug reports—we read every message.",
                        url: "https://getsolem.com/support/"
                    )
                    resourceLink("Privacy Policy", url: "https://getsolem.com/privacy/")
                    resourceLink("Terms of Use", url: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
                }

                Text(appVersionLabel)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                    .padding(.bottom, 12)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $destination) { page in
            switch page {
            case .stats:
                StatsView()
            case .achievements:
                AchievementsView()
            case .benefits:
                ScrollView {
                    ProBenefitsView()
                        .frame(maxWidth: 540)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle("Solem Pro")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", systemImage: "xmark") {
                    store.tapFeedback()
                    dismiss()
                }
            }
        }
        .fullScreenCover(isPresented: $showingPricing) {
            PricingView(catalogRevision: ContentCatalog.current?.revision)
        }
        .sheet(item: $editingDuration) { field in
            DurationEditView(field: field, value: $store.settings[dynamicMember: field.key])
                .presentationDetents([.height(280), .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingThemes) {
            ThemePicker(catalogRevision: ContentCatalog.current?.revision, selectedTheme: theme)
        }
        .sheet(isPresented: $showingWidgetGuide) {
            WidgetGuideSheet()
        }
        .tint(.primary)
    }

    private func open(_ page: Destination) {
        store.tapFeedback()
        destination = page
    }

    private var systemAlarmRow: some View {
        let isProLocked = !store.canUse(.systemAlarm)
        return Group {
            if isProLocked {
                Button {
                    store.tapFeedback()
                    showingPricing = true
                } label: {
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 7) {
                                Text("System Alarm")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                proBadge
                            }
                            Text("Ring through Silent and Focus mode when a timer finishes.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    preferenceRow(
                        "System Alarm",
                        detail: "Ring through Silent and Focus mode when a timer finishes.",
                        value: Binding(
                            get: { store.settings.useSystemAlarm },
                            set: { enabled in
                                if !enabled {
                                    store.settings.useSystemAlarm = false
                                    alarmManager.cancelActiveAlarm()
                                    return
                                }
                                Task {
                                    let granted = await alarmManager.requestAuthorization()
                                    store.settings.useSystemAlarm = granted
                                }
                            }
                        )
                    )
                    if alarmManager.authorizationDenied {
                        permissionSettingsHint("Allow Alarms in iOS Settings to enable System Alarm.")
                    }
                }
            }
        }
    }

    private var dailyReminderRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            preferenceRow(
                "Daily Focus Reminder",
                detail: "A gentle daily nudge to start a quiet focus session.",
                value: Binding(
                    get: { dailyReminder.isEnabled },
                    set: { enabled in
                        Task { await dailyReminder.setEnabled(enabled) }
                    }
                )
            )
            if dailyReminder.isEnabled {
                Divider().padding(.leading, 18)
                HStack {
                    Text("Reminder Time")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    DatePicker(
                        "Reminder Time",
                        selection: Binding(
                            get: { dailyReminder.reminderTime },
                            set: { date in Task { await dailyReminder.setTime(date) } }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(minHeight: 54)
            }
            if dailyReminder.permissionDenied {
                permissionSettingsHint("Allow Notifications in iOS Settings to receive daily reminders.")
            }
        }
    }

    private func permissionSettingsHint(_ message: LocalizedStringKey) -> some View {
        HStack(spacing: 10) {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Open Settings") {
                store.tapFeedback()
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.footnote.weight(.medium))
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    private var proBanner: some View {
        Button {
            store.tapFeedback()
            showingPricing = true
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "sun.max.fill")
                            .font(.subheadline)
                        Text("Solem Pro")
                            .font(.headline)
                    }
                    Text("Unlock all themes, focus stats, custom tags, Auto-Repeat, and iCloud sync")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.86))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Text("Explore")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 0.68, green: 0.25, blue: 0.12))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.white, in: Capsule())
                    .fixedSize()
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.87, green: 0.37, blue: 0.22),
                        Color(red: 0.76, green: 0.28, blue: 0.16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Solem Pro pricing")
    }

    private var themeBanner: some View {
        let showsSun = theme.engine == .amberSun
        let ink = showsSun ? Color.black : Color.white
        return Button {
            store.tapFeedback()
            showingThemes = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Theme")
                        .font(.subheadline)
                        .foregroundStyle(ink.opacity(0.8))
                    Text(theme.displayName)
                        .font(.title3.weight(.semibold))
                    Text("Choose the backdrop for your timer")
                        .font(.footnote)
                        .foregroundStyle(ink.opacity(0.74))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(ink)
            .padding(20)
            .frame(minHeight: 108)
            .background {
                ThemePreview(theme: theme, isCovered: showingThemes || showingPricing || editingDuration != nil)
                    .overlay {
                        if !showsSun {
                            LinearGradient(
                                colors: theme.isDark
                                    ? [.black.opacity(0.82), .black.opacity(0.50), .black.opacity(0.15)]
                                    : [.black.opacity(0.78), .black.opacity(0.52), .black.opacity(0.46)],
                                startPoint: .leading, endPoint: .trailing
                            )
                        }
                    }
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var autoRepeatRow: some View {
        let isProLocked = !store.canUse(.intervals)
        let detail: LocalizedStringKey = (!isProLocked && isAutoRepeatUnavailable)
            ? "Auto-Repeat only runs for timed sessions. Your choice is saved for later."
            : "Automatically start breaks and your next session without tapping."
        return Group {
            if isProLocked {
                Button {
                    store.tapFeedback()
                    showingPricing = true
                } label: {
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 7) {
                                Text("Auto-Repeat")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.primary)
                                proBadge
                            }
                            Text(detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .frame(minHeight: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue("Solem Pro required")
            } else {
                preferenceRow(
                    "Auto-Repeat",
                    detail: detail,
                    value: Binding(get: { store.repeats }, set: store.setRepeating)
                )
            }
        }
    }

    private var proBadge: some View {
        Text("PRO")
            .font(.caption2.weight(.bold))
            .tracking(0.4)
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(red: 0.85, green: 0.36, blue: 0.21), in: Capsule())
    }

    private func settingsGroup<Rows: View>(_ title: LocalizedStringKey, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 14)
            VStack(spacing: 0, content: rows)
                .buttonStyle(.plain)
                .padding(.vertical, 6)
                .background(
                    Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
        }
    }

    private func navigationRow(
        _ title: LocalizedStringKey,
        detail: LocalizedStringKey? = nil,
        value: String? = nil,
        showsProBadge: Bool = false
    ) -> some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    if showsProBadge {
                        proBadge
                    }
                }
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                if let value {
                    Text(value)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .fixedSize()
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
    }

    private func resourceLink(
        _ title: LocalizedStringKey,
        detail: LocalizedStringKey? = nil,
        url: String
    ) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    if let detail {
                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func durationRow(_ field: DurationField) -> some View {
        let value = field.formatted(store.settings[keyPath: field.key])
        let stacked = typeSize.isAccessibilitySize
        return Button {
            store.tapFeedback()
            editingDuration = field
        } label: {
            Group {
                if stacked {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(field.title)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        Text(field.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(value)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                } else {
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(field.title)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(field.detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 6) {
                            Text(value)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .fixedSize()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(field.title)
        .accessibilityValue(value)
    }

    private var syncSection: some View {
        let canSyncCloud = store.canUse(.cloudSync)
        let canSyncHealth = store.canUse(.appleHealth)
        return VStack(alignment: .leading, spacing: 8) {
            settingsGroup("Apple Services") {
                AppleMusicConnectionRow()
                Divider().padding(.leading, 60)
                if canSyncCloud {
                    syncRow(
                        "iCloud Sync",
                        detail: "Automatically sync your focus history, tags, and settings across all your devices.",
                        status: sync.canRetry ? nil : sync.status,
                        isOn: Binding(get: { sync.isEnabled }, set: sync.setEnabled)
                    ) {
                        ICloudIcon(size: 28)
                    }
                    if sync.canRetry {
                        let retryLayout = typeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                            : AnyLayout(HStackLayout(spacing: 12))
                        retryLayout {
                            Text(sync.status)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Button {
                                store.tapFeedback()
                                sync.activate()
                            } label: {
                                Text("Retry")
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .frame(minWidth: 61, minHeight: 32)
                                    .background(Color(uiColor: .secondarySystemFill), in: Capsule())
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .fixedSize()
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 10)
                    }
                    if sync.canResume {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("This includes history, tags, and settings changed while another Apple Account was active.")
                                .font(.footnote).foregroundStyle(.secondary)
                            Button {
                                store.tapFeedback()
                                sync.resumeAfterAccountChange()
                            } label: {
                                Text("Sync all local changes to this account")
                                    .font(.subheadline.weight(.medium))
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(minHeight: 44)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                    }
                } else {
                    Button {
                        store.tapFeedback()
                        showingPricing = true
                    } label: {
                        HStack(spacing: 12) {
                            ICloudIcon(size: 28)
                                .frame(width: 30, height: 32)
                            navigationRow(
                                "iCloud Sync",
                                detail: "Automatically sync your focus history, tags, and settings across all your devices.",
                                showsProBadge: true
                            )
                        }
                    }
                    .accessibilityValue("Solem Pro required")
                }

                Divider().padding(.leading, 60)
                if canSyncHealth {
                    syncRow(
                        "Apple Health",
                        detail: "Automatically save completed focus sessions as Mindful Minutes.",
                        status: health.status,
                        isOn: Binding(get: { health.isEnabled }, set: health.setEnabled)
                    ) {
                        AppleHealthIcon(size: 28)
                    }
                    .disabled(!health.isAvailable || health.isRequesting)
                } else {
                    Button {
                        store.tapFeedback()
                        showingPricing = true
                    } label: {
                        HStack(spacing: 12) {
                            AppleHealthIcon(size: 28)
                                .frame(width: 30, height: 32)
                            navigationRow(
                                "Apple Health",
                                detail: "Automatically save completed focus sessions as Mindful Minutes.",
                                showsProBadge: true
                            )
                        }
                    }
                    .accessibilityValue("Solem Pro required")
                }
            }
            Text("Only enable Apple Health if you use Solem for mindfulness practice.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
        }
    }

    private func syncRow<Icon: View>(
        _ title: LocalizedStringKey,
        detail: LocalizedStringKey,
        status: String?,
        isOn: Binding<Bool>,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        let message = status == String(localized: "On") || status == String(localized: "Off") ? nil : status
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                             : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return HStack(alignment: stacked ? .top : .center, spacing: 12) {
            icon()
                .frame(width: 30, height: 32)
                .accessibilityHidden(true)
            layout {
                Button {
                    isOn.wrappedValue.toggle()
                    store.selectionFeedback()
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                        if let message {
                            Text(message)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                        } else {
                            Text(detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .multilineTextAlignment(.leading)
                .accessibilityHidden(true)

                Toggle(isOn: isOn) {
                    if let message {
                        Text("\(Text(title)), \(message)")
                    } else {
                        Text(title)
                    }
                }
                .labelsHidden()
                .tint(switchTint)
                .accessibilityHint(detail)
                .fixedSize()
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
    }

    private func preferenceRow(
        _ title: LocalizedStringKey,
        detail: LocalizedStringKey,
        value: Binding<Bool>
    ) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                             : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            Button {
                value.wrappedValue.toggle()
                store.selectionFeedback()
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .multilineTextAlignment(.leading)
            .accessibilityHidden(true)

            Toggle(title, isOn: value)
                .labelsHidden()
                .tint(switchTint)
                .accessibilityHint(detail)
                .fixedSize()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
    }
}

struct ThemePicker: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @State private var lockedTheme: SolemTheme?
    @State private var visibleThemeID: SolemTheme.ID?
    let catalogRevision: String?

    init(catalogRevision: String?, selectedTheme: SolemTheme) {
        self.catalogRevision = catalogRevision
        _visibleThemeID = State(initialValue: selectedTheme.id)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 14)], spacing: 22) {
                    ForEach(SolemTheme.allCases) { theme in
                        let isSelected = theme == store.effectiveTheme
                        let isLocked = !store.canUse(theme)
                        Button {
                            if isLocked {
                                store.tapFeedback()
                                lockedTheme = theme
                            } else {
                                if !isSelected { store.selectionFeedback() }
                                store.settings.theme = theme
                                dismiss()
                            }
                        } label: {
                            VStack(spacing: 9) {
                                ThemePreview(theme: theme, isCovered: lockedTheme != nil)
                                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 22))
                                    .overlay {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: 27)
                                                .strokeBorder(.primary, lineWidth: 2)
                                                .padding(-5)
                                        }
                                    }
                                    .overlay(alignment: .topTrailing) {
                                        if isLocked {
                                            Image(systemName: "lock.fill")
                                                .font(.footnote.weight(.semibold))
                                                .foregroundStyle(.white)
                                                .padding(8)
                                                .background(.black.opacity(0.72), in: Circle())
                                                .padding(8)
                                                .accessibilityHidden(true)
                                        }
                                    }
                                    .allowsHitTesting(false)
                                Text(theme.displayName)
                                    .font(.subheadline.weight(.medium))
                                    .multilineTextAlignment(.center)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(theme.displayName)
                        .accessibilityValue(isLocked ? "Solem Pro required" : "")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .disabled(isLocked && !pro.isConfigured)
                    }
                }
                .scrollTargetLayout()
                .padding(18)
            }
            .scrollPosition(id: $visibleThemeID, anchor: .center)
            .navigationTitle("Theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
            }
        }
        .fullScreenCover(item: $lockedTheme) { theme in
            PricingView(catalogRevision: catalogRevision, previewTheme: theme)
        }
    }
}

private struct DurationEditView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let field: DurationField
    @Binding var value: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                HStack {
                    Text(field.title)
                        .font(.title2.weight(.semibold))
                    Spacer()
                    Button("Done") {
                        store.tapFeedback()
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                }
                if field.key == \.focusMinutes {
                    Stepper {
                        Text(field.formatted(value)).font(.title3.weight(.medium)).monospacedDigit()
                    } onIncrement: {
                        value = FocusSettings.adjustedFocus(value, by: 1)
                    } onDecrement: {
                        value = FocusSettings.adjustedFocus(value, by: -1)
                    }
                } else {
                    Stepper(value: $value, in: field.range) {
                        Text(field.formatted(value)).font(.title3.weight(.medium)).monospacedDigit()
                    }
                }
                let columns = typeSize.isAccessibilitySize ? 2 : field.presets.count
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: columns)) {
                    ForEach(field.presets, id: \.self) { preset in
                        Button {
                            if value != preset { store.selectionFeedback() }
                            value = preset
                        } label: {
                            Text(preset == FocusSettings.unlimited ? "∞" : "\(preset)")
                                .font(.body.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .foregroundStyle(preset == value ? Color(uiColor: .systemBackground) : .primary)
                                .background(Color.primary.opacity(preset == value ? 1 : 0.09), in: Capsule())
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(field.formatted(preset))
                        .accessibilityAddTraits(preset == value ? .isSelected : [])
                    }
                }
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .tint(.primary)
    }
}
