import SwiftUI

private struct DurationField: Identifiable {
    let title: LocalizedStringKey
    let symbol: String
    let key: WritableKeyPath<FocusSettings, Int>
    let range: ClosedRange<Int>
    let presets: [Int]

    var id: WritableKeyPath<FocusSettings, Int> { key }

    static let fields = [
        DurationField(title: "Focus", symbol: "timer", key: \.focusMinutes,
                      range: FocusSettings.focusRange, presets: [FocusSettings.unlimited, 15, 25, 45, 60]),
        DurationField(title: "Short break", symbol: "cup.and.saucer.fill", key: \.shortBreakMinutes,
                      range: 1...60, presets: [3, 5, 10, 15]),
        DurationField(title: "Long break", symbol: "leaf.fill", key: \.longBreakMinutes,
                      range: 1...120, presets: [10, 15, 20, 30]),
        DurationField(title: "Long break after", symbol: "repeat", key: \.sessionsBeforeLongBreak,
                      range: 1...12, presets: [2, 4, 6, 8])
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
    @Environment(\.self) private var environment
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @AppStorage("solem.onboarding.completed.v10") private var hasCompletedOnboarding = true
    @State private var destination: Destination?
    @State private var editingDuration: DurationField?
    @State private var showingThemes = false
    @State private var showingPricing = false

    private var theme: SolemTheme { store.effectiveTheme }
    private var switchTint: Color {
        let accent = theme.accent
        guard colorScheme == .dark && !theme.isDark else { return accent }

        // Keep the theme hue and enough contrast for the white switch thumb.
        var track = accent.resolve(in: environment)
        let luminance = 0.2126 * track.linearRed + 0.7152 * track.linearGreen + 0.0722 * track.linearBlue
        let maximumLuminance: Float = 0.27
        guard luminance > maximumLuminance else { return accent }
        let scale = maximumLuminance / luminance
        track.linearRed *= scale
        track.linearGreen *= scale
        track.linearBlue *= scale
        return Color(track)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                themeBanner
                VStack(spacing: 0) {
                    Button { open(.stats) } label: {
                        progressRow("Stats", symbol: "chart.bar")
                    }
                    divider
                    Button { open(.achievements) } label: {
                        let badges = store.awards.collection
                        progressRow("Achievements", symbol: "trophy",
                                    value: "\(badges.filter(store.awards.isEarned).count) / \(badges.count)")
                    }
                    if pro.isPro {
                        divider
                        Button { open(.benefits) } label: {
                            progressRow("Solem Pro", symbol: "sun.max")
                        }
                    }
                }
                .buttonStyle(.plain)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
                VStack(alignment: .leading, spacing: 8) {
                    settingsGroup("Timer") {
                        ForEach(DurationField.fields) { field in
                            if field.id != DurationField.fields.first?.id {
                                divider
                            }
                            durationRow(field)
                        }
                        divider
                        if store.canUse(.intervals) {
                            preference("Auto-repeat", symbol: "repeat", value: Binding(
                                get: { store.repeats }, set: store.setRepeating))
                                .disabled(store.countUpStart != nil || (!store.hasStarted && store.settings.focusMinutes == 0))
                        } else {
                            Button {
                                store.tapFeedback()
                                showingPricing = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "repeat")
                                        .font(.body)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 24)
                                    Text("Auto-repeat")
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Label("Pro", systemImage: "lock.fill")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
                                }
                                .frame(minHeight: 44)
                                .padding(.horizontal, 16)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text(timerFooter)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                }
                VStack(alignment: .leading, spacing: 8) {
                    settingsGroup("Preferences") {
                        preference("Sound & haptics", symbol: "speaker.wave.2.fill", value: $store.settings.soundAndHaptics)
                        divider
                        preference("Keep screen on", symbol: "display", value: $store.settings.keepScreenOnDuringFocus)
                    }
                }
                syncSection
                settingsGroup("Support & Legal") {
                    Button {
                        store.tapFeedback()
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            hasCompletedOnboarding = false
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .frame(width: 24)
                            Text("Replay Welcome")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .frame(minHeight: 44)
                        .padding(.horizontal, 16)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    divider
                    resourceLink("Privacy Policy", symbol: "hand.raised", url: "https://getsolem.com/privacy/")
                    divider
                    resourceLink("Terms of Use", symbol: "doc.text", url: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
                    divider
                    resourceLink("Support", symbol: "questionmark.circle", url: "https://getsolem.com/support/")
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
        }
        .background(Color(uiColor: colorScheme == .dark ? .systemBackground : .systemGroupedBackground))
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
                .background(Color(uiColor: colorScheme == .dark ? .systemBackground : .systemGroupedBackground))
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
            if pro.isConfigured && !pro.isPro {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.tapFeedback()
                        showingPricing = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "sun.max.fill").foregroundStyle(.orange)
                            Text("Pro").fontWeight(.semibold)
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Solem Pro pricing")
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
        .tint(.primary)
    }

    private var timerFooter: String {
        let isAutoRepeatDisabled = store.countUpStart != nil || (!store.hasStarted && store.settings.focusMinutes == 0)
        if store.hasStarted {
            return isAutoRepeatDisabled
                ? String(localized: "Duration changes apply to your next session. Choose a timed session to use Auto-repeat.")
                : String(localized: "Duration changes apply to your next session. Alternate focus and breaks until you stop.")
        }
        return isAutoRepeatDisabled
            ? String(localized: "Choose a timed session to use Auto-repeat.")
            : String(localized: "Alternate focus and breaks until you stop.")
    }

    private func open(_ page: Destination) {
        store.tapFeedback()
        destination = page
    }

    private var themeBanner: some View {
        let showsSun = theme.engine == .amberSun
        let ink = showsSun ? Color.black : Color.white
        return Button {
            store.tapFeedback()
            showingThemes = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Theme")
                        .font(.subheadline)
                        .foregroundStyle(ink.opacity(0.8))
                    Text(theme.displayName)
                        .font(.title3.weight(.semibold))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(ink)
            .padding(22)
            .frame(minHeight: 110)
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
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func settingsGroup<Rows: View>(_ title: LocalizedStringKey, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 14)
            VStack(spacing: 0, content: rows)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var divider: some View {
        Divider().padding(.leading, 38).padding(.horizontal, 16)
    }

    private func progressRow(_ title: LocalizedStringKey, symbol: String, value: String? = nil) -> some View {
        HStack(spacing: 10) {
            rowLabel(title, symbol: symbol)
            Spacer(minLength: 0)
            if let value {
                Text(value).foregroundStyle(.primary.opacity(0.66))
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 58)
        .contentShape(Rectangle())
    }

    private func rowLabel(_ title: LocalizedStringKey, symbol: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: 26)
                .accessibilityHidden(true)
            Text(title)
                .multilineTextAlignment(.leading)
        }
    }

    private func resourceLink(_ title: LocalizedStringKey, symbol: String, url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 10) {
                rowLabel(title, symbol: symbol)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func durationRow(_ field: DurationField) -> some View {
        let value = field.formatted(store.settings[keyPath: field.key])
        return Button {
            store.tapFeedback()
            editingDuration = field
        } label: {
            HStack(spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        rowLabel(field.title, symbol: field.symbol).fixedSize()
                        Spacer(minLength: 8)
                        Text(value).foregroundStyle(.primary.opacity(0.66)).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        rowLabel(field.title, symbol: field.symbol)
                        Text(value).foregroundStyle(.primary.opacity(0.66)).padding(.leading, 38)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(field.title)
        .accessibilityValue(value)
    }

    private var syncSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            settingsGroup("Sync") {
                syncRow("iCloud sync", icon: Image(systemName: "icloud"),
                        detail: "History, tags, and settings", status: sync.canRetry ? nil : sync.status,
                        isOn: Binding(get: { sync.isEnabled }, set: sync.setEnabled))
                if sync.canRetry {
                    let retryLayout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 12))
                    retryLayout {
                        Text(sync.status)
                            .font(.subheadline)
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
                    .padding(.leading, 54)
                    .padding(.trailing, 16)
                    .padding(.bottom, 8)
                }
                if sync.canResume {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("This includes history, tags and settings changed while another Apple Account was active.")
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
                    .padding(.leading, 54)
                    .padding(.trailing, 16)
                    .padding(.bottom, 12)
                }
                divider
                let healthIcon = Image("AppleHealth")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
                syncRow("Apple Health", icon: healthIcon,
                        detail: "Save as Mindful Minutes", status: health.status,
                        isOn: Binding(get: { health.isEnabled }, set: health.setEnabled))
                    .disabled(!health.isAvailable || health.isRequesting)
            }
            Text("Use Apple Health only for mindfulness practice.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
        }
    }

    private func syncRow(_ title: LocalizedStringKey, icon: some View, detail: LocalizedStringKey,
                         status: String?, isOn: Binding<Bool>) -> some View {
        let message = status == String(localized: "On") || status == String(localized: "Off") ? nil : status
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                             : AnyLayout(HStackLayout(spacing: 12))
        return HStack(alignment: stacked ? .top : .center, spacing: 12) {
            icon
                .font(.body.weight(.medium))
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .foregroundStyle(.secondary)
                .frame(width: 26)
                .accessibilityHidden(true)
            layout {
                Button {
                    isOn.wrappedValue.toggle()
                    store.selectionFeedback()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                        if let message {
                            Text(message).font(.subheadline).foregroundStyle(.secondary)
                        } else {
                            Text(detail).font(.subheadline).foregroundStyle(.secondary)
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
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func preference(_ title: LocalizedStringKey, symbol: String, value: Binding<Bool>) -> some View {
        HStack(spacing: 0) {
            Button {
                value.wrappedValue.toggle()
                store.selectionFeedback()
            } label: {
                rowLabel(title, symbol: symbol)
                    .padding(.leading, 16)
                    .padding(.trailing, 8)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)

            Toggle(title, isOn: value)
                .labelsHidden()
                .tint(switchTint)
                .padding(.trailing, 16)
        }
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
