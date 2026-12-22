import MusicKit
import SwiftUI

struct AppleMusicConnectionButton: View {
    @EnvironmentObject private var store: TimerStore
    @ObservedObject private var service = AppleMusicService.shared
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch service.authorizationStatus {
            case .authorized:
                Label("Connected", systemImage: "checkmark")
                    .foregroundStyle(.secondary)
            case .restricted:
                Text("Restricted")
                    .foregroundStyle(.secondary)
            default:
                Button {
                    store.tapFeedback()
                    if service.authorizationStatus == .denied {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } else {
                        Task { await service.connect() }
                    }
                } label: {
                    if service.isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityLabel("Connecting…")
                    } else {
                        Text(service.authorizationStatus == .denied ? "Settings" : "Connect")
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                .fixedSize()
                .accessibilityLabel(service.authorizationStatus == .denied ? "Open Settings" : "Connect Apple Music")
                .disabled(service.isLoading)
            }
        }
        .font(.subheadline.weight(.semibold))
        .frame(minHeight: 44)
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                Task { await service.refreshIfAuthorized() }
            }
        }
    }
}

struct AppleServiceRow<Icon: View, Control: View>: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    @ViewBuilder let icon: () -> Icon
    @ViewBuilder let control: () -> Control
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            icon()
                .frame(width: 30, height: 32)
                .accessibilityHidden(true)
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                control()
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}

struct AppleMusicConnectionRow: View {
    var body: some View {
        AppleServiceRow(
            title: "Apple Music",
            detail: "Play music from your library while you focus."
        ) {
            AppleMusicIcon(size: 28)
        } control: {
            AppleMusicConnectionButton()
        }
    }
}

struct ProWelcomeView: View {
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var sync: FocusSync
    @EnvironmentObject private var health: FocusHealth
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    let onFinish: () -> Void

    private var cardBackground: Color {
        Color(uiColor: colorScheme == .dark ? .secondarySystemBackground : .secondarySystemGroupedBackground)
    }

    private var cardStroke: Color {
        Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 10) {
                    ThemeOrb(theme: store.effectiveTheme, size: 54)
                        .shadow(
                            color: store.effectiveTheme.accent.opacity(colorScheme == .dark ? 0.35 : 0.22),
                            radius: 14,
                            y: 5
                        )
                        .accessibilityHidden(true)
                    Text("Welcome to Solem Pro")
                        .font(.largeTitle.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Thanks for supporting Solem.")
                        .font(.title3)
                    Text("Connect the Apple services you want to use, or set them up later in Settings.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 0) {
                    AppleServiceRow(
                        title: "iCloud Sync",
                        detail: "Sync your history, tags, and settings across devices."
                    ) {
                        ICloudIcon(size: 28)
                    } control: {
                        VStack(alignment: .trailing, spacing: 4) {
                            Toggle(
                                "iCloud Sync",
                                isOn: Binding(
                                    get: { sync.isEnabled },
                                    set: { enabled in
                                        store.selectionFeedback()
                                        sync.setEnabled(enabled)
                                    }
                                )
                            )
                            .labelsHidden()
                            .tint(.blue)
                            if sync.isEnabled && sync.canRetry {
                                Button("Retry Sync") {
                                    store.tapFeedback()
                                    sync.activate()
                                }
                                .font(.footnote.weight(.medium))
                                .buttonStyle(.bordered)
                            }
                            if sync.isEnabled && sync.canResume {
                                Button("Sync all local changes to this account") {
                                    store.tapFeedback()
                                    sync.resumeAfterAccountChange()
                                }
                                .font(.footnote.weight(.medium))
                                .buttonStyle(.bordered)
                            }
                        }
                        .frame(minHeight: 44)
                    }

                    Divider().padding(.leading, 60)

                    AppleServiceRow(
                        title: "Apple Health",
                        detail: "Save new mindfulness sessions as Mindful Minutes."
                    ) {
                        AppleHealthIcon(size: 28)
                    } control: {
                        Group {
                            if !health.isAvailable {
                                Text("Unavailable")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else if health.isRequesting {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Toggle(
                                    "Apple Health",
                                    isOn: Binding(
                                        get: { health.isEnabled },
                                        set: { enabled in
                                            store.selectionFeedback()
                                            if enabled {
                                                Task { await health.enableForOnboarding() }
                                            } else {
                                                health.setEnabled(false)
                                            }
                                        }
                                    )
                                )
                                .labelsHidden()
                                .tint(.blue)
                            }
                        }
                        .frame(minHeight: 44)
                    }

                    Divider().padding(.leading, 60)

                    AppleMusicConnectionRow()
                }
                .background(cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(cardStroke, lineWidth: 1)
                }

                VStack(spacing: 8) {
                    Button {
                        store.tapFeedback(.medium)
                        onFinish()
                    } label: {
                        Text("Start Focusing")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(Color(uiColor: .systemBackground))
                            .background(Color.primary, in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button("Not Now") {
                        store.tapFeedback()
                        onFinish()
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                }
                .frame(maxWidth: .infinity)
                .controlSize(typeSize.isAccessibilitySize ? .regular : .large)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 28)
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
    }
}
