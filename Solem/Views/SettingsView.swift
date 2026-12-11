import SwiftUI

private enum DurationField: String, Identifiable {
    case focus, shortBreak, longBreak, sessions

    var id: String { rawValue }
}

private enum SettingsPalette {
    static var ivory: Color { Color(red: 0.955, green: 0.925, blue: 0.865) }
    static var surfaceRaised: Color { Color(red: 1.0, green: 0.988, blue: 0.958) }
}

private struct SettingsTone {
    let accent: Color
    let ink: Color
    let secondary: Color

    init(theme: SolemTheme) {
        accent = theme.accent
        ink = theme.foreground
        secondary = theme.secondaryForeground
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @State private var editingDuration: DurationField?

    private var tone: SettingsTone {
        SettingsTone(theme: store.settings.theme)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                appearanceSection
                timerSection
                preferencesSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .scrollIndicators(.hidden)
        .background(BrandedScreenBackground(theme: store.settings.theme))
        .sheet(item: $editingDuration) { field in
            durationEditor(for: field)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .presentationBackground(store.settings.theme.base)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Label("Back to timer", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                }
                .accessibilityLabel("Back to timer")
            }
        }
        .tint(tone.accent)
        .foregroundStyle(tone.ink)
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Appearance")

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(SolemTheme.allCases) { theme in
                        themeTile(theme)
                            .frame(width: 172)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 3)
            }
            .padding(.horizontal, -20)
            .scrollIndicators(.hidden)
        }
    }

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Timer")

            settingsCard {
                VStack(spacing: 0) {
                    durationRow(
                        field: .focus,
                        title: "Focus duration",
                        value: "\(store.settings.focusMinutes) min"
                    )
                    rowDivider
                    durationRow(
                        field: .shortBreak,
                        title: "Short break",
                        value: "\(store.settings.shortBreakMinutes) min"
                    )
                    rowDivider
                    durationRow(
                        field: .longBreak,
                        title: "Long break",
                        value: "\(store.settings.longBreakMinutes) min"
                    )
                    rowDivider
                    durationRow(
                        field: .sessions,
                        title: "Sessions before long break",
                        value: "\(store.settings.sessionsBeforeLongBreak)"
                    )
                }
            }
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Preferences")

            settingsCard {
                VStack(spacing: 0) {
                    preferenceRow(
                        title: "Auto-start breaks",
                        isOn: binding(\.autoStartBreaks)
                    )
                    rowDivider
                    preferenceRow(
                        title: "Auto-start focus",
                        isOn: binding(\.autoStartFocus)
                    )
                    rowDivider
                    preferenceRow(
                        title: "Sounds & haptics",
                        isOn: binding(\.soundAndHaptics)
                    )
                }
            }
        }
    }

    private func binding<T>(_ keyPath: WritableKeyPath<PomodoroSettings, T>) -> Binding<T> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { store.settings[keyPath: keyPath] = $0 }
        )
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .solemGlassEffect(in: RoundedRectangle(cornerRadius: 24, style: .continuous), fallback: .regularMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.34), lineWidth: 1)
            }
            .shadow(color: tone.ink.opacity(0.075), radius: 16, x: 0, y: 8)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(tone.ink.opacity(0.065))
            .frame(height: 1)
            .padding(.horizontal, 18)
    }

    private func durationRow(
        field: DurationField,
        title: String,
        value: String
    ) -> some View {
        Button {
            editingDuration = field
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(.body, weight: .medium))
                    .foregroundStyle(tone.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 10)

                Text(value)
                    .font(.system(.subheadline, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(tone.secondary)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tone.ink.opacity(0.24))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens duration adjustment options")
    }

    private func preferenceRow(title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(.system(.body, weight: .medium))
                .foregroundStyle(tone.ink)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 13)
        .frame(minHeight: 60)
    }

    private func themeTile(_ theme: SolemTheme) -> some View {
        let isSelected = store.settings.theme == theme

        return Button {
            store.settings.theme = theme
        } label: {
            VStack(spacing: 8) {
                ThemePreview(theme: theme)
                    .frame(height: 94)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(isSelected ? tone.accent : tone.ink.opacity(0.055), lineWidth: isSelected ? 1.7 : 1)
                    }
                    .shadow(color: tone.ink.opacity(isSelected ? 0.10 : 0.045), radius: isSelected ? 12 : 7, x: 0, y: isSelected ? 5 : 3)
                    .accessibilityHidden(true)

                HStack(spacing: 5) {
                    Text(theme.shortName)
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(tone.ink)
                        .lineLimit(1)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, tone.accent)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(SolemPressableStyle())
        .accessibilityLabel(theme.displayName)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    @ViewBuilder
    private func durationEditor(for field: DurationField) -> some View {
        switch field {
        case .focus:
            DurationEditView(
                theme: store.settings.theme,
                title: "Focus duration",
                subtitle: "How long each focus session lasts.",
                unit: "minutes",
                range: 5...180,
                presets: [15, 25, 45, 60],
                value: binding(\.focusMinutes)
            )
        case .shortBreak:
            DurationEditView(
                theme: store.settings.theme,
                title: "Short break",
                subtitle: "How long each short break lasts.",
                unit: "minutes",
                range: 1...60,
                presets: [3, 5, 10, 15],
                value: binding(\.shortBreakMinutes)
            )
        case .longBreak:
            DurationEditView(
                theme: store.settings.theme,
                title: "Long break",
                subtitle: "How long each long break lasts.",
                unit: "minutes",
                range: 1...120,
                presets: [10, 15, 20, 30],
                value: binding(\.longBreakMinutes)
            )
        case .sessions:
            DurationEditView(
                theme: store.settings.theme,
                title: "Sessions before long break",
                subtitle: "Focus sessions completed before a long break.",
                unit: "sessions",
                range: 1...12,
                presets: [2, 4, 6, 8],
                value: binding(\.sessionsBeforeLongBreak)
            )
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(.caption, weight: .semibold))
            .tracking(1.35)
            .foregroundStyle(tone.ink.opacity(0.46))
            .padding(.leading, 4)
    }
}

struct DurationEditView: View {
    @Environment(\.dismiss) private var dismiss

    let theme: SolemTheme
    let title: String
    let subtitle: String
    let unit: String
    let range: ClosedRange<Int>
    let presets: [Int]
    @Binding var value: Int

    private var tone: SettingsTone {
        SettingsTone(theme: theme)
    }

    private var singularUnit: String {
        unit == "minutes" ? "minute" : "session"
    }

    private func presetButton(for preset: Int) -> some View {
        let isSelected = preset == value

        return Button {
            value = preset
        } label: {
            Text("\(preset)")
                .font(.system(.body, weight: .semibold))
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(isSelected ? Color.white : tone.ink)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isSelected ? tone.accent : Color.white.opacity(0.42))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(tone.ink.opacity(isSelected ? 0 : 0.07), lineWidth: 1)
                }
        }
        .buttonStyle(SolemPressableStyle())
        .accessibilityLabel("Set to \(preset) \(unit)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(.title3, weight: .semibold))
                    .foregroundStyle(tone.ink)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(tone.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.top, 14)

            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Current")
                        .font(.subheadline)
                        .foregroundStyle(tone.secondary)
                    Spacer()
                    Text("\(value) \(unit)")
                        .font(.system(.title2, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(tone.ink)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Current value")
                .accessibilityValue("\(value) \(unit)")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(presets, id: \.self) { preset in
                        presetButton(for: preset)
                    }
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fine tune")
                            .font(.subheadline)
                            .foregroundStyle(tone.ink)
                        Text("Adjust one \(singularUnit) at a time")
                            .font(.caption)
                            .foregroundStyle(tone.secondary)
                    }
                    Spacer()
                    Stepper("Fine tune", value: $value, in: range)
                        .labelsHidden()
                }
                .padding(14)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.30))
                        .stroke(tone.ink.opacity(0.055), lineWidth: 1)
                }
            }
            .padding(18)
            .solemGlassEffect(in: RoundedRectangle(cornerRadius: 28, style: .continuous), fallback: .regularMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.white.opacity(0.34), lineWidth: 1)
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(tone.accent)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .padding(.top, 6)
        .background(BrandedScreenBackground(theme: theme))
    }
}

private struct SolemPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

private struct BrandedScreenBackground: View {
    let theme: SolemTheme

    var body: some View {
        ZStack {
            theme.base
            MetalThemeBackground(theme: theme, reduceMotion: true, isAnimating: false)
                .blur(radius: 30)
                .scaleEffect(1.15)
            LinearGradient(
                colors: [Color.white.opacity(0.10), Color.white.opacity(0.02)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

struct ThemePreview: View {
    let theme: SolemTheme

    var body: some View {
        MetalThemeBackground(theme: theme, reduceMotion: true, isAnimating: false)
            .allowsHitTesting(false)
    }
}
