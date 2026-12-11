import SwiftUI

private enum DurationField: String, Identifiable {
    case focus, shortBreak, longBreak, sessions

    var id: String { rawValue }
}

struct SettingsView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @State private var editingDuration: DurationField?

    private let ivory = Color(red: 0.965, green: 0.925, blue: 0.835)
    private let ink = Color(red: 0.22, green: 0.13, blue: 0.07)
    private let amber = Color(red: 0.76, green: 0.30, blue: 0.02)
    private let row = Color(red: 0.995, green: 0.955, blue: 0.885)

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                    ForEach(SolemTheme.allCases) { theme in
                        themeTile(theme)
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.clear)
            } header: {
                sectionHeader("Appearance")
            }

            Section {
                durationRow(
                    field: .focus,
                    icon: "timer",
                    title: "Focus duration",
                    value: "\(store.settings.focusMinutes) min",
                    subtitle: "How long each focus session lasts.",
                    unit: "minutes",
                    range: 5...180,
                    presets: [15, 25, 45, 60],
                    valueBinding: binding(\.focusMinutes)
                )
                durationRow(
                    field: .shortBreak,
                    icon: "cup.and.saucer",
                    title: "Short break",
                    value: "\(store.settings.shortBreakMinutes) min",
                    subtitle: "How long each short break lasts.",
                    unit: "minutes",
                    range: 1...60,
                    presets: [3, 5, 10, 15],
                    valueBinding: binding(\.shortBreakMinutes)
                )
                durationRow(
                    field: .longBreak,
                    icon: "moon",
                    title: "Long break",
                    value: "\(store.settings.longBreakMinutes) min",
                    subtitle: "How long each long break lasts.",
                    unit: "minutes",
                    range: 1...120,
                    presets: [10, 15, 20, 30],
                    valueBinding: binding(\.longBreakMinutes)
                )
                durationRow(
                    field: .sessions,
                    icon: "square.stack.3d.up",
                    title: "Sessions before long break",
                    value: "\(store.settings.sessionsBeforeLongBreak)",
                    subtitle: "Focus sessions completed before a long break.",
                    unit: "sessions",
                    range: 1...12,
                    presets: [2, 4, 6, 8],
                    valueBinding: binding(\.sessionsBeforeLongBreak)
                )
            } header: {
                sectionHeader("Timer")
            }

            Section {
                Toggle(isOn: binding(\.autoStartBreaks)) {
                    Label("Auto-start breaks", systemImage: "play.circle")
                }
                .listRowBackground(row)
                Toggle(isOn: binding(\.autoStartFocus)) {
                    Label("Auto-start focus", systemImage: "play.circle")
                }
                .listRowBackground(row)
                Toggle(isOn: binding(\.soundAndHaptics)) {
                    Label("Sounds & haptics", systemImage: "speaker.wave.2")
                }
                .listRowBackground(row)
            } header: {
                sectionHeader("Preferences")
            }
        }
        .tint(amber)
        .foregroundStyle(ink)
        .scrollContentBackground(.hidden)
        .background(BrandedScreenBackground(ivory: ivory))
        .sheet(item: $editingDuration) { field in
            durationEditor(for: field)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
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
    }

    private func binding<T>(_ keyPath: WritableKeyPath<PomodoroSettings, T>) -> Binding<T> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { store.settings[keyPath: keyPath] = $0 }
        )
    }

    private func durationRow(
        field: DurationField,
        icon: String,
        title: String,
        value: String,
        subtitle: String,
        unit: String,
        range: ClosedRange<Int>,
        presets: [Int],
        valueBinding: Binding<Int>
    ) -> some View {
        Button {
            editingDuration = field
        } label: {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Text(value)
                    .foregroundStyle(.secondary)
            }
        }
        .listRowBackground(row)
    }

    private func themeTile(_ theme: SolemTheme) -> some View {
        let isSelected = store.settings.theme == theme

        return Button {
            store.settings.theme = theme
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ThemePreview(theme: theme)
                    .frame(height: 74)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .accessibilityHidden(true)

                HStack(spacing: 6) {
                    Text(theme.displayName)
                        .font(.system(.subheadline, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer(minLength: 4)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(.caption, weight: .bold))
                            .foregroundStyle(amber)
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(row.opacity(0.80))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? amber : ink.opacity(0.06), lineWidth: isSelected ? 1.5 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.displayName)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    @ViewBuilder
    private func durationEditor(for field: DurationField) -> some View {
        switch field {
        case .focus:
            DurationEditView(
                title: "Focus duration",
                subtitle: "How long each focus session lasts.",
                unit: "minutes",
                range: 5...180,
                presets: [15, 25, 45, 60],
                value: binding(\.focusMinutes)
            )
        case .shortBreak:
            DurationEditView(
                title: "Short break",
                subtitle: "How long each short break lasts.",
                unit: "minutes",
                range: 1...60,
                presets: [3, 5, 10, 15],
                value: binding(\.shortBreakMinutes)
            )
        case .longBreak:
            DurationEditView(
                title: "Long break",
                subtitle: "How long each long break lasts.",
                unit: "minutes",
                range: 1...120,
                presets: [10, 15, 20, 30],
                value: binding(\.longBreakMinutes)
            )
        case .sessions:
            DurationEditView(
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
            .font(.system(.caption, weight: .medium))
            .tracking(1.2)
            .foregroundStyle(ink.opacity(0.50))
    }
}

struct DurationEditView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let subtitle: String
    let unit: String
    let range: ClosedRange<Int>
    let presets: [Int]
    @Binding var value: Int

    private let ivory = Color(red: 0.965, green: 0.925, blue: 0.835)
    private let ink = Color(red: 0.22, green: 0.13, blue: 0.07)
    private let amber = Color(red: 0.76, green: 0.30, blue: 0.02)

    private var singularUnit: String {
        unit == "minutes" ? "minute" : "session"
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(.title3, weight: .semibold))
                        .foregroundStyle(ink)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .font(.system(.body, weight: .semibold))
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Current")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(value) \(unit)")
                        .font(.system(.title2, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(ink)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Current value")
                .accessibilityValue("\(value) \(unit)")

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(presets, id: \.self) { preset in
                        Button {
                            value = preset
                        } label: {
                            Text("\(preset)")
                                .font(.system(.body, weight: .semibold))
                                .monospacedDigit()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .foregroundStyle(preset == value ? Color.white : ink)
                                .background {
                                    Capsule()
                                        .fill(preset == value ? amber : Color(red: 0.90, green: 0.79, blue: 0.64).opacity(0.34))
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Set to \(preset) \(unit)")
                        .accessibilityAddTraits(preset == value ? [.isSelected] : [])
                    }
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fine tune")
                            .font(.subheadline)
                        Text("Adjust one \(singularUnit) at a time")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Stepper("Fine tune", value: $value, in: range)
                        .labelsHidden()
                }
                .padding(14)
                .background {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(red: 0.995, green: 0.955, blue: 0.885).opacity(0.78))
                }
            }
            .padding(18)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(red: 0.985, green: 0.925, blue: 0.82).opacity(0.72))
                    .stroke(ink.opacity(0.06), lineWidth: 1)
            }
            .padding(.horizontal, 20)

            Spacer()
        }
        .padding(.top, 8)
        .background(BrandedScreenBackground(ivory: ivory))
    }
}

private struct BrandedScreenBackground: View {
    let ivory: Color

    var body: some View {
        ZStack {
            ivory
            MetalThemeBackground(theme: .flutedGlass, reduceMotion: true, isAnimating: false)
                .opacity(0.18)
                .mask {
                    LinearGradient(
                        colors: [.white.opacity(0.9), .clear],
                        startPoint: .topTrailing,
                        endPoint: .center
                    )
                }
        }
        .ignoresSafeArea()
    }
}

struct ThemePreview: View {
    let theme: SolemTheme

    var body: some View {
        GeometryReader { geometry in
            let portraitWidth = geometry.size.height
            let scale = max(geometry.size.width / max(portraitWidth, 1), 1)

            MetalThemeBackground(theme: theme, reduceMotion: true, isAnimating: false)
                .frame(width: portraitWidth, height: geometry.size.height)
                .scaleEffect(scale)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .allowsHitTesting(false)
        }
    }
}
