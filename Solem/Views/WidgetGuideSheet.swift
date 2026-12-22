import SwiftUI

struct WidgetGuideSheet: View {
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var dailyReminder: DailyFocusReminder
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    private var theme: SolemTheme { store.effectiveTheme }
    private var currentStreak: Int { store.history.streak(at: .now) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    widgetPreviewCard

                    VStack(spacing: 8) {
                        Text("Add Solem to Your Home Screen")
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                        Text("Keep your focus timer and daily streak one glance away—start a session right from your Home or Lock Screen.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 8)

                    VStack(alignment: .leading, spacing: 14) {
                        guideStep(
                            number: "1",
                            icon: "hand.tap",
                            text: "Touch and hold an empty area on your Home Screen until apps jiggle."
                        )
                        guideStep(
                            number: "2",
                            icon: "plus.circle",
                            text: "Tap Edit in the top corner, then choose Add Widget."
                        )
                        guideStep(
                            number: "3",
                            icon: "magnifyingglass",
                            text: "Search for Solem and pick the widget size you like."
                        )
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(spacing: 10) {
                        Button {
                            store.tapFeedback(.medium)
                            dismiss()
                        } label: {
                            Text("Got It")
                                .font(.headline)
                                .foregroundStyle(colorScheme == .dark ? Color.black : .white)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(colorScheme == .dark ? Color.white : .black,
                                            in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        if !dailyReminder.isEnabled {
                            Button {
                                store.tapFeedback()
                                Task {
                                    await dailyReminder.setEnabled(true)
                                    dismiss()
                                }
                            } label: {
                                Label("Also turn on a gentle 9:30 AM daily reminder", systemImage: "bell")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var widgetPreviewCard: some View {
        let ink: Color = theme.isDark ? .white : .black
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill")
                        .font(.caption.weight(.semibold))
                    Text("Solem")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(ink.opacity(0.78))

                Spacer(minLength: 4)

                Text("\(store.settings.focusMinutes == 0 ? 25 : store.settings.focusMinutes):00")
                    .font(.system(size: 32, weight: .light).monospacedDigit())
                    .foregroundStyle(ink)

                Text(currentStreak > 0
                     ? String(localized: "\(currentStreak)-day streak")
                     : String(localized: "Ready to focus"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(ink.opacity(0.78))
            }
            Spacer(minLength: 8)
            ZStack {
                Circle()
                    .fill(theme.accent.opacity(0.26))
                    .frame(width: 54, height: 54)
                Image(systemName: "play.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(ink)
            }
        }
        .padding(18)
        .frame(maxWidth: 320, minHeight: 132)
        .background {
            LinearGradient(
                colors: [theme.base, theme.accent.opacity(theme.isDark ? 0.45 : 0.35)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(ink.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.12), radius: 16, y: 8)
        .accessibilityHidden(true)
    }

    private func guideStep(number: String, icon: String, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 28, height: 28)
                .background(Color(uiColor: .tertiarySystemFill), in: Circle())
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }
}
