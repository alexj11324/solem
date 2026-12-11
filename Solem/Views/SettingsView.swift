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
                editorialHeader
                appearanceSection
                bentoPanel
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
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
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

    private var editorialHeader: some View {
        VStack(spacing: 10) {
            ThemePreview(theme: store.settings.theme)
                .frame(width: 148, height: 148)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
                }
                .shadow(color: tone.ink.opacity(0.18), radius: 24, x: 0, y: 12)
                .accessibilityHidden(true)

            Text(store.settings.theme.displayName)
                .font(.system(.title3, weight: .bold))
                .tracking(-0.3)
                .foregroundStyle(tone.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Appearance")

            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(SolemTheme.allCases) { theme in
                        themeTile(theme)
                            .frame(width: 62)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 3)
            }
            .padding(.horizontal, -20)
            .scrollIndicators(.hidden)
        }
    }

    private var bentoPanel: some View {
        VStack(spacing: 12) {
            focusTile

            HStack(spacing: 12) {
                durationTile(
                    label: "short break",
                    value: binding(\.shortBreakMinutes),
                    range: 1...60,
                    unit: "min"
                )
                durationTile(
                    label: "long break",
                    value: binding(\.longBreakMinutes),
                    range: 1...120,
                    unit: "min"
                )
            }

            HStack(spacing: 12) {
                durationTile(
                    label: "sessions",
                    value: binding(\.sessionsBeforeLongBreak),
                    range: 1...12,
                    unit: "×"
                )
                toggleTile(label: "sound", systemImage: "speaker.wave.2", isOn: binding(\.soundAndHaptics))
            }

            HStack(spacing: 12) {
                toggleTile(label: "auto breaks", systemImage: "play.circle", isOn: binding(\.autoStartBreaks))
                toggleTile(label: "auto focus", systemImage: "bolt.circle", isOn: binding(\.autoStartFocus))
            }
        }
    }

    private var focusTile: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("focus")
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(tone.secondary)
                Spacer()
                Button {
                    editingDuration = .focus
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(tone.ink)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.42), in: Circle())
                }
                .buttonStyle(SolemPressableStyle())
                .accessibilityLabel("Focus duration presets")
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(store.settings.focusMinutes)")
                    .font(.system(size: 54, weight: .bold))
                    .monospacedDigit()
                    .tracking(-1)
                    .foregroundStyle(tone.ink)
                Text("min")
                    .font(.system(.title3, weight: .semibold))
                    .foregroundStyle(tone.secondary)
                Spacer()
                Stepper("Focus minutes", value: binding(\.focusMinutes), in: 5...180)
                    .labelsHidden()
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .solemGlassEffect(in: RoundedRectangle(cornerRadius: 28, style: .continuous), fallback: .regularMaterial)
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.45), lineWidth: 1)
        }
        .shadow(color: tone.ink.opacity(0.10), radius: 18, x: 0, y: 9)
    }

    private func durationTile(label: String, value: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(.caption, weight: .semibold))
                .foregroundStyle(tone.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(value.wrappedValue)")
                    .font(.system(size: 32, weight: .bold))
                    .monospacedDigit()
                    .tracking(-0.5)
                    .foregroundStyle(tone.ink)
                Text(unit)
                    .font(.system(.footnote, weight: .semibold))
                    .foregroundStyle(tone.secondary)
            }

            Stepper(label, value: value, in: range)
                .labelsHidden()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .solemGlassEffect(in: RoundedRectangle(cornerRadius: 24, style: .continuous), fallback: .regularMaterial)
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.4), lineWidth: 1)
        }
        .shadow(color: tone.ink.opacity(0.08), radius: 12, x: 0, y: 6)
    }

    private func toggleTile(label: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isOn.wrappedValue ? tone.accent : tone.secondary)

            Text(label)
                .font(.system(.caption, weight: .semibold))
                .foregroundStyle(tone.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Toggle(label, isOn: isOn)
                .labelsHidden()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .solemGlassEffect(in: RoundedRectangle(cornerRadius: 24, style: .continuous), fallback: .regularMaterial)
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.4), lineWidth: 1)
        }
        .shadow(color: tone.ink.opacity(0.08), radius: 12, x: 0, y: 6)
    }

    private func binding<T>(_ keyPath: WritableKeyPath<PomodoroSettings, T>) -> Binding<T> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { store.settings[keyPath: keyPath] = $0 }
        )
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(.vertical, 6)
            .solemGlassEffect(in: RoundedRectangle(cornerRadius: 30, style: .continuous), fallback: .regularMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
            }
            .shadow(color: tone.ink.opacity(0.10), radius: 20, x: 0, y: 10)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(tone.ink.opacity(0.08))
            .frame(height: 1)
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
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(tone.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 10)

                Text(value)
                    .font(.system(.body, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(tone.ink)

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
                .font(.system(.body, weight: .semibold))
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
            ThemePreview(theme: theme)
                .frame(width: 56, height: 56)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(isSelected ? tone.accent : Color.white.opacity(0.55), lineWidth: isSelected ? 2.5 : 1)
                }
                .scaleEffect(isSelected ? 1.08 : 1)
                .shadow(color: tone.ink.opacity(isSelected ? 0.16 : 0.06), radius: 8, x: 0, y: 4)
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
        Text(title.lowercased())
            .font(.system(.subheadline, weight: .bold))
            .foregroundStyle(tone.ink.opacity(0.62))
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
            LinearGradient(
                colors: [Color.white.opacity(0.16), Color.white.opacity(0.30)],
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
