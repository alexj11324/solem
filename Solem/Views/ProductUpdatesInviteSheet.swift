import SwiftUI

struct ProductUpdatesInviteSheet: View {
    @EnvironmentObject private var store: TimerStore
    @ObservedObject private var pushTokens = PushTokenManager.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @State private var isSubmitting = false

    private var theme: SolemTheme { store.effectiveTheme }

    var body: some View {
        VStack(spacing: 22) {
            ZStack {
                ThemeOrb(theme: theme, size: 64)
                    .shadow(
                        color: theme.accent.opacity(colorScheme == .dark ? 0.35 : 0.22),
                        radius: 16,
                        y: 6
                    )
                Image(systemName: "bell.badge.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(Color.blue, in: Circle())
                    .overlay(Circle().strokeBorder(Color(uiColor: .systemBackground), lineWidth: 2))
                    .offset(x: 24, y: 22)
            }
            .padding(.top, 12)
            .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text("Notify you when new themes drop?")
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                Text("Be the first to discover new themes, plus occasional Solem Pro offers.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 8)

            VStack(spacing: 10) {
                Button {
                    guard !isSubmitting else { return }
                    store.tapFeedback(.medium)
                    isSubmitting = true
                    Task {
                        await pushTokens.setMarketingOptIn(true)
                        isSubmitting = false
                        dismiss()
                    }
                } label: {
                    Group {
                        if isSubmitting {
                            ProgressView()
                                .tint(colorScheme == .dark ? Color.black : .white)
                        } else {
                            Text("Notify Me")
                                .font(.headline)
                        }
                    }
                    .foregroundStyle(colorScheme == .dark ? Color.black : .white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(
                        colorScheme == .dark ? Color.white : .black,
                        in: RoundedRectangle(cornerRadius: 26, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSubmitting)

                Button {
                    store.tapFeedback()
                    dismiss()
                } label: {
                    Text(String(localized: "updatesInvite.notNow", defaultValue: "Not Now"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .disabled(isSubmitting)
            }

            Text("Free. You can turn this off anytime in Settings.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(maxWidth: 440)
        .presentationDetents([.height(360), .medium])
        .presentationDragIndicator(.visible)
    }
}
