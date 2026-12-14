import SwiftUI

enum FocusExitPrompt: Identifiable {
    enum Kind: Hashable { case giveUp, minimum }

    case giveUp(title: String, message: String)
    case minimum

    var id: Kind {
        switch self {
        case .giveUp: return .giveUp
        case .minimum: return .minimum
        }
    }

    static func giveUp(for store: TimerStore, at date: Date = .now) -> Self {
        // Capture the copy when the confirmation opens so the buttons stay put.
        if let start = store.countUpStart {
            let elapsed = max(0, Int(date.timeIntervalSince(start)))
            if elapsed >= 60 {
                let minutes = elapsed / 60
                return .giveUp(
                    title: String(localized: "Remember why you started."),
                    message: String(localized: "You’re \(minutes) minutes in. Let’s keep going.")
                )
            }
        } else if let fraction = store.remainingFraction {
            if fraction <= 0.2 || store.remaining <= 60 {
                let minutes = Int(ceil(store.remaining / 60))
                let message = minutes > 1
                    ? String(localized: "Just \(minutes) minutes left. Let’s finish strong.")
                    : String(localized: "Less than a minute to go. Let’s finish strong.")
                return .giveUp(title: String(localized: "You’re almost there."), message: message)
            }
            if fraction <= 0.5 {
                return .giveUp(
                    title: String(localized: "You’re halfway there."),
                    message: String(localized: "Let’s finish what you started.")
                )
            }
            if fraction <= 0.8 {
                return .giveUp(
                    title: String(localized: "Remember why you started."),
                    message: String(localized: "You’ve found your rhythm. Let’s keep going.")
                )
            }
        }
        return .giveUp(
            title: String(localized: "You’ve already started."),
            message: String(localized: "That’s the hardest part. Let’s keep going.")
        )
    }
}

struct FocusExitSheet: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let prompt: FocusExitPrompt?
    let onDismiss: () -> Void

    private var destructiveColor: Color {
        let traits = UITraitCollection {
            $0.userInterfaceStyle = scheme == .dark ? .dark : .light
            $0.accessibilityContrast = .high
        }
        return Color(uiColor: UIColor.systemRed.resolvedColor(with: traits))
    }

    var body: some View {
        ZStack {
            if let prompt {
                Color.black.opacity(store.effectiveTheme.isDark ? 0.45 : 0.28)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        store.tapFeedback()
                        onDismiss()
                    }
                    .transition(.opacity)
                    .zIndex(0)

                cardContainer(for: prompt)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)).combined(with: .offset(y: 14)))
                    .zIndex(1)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.78), value: prompt?.id)
    }

    private func cardContainer(for prompt: FocusExitPrompt) -> some View {
        Group {
            switch prompt {
            case let .giveUp(title, message):
                scrollableCard {
                    giveUpContent(title: title, message: message)
                }
            case .minimum:
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    scrollableCard {
                        minimumContent(at: tick.date)
                    }
                }
            }
        }
        .foregroundStyle(Color(uiColor: .label))
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(scheme == .dark ? 0.45 : 0.18), radius: 28, y: 12)
        )
        .frame(maxWidth: 380)
        .padding(.horizontal, 24)
        .padding(.vertical, 32)
    }

    private func scrollableCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ViewThatFits(in: .vertical) {
            content()
            ScrollView { content() }
        }
    }

    private func giveUpContent(title: String, message: String) -> some View {
        let isPaused = !store.isRunning && store.hasStarted
        return VStack(spacing: 0) {
            ThemeOrb(theme: store.effectiveTheme, size: 54)
                .accessibilityHidden(true)
                .padding(.bottom, 17)
            Text(title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.body)
                .foregroundStyle(Color(uiColor: .label).opacity(0.78))
                .padding(.top, 6)
                .padding(.bottom, 22)
            Button {
                if isPaused {
                    onDismiss()
                    store.toggleRunning()
                } else {
                    store.tapFeedback()
                    onDismiss()
                }
            } label: {
                Text(isPaused ? "Resume Focusing" : "Keep Focusing")
                    .font(.headline)
                    .foregroundStyle(scheme == .dark ? Color.black : .white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(scheme == .dark ? Color.white : .black, in: Capsule())
            }
            Button(role: .destructive) {
                store.tapFeedback(.medium)
                onDismiss()
                store.giveUp()
            } label: {
                Text("End Session")
                    .frame(minWidth: 100, minHeight: 50)
                    .contentShape(Rectangle())
            }
            .font(.body.weight(.medium))
            .foregroundStyle(destructiveColor)
            Text("Ending now won’t save this session.")
                .font(.footnote)
                .foregroundStyle(Color(uiColor: .label).opacity(0.7))
        }
        .buttonStyle(.plain)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 26)
        .padding(.top, 26)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
    }

    private func minimumContent(at date: Date) -> some View {
        let minimum = FocusSettings.minimumFocusMinutes
        let reachedMinimum = store.countUpStart.map {
            date.timeIntervalSince($0) >= Double(minimum * 60)
        } ?? false
        let title: LocalizedStringKey = reachedMinimum ? "You made it" : "Stay with it"
        let message: LocalizedStringKey = reachedMinimum
            ? "You can finish now, or keep going."
            : "Keep going for \(minimum) minutes in total to make this session count."

        return VStack(spacing: 0) {
            ThemeOrb(theme: store.effectiveTheme, size: 54)
                .accessibilityHidden(true)
                .padding(.bottom, 17)
            Text(title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.body)
                .foregroundStyle(Color(uiColor: .label).opacity(0.78))
                .padding(.top, 6)
                .padding(.bottom, 24)
            Button {
                store.tapFeedback()
                if reachedMinimum {
                    onDismiss()
                    _ = store.finishCountUp()
                } else {
                    onDismiss()
                }
            } label: {
                Text(reachedMinimum ? "Complete Session" : "Keep Focusing")
                    .font(.headline)
                    .foregroundStyle(scheme == .dark ? Color.black : .white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(scheme == .dark ? Color.white : .black, in: Capsule())
            }
        }
        .buttonStyle(.plain)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 26)
        .padding(.top, 26)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity)
    }
}
